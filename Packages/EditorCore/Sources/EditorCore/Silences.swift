import CoreMedia
import Foundation

/// How loud a source file is, one value per frame (1/30 s) of its own time.
public struct AudioLevels: Equatable, Sendable {
    /// Loudness of each frame-long window in dBFS (0 is full scale, −100 is silence).
    public var decibels: [Float]

    public init(decibels: [Float]) {
        self.decibels = decibels
    }

    public static let silence: Float = -100

    /// Almost nothing was heard: even the loudest moments (the top 5%) are below −45 dBFS, far
    /// under speech close to a microphone (about −30 to −15).
    public var isNearlySilent: Bool {
        guard !decibels.isEmpty else { return true }
        let sorted = decibels.sorted()
        return sorted[min(sorted.count * 95 / 100, sorted.count - 1)] < -45
    }

    /// A sensible starting point for "quiet": a third of the way from the background noise up
    /// to the speech, so it adapts to quiet rooms and noisy ones.
    public var suggestedThreshold: Float {
        let sorted = decibels.sorted()
        guard !sorted.isEmpty else { return -40 }
        let floor = max(sorted[sorted.count / 10], -70)
        let speech = sorted[min(sorted.count * 9 / 10, sorted.count - 1)]
        return min(max(floor + (speech - floor) / 3, -60), -15)
    }
}

/// The user's choices for removing pauses.
public struct SilenceSettings: Equatable, Sendable {
    /// Windows quieter than this (dBFS) count as silent.
    public var threshold: Float
    /// How much quiet to keep before and after speech, so words aren't clipped and it doesn't feel rushed.
    public var padding: CMTime
    /// Quiet shorter than this is a natural pause and stays.
    public var minimumPause: CMTime

    public init(
        threshold: Float = -40, padding: CMTime = CMTime(value: 4, timescale: 30),
        minimumPause: CMTime = SilenceSettings.defaultMinimumPause
    ) {
        self.threshold = threshold
        self.padding = padding
        self.minimumPause = minimumPause
    }

    public static let defaultMinimumPause = CMTime(value: 1, timescale: 2)
    /// The range the "Shortest pause" slider offers.
    public static let minimumPauseRange = CMTime(value: 1, timescale: 5)...CMTime(value: 2, timescale: 1)
    /// A cut shorter than this (after the room kept around words) is a jump for nothing.
    static let shortestCut = CMTime(value: 3, timescale: 30)
    /// Sound left between two cuts (or at a clip's end) shorter than this, with no word in it, is
    /// cut too: a breath or a tap kept on its own flashes by as a clip of a few frames.
    static let shortestKept = CMTime(value: 10, timescale: 30)
}

/// What removing pauses would cut, worked out before anything changes so it can be previewed.
public struct SilencePlan: Equatable, Sendable {
    /// Per clip, the parts of its source to remove, in source time.
    var sourceCuts: [Clip.ID: [CMTimeRange]]
    /// The same parts on the current timeline, for showing them.
    public var timelineCuts: [CMTimeRange]

    public init(sourceCuts: [Clip.ID: [CMTimeRange]] = [:], timelineCuts: [CMTimeRange] = []) {
        self.sourceCuts = sourceCuts
        self.timelineCuts = timelineCuts
    }

    public var removedDuration: CMTime { timelineCuts.reduce(.zero) { $0 + $1.duration } }
    public var isEmpty: Bool { timelineCuts.isEmpty }

