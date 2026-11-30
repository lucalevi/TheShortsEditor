@preconcurrency import AVFoundation
import EditorCore
import VideoToolbox

/// Writes a project to an MP4 file that matches YouTube's recommended upload settings:
/// H.264 High profile without B-frames, 1080×1920 at 30 fps, closed GOPs of half a second, AAC-LC 48 kHz stereo,
/// and the index at the front of the file ("fast start"). An HDR Short is 10-bit HEVC (Main 10),
/// Rec. 2020 with Hybrid Log-Gamma, which YouTube shows as HDR (and as ordinary video elsewhere).
///
/// Frames come from the same `ShortsCompositor` as the preview, so the file looks exactly like
/// what was seen while editing.
public enum Exporter {
    /// About 12 Mbps: a little above YouTube's ~10 Mbps reference for 1080p30, because YouTube
    /// re-encodes everything and a cleaner upload survives that better.
    public static let videoBitRate = 12_000_000
    /// YouTube suggests 384 kbps; 320 kbps is the most Apple's AAC encoder does for stereo.
    public static let audioBitRate = 320_000
    public static let audioSampleRate = 48_000.0

    public enum ExportError: LocalizedError {
        case cannotWrite(String)
        case failed(String)

        public var errorDescription: String? {
            switch self {
            case .cannotWrite(let detail): "The video file can't be written. \(detail)"
            case .failed(let detail): "The export stopped. \(detail)"
            }
        }
    }

    /// Exports `project` to `url`, replacing any file there. `progress` goes from 0 to 1 and is
    /// called on the main actor. Cancelling the task stops the export and removes the partial file.
    /// With `evenOutLoudness`, the sound is first measured and then brought to YouTube's level
    /// (−14 LUFS), without letting peaks clip: short peaks in the way are taken off by a
    /// `PeakLimiter` (up to `PeakLimiter.maximumReduction`). `range` makes an ordinary or an HDR file.
    public static func export(
        _ project: Project, to url: URL, evenOutLoudness: Bool = true, range: DynamicRange = .standard,
        analysis: MediaAnalysis = MediaAnalysis(), progress: @escaping @MainActor (Double) -> Void = { _ in }
    ) async throws {
        var gain = 1.0
        if evenOutLoudness, let meter = try await AudioProbe.loudness(of: project, analysis: analysis) {
            gain = meter.normalizingGain(limiting: PeakLimiter.maximumReduction)
        }
        try Task.checkCancellation()
        let built = try await CompositionBuilder.build(project, gain: gain, range: range, analysis: analysis)
        let composition = built.composition
        let duration = composition.duration

        try? FileManager.default.removeItem(at: url)
        let writer: AVAssetWriter
        let reader: AVAssetReader
        do {
            writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
            reader = try AVAssetReader(asset: composition)
        } catch {
            throw ExportError.cannotWrite(error.localizedDescription)
        }
        writer.shouldOptimizeForNetworkUse = true

        // Video: frames drawn by the compositor, encoded to YouTube's recommendation.
        let videoTracks = try await composition.loadTracks(withMediaType: .video)
        let videoOutput = AVAssetReaderVideoCompositionOutput(videoTracks: videoTracks, videoSettings: readerSettings(range))
        videoOutput.videoComposition = built.videoComposition
        videoOutput.alwaysCopiesSampleData = false
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings(range))
        videoInput.expectsMediaDataInRealTime = false

        var pumps: [Pump] = []
        guard reader.canAdd(videoOutput), writer.canAdd(videoInput) else {
            throw ExportError.cannotWrite("The video settings weren't accepted.")
        }
        reader.add(videoOutput)
        writer.add(videoInput)
        pumps.append(Pump(output: videoOutput, input: videoInput, label: "video"))

