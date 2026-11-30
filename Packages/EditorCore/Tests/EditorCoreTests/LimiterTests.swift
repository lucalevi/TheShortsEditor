import Foundation
import Testing

@testable import EditorCore

struct LimiterTests {
    private let ceiling = Float(pow(10, PeakLimiter.ceilingDB / 20))

    /// Interleaved stereo sine, `seconds` long at 48 kHz.
    private func sine(_ dBFS: Double, seconds: Double, frequency: Double = 220) -> [Float] {
        let amplitude = Float(pow(10, dBFS / 20))
        let frames = Int(seconds * 48_000)
        var samples = [Float](repeating: 0, count: frames * 2)
        for frame in 0..<frames {
            let value = amplitude * Float(sin(2 * .pi * frequency * Double(frame) / 48_000))
            samples[2 * frame] = value
            samples[2 * frame + 1] = value
        }
        return samples
    }

    /// Runs the limiter over `samples` in chunks of `chunk` frames, each seeing the next as `ahead`,
    /// as the exporter does with its sample buffers.
    private func limited(_ samples: [Float], chunk: Int = 1024) -> [Float] {
        var limiter = PeakLimiter()
        var output: [Float] = []
        var start = 0
        while start < samples.count {
            let end = min(start + chunk * 2, samples.count)
            var piece = Array(samples[start..<end])
            limiter.process(&piece, ahead: samples[end..<min(end + chunk * 2, samples.count)])
            output += piece
            start = end
        }
        return output
    }

    @Test func soundUnderTheCeilingIsUntouched() {
        let samples = sine(-6, seconds: 1)
        #expect(limited(samples) == samples)
    }

    @Test func peaksStayUnderTheCeilingWithoutClipping() {
        // Speech-like: quiet tone with short loud bursts, some across chunk boundaries.
        var samples = sine(-20, seconds: 3)
        for burst in [10_000, 47_000, 48_000 + 1020, 100_000] {
            for frame in burst..<(burst + 400) {
                samples[2 * frame] *= 12
                samples[2 * frame + 1] *= 12
            }
        }
        let output = limited(samples)
        let loudest = output.map(abs).max() ?? 0
        #expect(loudest <= ceiling + 1e-6)
        // Turned down smoothly, never clipped flat: no run of samples pinned at the ceiling.
        let pinned = output.indices.filter { abs(output[$0]) >= ceiling - 1e-6 }.count
        #expect(pinned < 20)
    }

    @Test func theGainComesBackAfterAPeak() {
        var samples = sine(-20, seconds: 2)
        for frame in 1000..<1200 {
            samples[2 * frame] = 0.99
            samples[2 * frame + 1] = 0.99
        }
        let output = limited(samples)
        // A second later (ten release times) the quiet tone is as it was.
        let late = 48_000 * 2
        let difference = (late..<(late + 2000)).map { abs(output[$0] - samples[$0]) }.max() ?? 1
        #expect(difference < 1e-4)
        // And the peak's neighbourhood was turned down, starting before the peak (it looks ahead).
        #expect(abs(output[2 * 995]) < abs(samples[2 * 995]))
    }

    @Test func oneSmallChunkAtATimeStillHoldsTheCeiling() {
        var samples = sine(-20, seconds: 0.5)
        for frame in 5000..<5050 {
            samples[2 * frame] = -1
            samples[2 * frame + 1] = 1
        }
        let output = limited(samples, chunk: 100)
        #expect((output.map(abs).max() ?? 0) <= ceiling + 1e-6)
    }

    @Test func theLimiterLetsQuietSpeechReachYouTubesLevel() {
        // Like the user's phone clips: −33 LUFS with peaks 16 dB above the tone.
        var samples = sine(-33, seconds: 5, frequency: 1000)
        samples[48_000] = 0.16
        var meter = LoudnessMeter()
        meter.add(interleaved: samples)
        let alone = 20 * log10(meter.normalizingGain())
        let withLimiter = 20 * log10(meter.normalizingGain(limiting: PeakLimiter.maximumReduction))
        #expect(alone < 15)
        #expect(abs(withLimiter - 19) < 0.2)
    }
}