    /// Plans the cuts for every clip whose file has `levels`. Pauses at the very start or end of
    /// a clip are cut completely (no padding), so the Short starts and ends on sound.
    public static func make(for project: Project, levels: [MediaAsset.ID: AudioLevels], settings: SilenceSettings) -> SilencePlan {
        let rate = Int64(Project.frameRate)
        let padding = Int64(settings.padding.convertScale(Project.frameRate, method: .roundHalfAwayFromZero).value)
        let minimum = max(Int64(settings.minimumPause.convertScale(Project.frameRate, method: .roundHalfAwayFromZero).value), 1)
        let shortestCut = Int64(SilenceSettings.shortestCut.convertScale(Project.frameRate, method: .roundHalfAwayFromZero).value)
        let shortestKept = Int64(SilenceSettings.shortestKept.convertScale(Project.frameRate, method: .roundHalfAwayFromZero).value)
        func frame(_ time: CMTime, up: Bool) -> Int64 {
            time.convertScale(Project.frameRate, method: up ? .roundTowardPositiveInfinity : .roundTowardNegativeInfinity).value
        }

        var sourceCuts: [Clip.ID: [CMTimeRange]] = [:]
        var timelineCuts: [CMTimeRange] = []
        var clipStart = CMTime.zero
        for clip in project.timeline.clips {
            defer { clipStart = clipStart + clip.duration }
            guard let audio = levels[clip.assetID] else { continue }
            func isPause(_ index: Int64) -> Bool { isQuiet(audio, index, settings.threshold) }
            let first = frame(clip.sourceStart, up: true)
            let end = frame(clip.sourceRange.end, up: false)
            guard first < end else { continue }

            var frameCuts: [Range<Int64>] = []
            var index = first
            while index < end {
                guard isPause(index) else { index += 1; continue }
                var runEnd = index
                while runEnd < end, isPause(runEnd) { runEnd += 1 }
                // A pause just over the shortest keeps less room around it, so every pause at
                // least `minimumPause` long is cut by at least `shortestCut`.
                let padded = (index == first ? 0 : 1) + (runEnd == end ? 0 : 1)
                let room = padded == 0 ? 0 : min(padding, max((runEnd - index - shortestCut) / Int64(padded), 0))
                let cutStart = index == first ? index : index + room
                let cutEnd = runEnd == end ? runEnd : runEnd - room
                // Cutting the whole clip is never what's wanted; leave a clip that's all quiet alone.
                let wholeClip = index == first && runEnd == end
                if runEnd - index >= minimum, cutEnd - cutStart >= shortestCut, !wholeClip {
                    frameCuts.append(cutStart..<cutEnd)
                }
                index = runEnd
            }
            // Words the captions heard are never cut, however quietly they were said (loudness
            // alone cut "là" out of the user's own recording); then no scraps are left between cuts.
            let words = spokenFrames(of: clip.assetID, in: project)
            frameCuts = sparing(frameCuts, words: words, shortestCut: shortestCut)
            frameCuts = withoutScraps(frameCuts, in: first..<end, words: words, shortest: shortestKept)
            let cuts = frameCuts.map {
                CMTimeRange(start: CMTime(value: $0.lowerBound, timescale: Int32(rate)), end: CMTime(value: $0.upperBound, timescale: Int32(rate)))
            }
            guard !cuts.isEmpty else { continue }
            sourceCuts[clip.id] = cuts
            timelineCuts += cuts.map {
                // Clamp to the clip, whose ends may fall between frames of the source.
                let range = $0.intersection(clip.sourceRange)
                return CMTimeRange(start: clipStart + clip.timelineOffset(ofSourceTime: range.start), duration: clip.timelineDuration(ofSource: range.duration))
            }
        }
        return SilencePlan(sourceCuts: sourceCuts, timelineCuts: timelineCuts)
    }

    /// The frames of the file in which the captions heard a word being said. The speech model
    /// leaves no gaps between words (a pause is counted in the word before it: "camera," lasted
    /// 0.9 s in a real recording), so only a word's start is kept: as long as it takes to say its
    /// letters, never past the word. The rest is left to the loudness.
    static func spokenFrames(of assetID: MediaAsset.ID, in project: Project) -> [Range<Int64>] {
        guard let transcript = project.transcripts[assetID], !transcript.isTyped else { return [] }
        return transcript.words.compactMap { word in
            let start = word.start.convertScale(Project.frameRate, method: .roundTowardNegativeInfinity).value
            let end = (word.start + min(word.duration, sayingTime(word.text))).convertScale(Project.frameRate, method: .roundTowardPositiveInfinity).value
            return start < end ? start..<end : nil
        }
    }