        // Sound, when there is any: mixed down to stereo 48 kHz, then AAC.
        let audioTracks = try await composition.loadTracks(withMediaType: .audio)
        if !audioTracks.isEmpty {
            let audioOutput = AVAssetReaderAudioMixOutput(
                audioTracks: audioTracks,
                audioSettings: [
                    AVFormatIDKey: kAudioFormatLinearPCM,
                    AVSampleRateKey: audioSampleRate,
                    AVNumberOfChannelsKey: 2,
                    AVLinearPCMBitDepthKey: 32,
                    AVLinearPCMIsFloatKey: true,
                    AVLinearPCMIsNonInterleaved: false,
                    AVLinearPCMIsBigEndianKey: false,
                ])
            // The limiter changes the samples in place, so they must be a copy of their own.
            audioOutput.alwaysCopiesSampleData = evenOutLoudness
            audioOutput.audioMix = built.audioMix
            audioOutput.audioTimePitchAlgorithm = .spectral
            let audioInput = AVAssetWriterInput(
                mediaType: .audio,
                outputSettings: [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: audioSampleRate,
                    AVNumberOfChannelsKey: 2,
                    AVEncoderBitRateKey: audioBitRate,
                ])
            audioInput.expectsMediaDataInRealTime = false
            guard reader.canAdd(audioOutput), writer.canAdd(audioInput) else {
                throw ExportError.cannotWrite("The sound settings weren't accepted.")
            }
            reader.add(audioOutput)
            writer.add(audioInput)
            pumps.append(Pump(output: audioOutput, input: audioInput, label: "audio", limiter: evenOutLoudness ? AudioLimiter() : nil))
        }

        guard reader.startReading() else { throw ExportError.failed(reader.error?.localizedDescription ?? "") }
        guard writer.startWriting() else { throw ExportError.cannotWrite(writer.error?.localizedDescription ?? "") }
        writer.startSession(atSourceTime: .zero)

        // A constant copy: closures that run concurrently mustn't capture a `var`.
        let running = pumps

        // Report progress from the video's position, a few times a second.
        let reporter = Task {
            while !Task.isCancelled {
                let done = running[0].lastTime
                if duration > .zero { progress(min(max(done.seconds / duration.seconds, 0), 1)) }
                try? await Task.sleep(for: .milliseconds(150))
            }
        }
        defer { reporter.cancel() }

        await withTaskCancellationHandler {
            await withTaskGroup(of: Void.self) { group in
                for pump in running {
                    group.addTask { await pump.run() }
                }
            }
        } onCancel: {
            running.forEach { $0.cancel() }
        }

        if Task.isCancelled || pumps.contains(where: \.isCancelled) {
            reader.cancelReading()
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: url)
            throw CancellationError()
        }
        if reader.status == .failed {
            if let error = reader.error { Log.export.failure("Reading the Short for export", error) }
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: url)
            throw ExportError.failed(reader.error?.localizedDescription ?? "")
        }
        await writer.finishWriting()
        guard writer.status == .completed else {
            if let error = writer.error { Log.export.failure("Writing the exported file", error) }
            try? FileManager.default.removeItem(at: url)
            throw ExportError.failed(writer.error?.localizedDescription ?? "")
        }
        progress(1)
    }

    /// Frames as the encoder takes them, in the Short's colour space (so nothing is converted).
    static func readerSettings(_ range: DynamicRange) -> [String: Any] {
        [
            kCVPixelBufferPixelFormatTypeKey as String: range == .high ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange : kCVPixelFormatType_32BGRA,
            AVVideoColorPropertiesKey: ColorPipeline.output(range).properties,
        ]
    }

    static func videoSettings(_ range: DynamicRange = .standard) -> [String: Any] {
        var compression: [String: Any] = [AVVideoAverageBitRateKey: videoBitRate]
        if range == .high {
            compression[AVVideoProfileLevelKey] = kVTProfileLevel_HEVC_Main10_AutoLevel as String
        } else {
            compression[AVVideoProfileLevelKey] = AVVideoProfileLevelH264HighAutoLevel
            compression[AVVideoH264EntropyModeKey] = AVVideoH264EntropyModeCABAC
        }
        return [
            AVVideoCodecKey: range == .high ? AVVideoCodecType.hevc : AVVideoCodecType.h264,
            AVVideoWidthKey: Int(Project.canvasSize.width),
            AVVideoHeightKey: Int(Project.canvasSize.height),
            AVVideoColorPropertiesKey: ColorPipeline.output(range).properties,
            AVVideoCompressionPropertiesKey: compression.merging(sharedCompression) { a, _ in a },
        ]
    }

    private static var sharedCompression: [String: Any] {
        [
            AVVideoExpectedSourceFrameRateKey: Int(Project.frameRate),
            // A key frame every half second: YouTube asks for closed GOPs of half the frame rate.
            AVVideoMaxKeyFrameIntervalKey: Int(Project.frameRate) / 2,
            // No B-frames. YouTube asks for no edit lists: with B-frames the video track needs one that
            // skips two frames of decoding delay, so a tool ignoring it would show the picture 67 ms
            // late; and its GOPs came out uneven (29 frames, then 13). Without them, every GOP is 15
            // frames starting on an IDR frame and the edit list only covers the track as it is. At
            // 12 Mbps the picture is the same (measured 2026-11-13). The sound's edit list, which
            // drops AAC's 2112 priming samples, is in every AAC file and stays.
            AVVideoAllowFrameReorderingKey: false,
        ]
    }
}

