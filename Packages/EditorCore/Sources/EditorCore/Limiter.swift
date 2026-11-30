import Foundation

/// Keeps short peaks under a ceiling so quiet speech can be brought up to YouTube's level.
///
/// Phone recordings of a voice are quiet (around −33 LUFS) but have short peaks (plosives,
/// laughs, a knock on the table) 15 dB above the speech. Bringing the speech to −14 LUFS with one
/// gain would push those peaks past full scale, so the export used to stop short (−18.7 LUFS for
/// the user's own clips). The limiter turns the sound down for just those moments.
///
/// It looks `lookAhead` samples ahead: the gain each sample needs is the smallest any sample in the
/// next 5 ms needs, eased back up over `release`, then averaged over 5 ms so it changes smoothly.
/// Every sample in that average already knew about the peak, so the peak itself is always under
/// the ceiling (proved in `LimiterTests`). Both channels share one gain, so the stereo picture
/// doesn't wander. Sound that never reaches the ceiling passes through untouched.
package struct PeakLimiter: Sendable {
    /// How far ahead it looks, in samples at 48 kHz (5 ms).
    package static let lookAhead = 240
    /// The most the loudness gain may count on the limiter to take off peaks (dB). More than this
    /// and loud moments would sound squashed; the gain stops there instead.
    package static let maximumReduction = 6.0
    /// Peaks are kept this far below full scale (dBFS): half a decibel under the meter's ceiling,
    /// as AAC encoding can lift a peak a little.
    package static let ceilingDB = LoudnessMeter.peakCeiling - 0.5

    private let ceiling: Float
    /// How much of the way back to full volume the gain goes each sample.
    private let releaseStep: Float
    /// The eased gain of the sample before.
    private var held: Float = 1
    /// The last `lookAhead` eased gains, and their sum, for the average.
    private var recent = [Float](repeating: 1, count: PeakLimiter.lookAhead)
    private var next = 0
    private var sum = Double(PeakLimiter.lookAhead)

    package init(release: Double = 0.1, sampleRate: Int = LoudnessMeter.sampleRate) {
        ceiling = Float(pow(10, Self.ceilingDB / 20))
        releaseStep = Float(1 - exp(-1 / (release * Double(sampleRate))))
    }

    /// Limits interleaved stereo `samples` in place. `ahead` is the sound that follows them (its
    /// first `lookAhead` frames are enough), or empty at the end.
    package mutating func process(_ samples: inout [Float], ahead: ArraySlice<Float>) {
        let frames = samples.count / 2
        guard frames > 0 else { return }
        let aheadFrames = min(ahead.count / 2, Self.lookAhead - 1)
        let total = frames + aheadFrames

        // The gain each frame needs on its own.
        var needed = [Float](repeating: 1, count: total)
        var loudest: Float = 0
        for frame in 0..<total {
            let peak: Float
            if frame < frames {
                peak = max(abs(samples[2 * frame]), abs(samples[2 * frame + 1]))
            } else {
                let index = ahead.startIndex + 2 * (frame - frames)
                peak = max(abs(ahead[index]), abs(ahead[index + 1]))
            }
            loudest = max(loudest, peak)
            if peak > ceiling { needed[frame] = ceiling / peak }
        }
        // Nothing to do, and the gain is back at 1: leave the samples exactly as they are.
        if loudest <= ceiling, held == 1, sum == Double(Self.lookAhead) { return }

        // The smallest gain needed in the next `lookAhead` frames (a sliding minimum, from the end).
        var coming = [Float](repeating: 1, count: frames)
        var window: [Int] = []
        var first = 0
        for frame in stride(from: total - 1, through: 0, by: -1) {
            while window.count > first, needed[window[window.count - 1]] >= needed[frame] { window.removeLast() }
            window.append(frame)
            while window[first] > frame + Self.lookAhead - 1 { first += 1 }
            if frame < frames { coming[frame] = needed[window[first]] }
        }

        for frame in 0..<frames {
            held = min(coming[frame], held + (1 - held) * releaseStep)
            if held > 0.999_999 { held = 1 }
            sum += Double(held - recent[next])
            recent[next] = held
            next = (next + 1) % Self.lookAhead
            // Rounding in the running sum must never let the gain creep over 1.
            let gain = min(Float(sum / Double(Self.lookAhead)), 1)
            for channel in 0..<2 {
                let value = samples[2 * frame + channel] * gain
                // Only reached if the sound ahead was cut short (a buffer shorter than 5 ms).
                samples[2 * frame + channel] = min(max(value, -ceiling), ceiling)
            }
        }
        // Back to exactly 1 once the average has fully recovered, so silence after is untouched.
        if recent.allSatisfy({ $0 == 1 }) { sum = Double(Self.lookAhead) }
    }
}