    /// About how long saying a word takes: 0.1 s plus 0.07 s a letter, at least 0.2 s.
    static func sayingTime(_ text: String) -> CMTime {
        let letters = text.filter(\.isLetter).count
        return CMTime(seconds: max(0.2, 0.1 + 0.07 * Double(letters)), preferredTimescale: 600)
    }

    /// `cuts` with the frames of `words` taken out; pieces shorter than `shortestCut` are dropped.
    static func sparing(_ cuts: [Range<Int64>], words: [Range<Int64>], shortestCut: Int64) -> [Range<Int64>] {
        guard !words.isEmpty else { return cuts }
        var result: [Range<Int64>] = []
        for cut in cuts {
            var pieces = [cut]
            for word in words where word.overlaps(cut) {
                pieces = pieces.flatMap { piece -> [Range<Int64>] in
                    guard word.overlaps(piece) else { return [piece] }
                    return [piece.lowerBound..<max(word.lowerBound, piece.lowerBound), min(word.upperBound, piece.upperBound)..<piece.upperBound]
                }
            }
            result += pieces.filter { $0.count >= Int(shortestCut) }
        }
        return result
    }

    /// Joins cuts around a piece of sound shorter than `shortest` with no word in it, and takes
    /// such a piece off the clip's start or end too; never cuts the whole clip. Only with captions
    /// (`words`): without them a short sound may be a word ("Yes!").
    static func withoutScraps(_ cuts: [Range<Int64>], in clip: Range<Int64>, words: [Range<Int64>], shortest: Int64) -> [Range<Int64>] {
        guard !cuts.isEmpty, !words.isEmpty else { return cuts }
        func isScrap(_ piece: Range<Int64>) -> Bool {
            !piece.isEmpty && piece.count < Int(shortest) && !words.contains { $0.overlaps(piece) }
        }
        var merged: [Range<Int64>] = []
        for cut in cuts.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = merged.last, isScrap(last.upperBound..<cut.lowerBound) || last.upperBound >= cut.lowerBound {
                merged[merged.count - 1] = last.lowerBound..<max(last.upperBound, cut.upperBound)
            } else {
                merged.append(cut)
            }
        }
        if isScrap(clip.lowerBound..<merged[0].lowerBound) { merged[0] = clip.lowerBound..<merged[0].upperBound }
        if let last = merged.last, isScrap(last.upperBound..<clip.upperBound) { merged[merged.count - 1] = last.lowerBound..<clip.upperBound }
        if merged.count == 1, merged[0] == clip { return cuts }
        return merged
    }

    private static func isQuiet(_ levels: AudioLevels, _ index: Int64, _ threshold: Float) -> Bool {
        // Past the end of the measured sound counts as quiet.
        guard index >= 0, index < Int64(levels.decibels.count) else { return true }
        return levels.decibels[Int(index)] < threshold
    }
}

extension Project {
    /// Applies a plan: each clip with cuts is replaced by the pieces between them. The first piece
    /// keeps the clip's identity, so a selection survives.
    public mutating func apply(_ plan: SilencePlan) {
        var clips: [Clip] = []
        for clip in timeline.clips {
            guard let cuts = plan.sourceCuts[clip.id] else {
                clips.append(clip)
                continue
            }
            var pieces: [CMTimeRange] = []
            var cursor = clip.sourceStart
            for cut in cuts.sorted(by: { $0.start < $1.start }) {
                if cut.start > cursor { pieces.append(CMTimeRange(start: cursor, end: cut.start)) }
                cursor = max(cursor, cut.end)
            }
            if clip.sourceRange.end > cursor { pieces.append(CMTimeRange(start: cursor, end: clip.sourceRange.end)) }
            let kept = pieces.filter { $0.duration >= .oneFrame }
            for (number, piece) in kept.enumerated() {
                var part = clip.piece(
                    id: number == 0 ? clip.id : UUID(), sourceStart: piece.start, duration: clip.timelineDuration(ofSource: piece.duration).snappedToFrame())
                part.keepFades(isFirst: number == 0, isLast: number == kept.count - 1)
                clips.append(part)
            }
        }
        timeline.clips = clips
    }
}