/// Moves samples from a reader output to a writer input on its own queue until either runs out.
/// AVFoundation drives it from that queue; the class only bridges it to async/await.
nonisolated private final class Pump: @unchecked Sendable {
    private let output: AVAssetReaderOutput
    private let input: AVAssetWriterInput
    private let queue: DispatchQueue
    private let state = NSLock()
    private var _cancelled = false
    private var _lastTime = CMTime.zero
    /// Touched only on `queue`.
    private var finished = false
    /// Sound only: each buffer is limited once the next one is read (it looks ahead), so one is
    /// held back. Both touched only on `queue`.
    private let limiter: AudioLimiter?
    private var held: CMSampleBuffer?

    init(output: AVAssetReaderOutput, input: AVAssetWriterInput, label: String, limiter: AudioLimiter? = nil) {
        self.output = output
        self.input = input
        self.limiter = limiter
        queue = DispatchQueue(label: "export.\(label)")
    }

    var isCancelled: Bool { state.withLock { _cancelled } }
    var lastTime: CMTime { state.withLock { _lastTime } }

    func cancel() { state.withLock { _cancelled = true } }

    func run() async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            input.requestMediaDataWhenReady(on: queue) { [self] in
                guard !finished else { return }
                while input.isReadyForMoreMediaData {
                    let next = isCancelled ? nil : output.copyNextSampleBuffer()
                    let sample: CMSampleBuffer?
                    if let limiter, !isCancelled {
                        // The held buffer goes out now that the one after it is known.
                        sample = held
                        held = next
                        if let sample {
                            limiter.process(sample, ahead: next)
                        } else if next != nil {
                            continue // the very first buffer: hold it
                        }
                    } else {
                        sample = next
                    }
                    guard !isCancelled, let sample, input.append(sample) else {
                        finished = true
                        input.markAsFinished()
                        done.resume()
                        return
                    }
                    let time = CMSampleBufferGetPresentationTimeStamp(sample)
                    state.withLock { _lastTime = time }
                }
            }
        }
    }
}

/// A `PeakLimiter` over the exporter's sound buffers (interleaved stereo 32-bit float, 48 kHz),
/// changing their samples in place. Used only on its pump's queue.
nonisolated private final class AudioLimiter: @unchecked Sendable {
    private var limiter = PeakLimiter()
    /// The samples of the buffer read last time as `ahead`, so they are read only once.
    private var cached: (buffer: CMSampleBuffer, samples: [Float])?

    func process(_ buffer: CMSampleBuffer, ahead next: CMSampleBuffer?) {
        guard var samples = cached?.buffer === buffer ? cached?.samples : Self.samples(of: buffer) else { return }
        let following = next.flatMap(Self.samples(of:)) ?? []
        cached = next.map { ($0, following) }
        limiter.process(&samples, ahead: following[...])
        guard let block = CMSampleBufferGetDataBuffer(buffer) else { return }
        let status = samples.withUnsafeBytes { bytes in
            CMBlockBufferReplaceDataBytes(with: bytes.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: bytes.count)
        }
        if status != kCMBlockBufferNoErr { Log.export.error("Limiting the sound: the samples couldn't be written back (\(status))") }
    }

    private static func samples(of buffer: CMSampleBuffer) -> [Float]? {
        guard let block = CMSampleBufferGetDataBuffer(buffer) else { return nil }
        let length = CMBlockBufferGetDataLength(block)
        var samples = [Float](repeating: 0, count: length / MemoryLayout<Float>.size)
        let status = samples.withUnsafeMutableBytes { bytes in
            CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: bytes.count, destination: bytes.baseAddress!)
        }
        return status == kCMBlockBufferNoErr ? samples : nil
    }
}
