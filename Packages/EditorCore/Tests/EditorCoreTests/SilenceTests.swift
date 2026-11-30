import CoreMedia
import Foundation
import Testing

@testable import EditorCore

private func frames(_ n: Int64) -> CMTime { CMTime(value: n, timescale: 30) }

/// Levels from a pattern: "#" is a loud frame (-10 dB), "." a quiet one (-80 dB).
private func levels(_ pattern: String) -> AudioLevels {
    AudioLevels(decibels: pattern.map { $0 == "#" ? -10 : -80 })
}

private func project(_ pattern: String, hasAudio: Bool = true) -> Project {
    var project = Project()
    let asset = MediaAsset(
        url: URL(fileURLWithPath: "/tmp/a.mov"), name: "a", duration: frames(Int64(pattern.count)),
        displaySize: CGSize(width: 1080, height: 1920), hasAudio: hasAudio)
    project.addAsset(asset)
    project.appendClip(of: asset.id)
    return project
}

private let settings = SilenceSettings(threshold: -40, padding: frames(2), minimumPause: frames(5))

struct SilenceTests {
    @Test func cutsLongPausesAndKeepsPaddingAroundSpeech() {
        //                 0         1         2
        //                 0123456789012345678901234
        let pattern = "#####..........##########"
        let p = project(pattern)
        let plan = SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: settings)
        // Quiet frames 5..<15, minus 2 frames of padding each side.
        #expect(plan.timelineCuts == [CMTimeRange(start: frames(7), end: frames(13))])
        #expect(plan.removedDuration == frames(6))
    }

    @Test func shortPausesStay() {
        let pattern = "#####....#####" // 4 quiet frames, shorter than the 5-frame shortest pause.
        let p = project(pattern)
        #expect(SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: settings).isEmpty)
        // 6 quiet frames are a pause: 1 frame of room each side instead of 2, so it is still cut.
        let longer = "#####......#####"
        let q = project(longer)
        #expect(
            SilencePlan.make(for: q, levels: [q.assets[0].id: levels(longer)], settings: settings).timelineCuts
                == [CMTimeRange(start: frames(6), end: frames(10))])
    }

    @Test func quietStartAndEndAreCutCompletely() {
        let pattern = "........#####........"
        let p = project(pattern)
        let plan = SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: settings)
        #expect(
            plan.timelineCuts == [
                CMTimeRange(start: .zero, end: frames(6)),
                CMTimeRange(start: frames(15), end: frames(21)),
            ])
    }

    @Test func applyingKeepsSourceContinuityAndTheClip() throws {
        let pattern = "#####..........##########"
        var p = project(pattern)
        let original = p.timeline.clips[0].id
        let plan = SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: settings)
        p.apply(plan)
        #expect(p.timeline.clips.count == 2)
        #expect(p.timeline.clips[0].id == original)
        #expect(p.timeline.clips[0].sourceRange == CMTimeRange(start: .zero, end: frames(7)))
        #expect(p.timeline.clips[1].sourceRange == CMTimeRange(start: frames(13), end: frames(25)))
        #expect(p.duration == frames(25) - plan.removedDuration)
    }

    @Test func followsClipsAfterEdits() {
        let pattern = "#####..........##########"
        var p = project(pattern)
        p.timeline.split(at: frames(10)) // Cut in the middle of the pause.
        let plan = SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: settings)
        // Each half's quiet part touches the cut, so that side gets no padding.
        #expect(
            plan.timelineCuts == [
                CMTimeRange(start: frames(7), end: frames(10)),
                CMTimeRange(start: frames(10), end: frames(13)),
            ])
        p.apply(plan)
        #expect(p.duration == frames(25) - plan.removedDuration)
    }

    @Test func clipsWithoutLevelsOrAllQuietAreLeftAlone() {
        let p = project(".........")
        #expect(SilencePlan.make(for: p, levels: [:], settings: settings).isEmpty)
        #expect(SilencePlan.make(for: p, levels: [p.assets[0].id: levels(".........")], settings: settings).isEmpty)
    }

    /// Typed captions (not heard) don't protect anything: a word typed over a pause goes with it.
    @Test func typedCaptionsInCutPartsDisappear() {
        let pattern = "#####..........##########"
        var p = project(pattern)
        let id = p.assets[0].id
        p.transcripts[id] = Transcript(
            language: .english,
            words: [
                Word(text: "hello", start: .zero, duration: frames(5)),
                Word(text: "um", start: frames(9), duration: frames(2)),
                Word(text: "world", start: frames(15), duration: frames(10)),
            ], isTyped: true)
        p.apply(SilencePlan.make(for: p, levels: [id: levels(pattern)], settings: settings))
        #expect(CaptionLayout.timelineWords(in: p).map(\.text) == ["hello", "world"])
    }

    /// A word the captions heard is never cut, however quiet: loudness alone cut "là" out of a
    /// real phone recording. The pause around it is still cut, on both sides.
    @Test func aQuietWordThatWasHeardIsKept() {
        //                 0         1         2         3
        //                 0123456789012345678901234567890123
        let pattern = "#####.....................########"
        var p = project(pattern)
        let id = p.assets[0].id
        p.transcripts[id] = Transcript(
            language: .italian,
            words: [
                Word(text: "e", start: .zero, duration: frames(5)),
                Word(text: "là", start: frames(14), duration: frames(4)),
                Word(text: "cose", start: frames(26), duration: frames(8)),
            ])
        let plan = SilencePlan.make(for: p, levels: [id: levels(pattern)], settings: settings)
        #expect(plan.timelineCuts == [CMTimeRange(start: frames(7), end: frames(14)), CMTimeRange(start: frames(18), end: frames(24))])
        p.apply(plan)
        #expect(CaptionLayout.timelineWords(in: p).map(\.text) == ["e", "là", "cose"])
    }

    /// The speech model counts a pause in the word before it: only the time it takes to say the
    /// word is kept, so the pause after it is still cut.
    @Test func aPauseCountedInTheWordBeforeIsStillCut() {
        //                 0         1         2         3
        //                 0123456789012345678901234567890123
        let pattern = "#####.....................########"
        var p = project(pattern)
        let id = p.assets[0].id
        p.transcripts[id] = Transcript(
            language: .italian,
            words: [
                // "camera," as heard: 26 frames long, though said in its first 5.
                Word(text: "camera,", start: .zero, duration: frames(26)),
                Word(text: "dove", start: frames(26), duration: frames(8)),
            ])
        let plan = SilencePlan.make(for: p, levels: [id: levels(pattern)], settings: settings)
        // "camera" takes about 16 frames to say (0.1 s + 6 letters × 0.07 s): cut after that.
        #expect(plan.timelineCuts == [CMTimeRange(start: frames(16), end: frames(24))])
    }

    /// With captions, a few frames of sound between two pauses with no word in them (a breath, a
    /// tap) go with the pauses instead of flashing by as a clip of their own; also at the end.
    @Test func scrapsWithoutWordsGoWithThePauses() {
        //                 0         1         2         3
        //                 01234567890123456789012345678901234567
        let pattern = "##########..........###..........#####"
        var p = project(pattern)
        let id = p.assets[0].id
        p.transcripts[id] = Transcript(language: .english, words: [Word(text: "hello", start: .zero, duration: frames(10))])
        let plan = SilencePlan.make(for: p, levels: [id: levels(pattern)], settings: settings)
        // One cut from after "hello" (plus its room) to the end: the breath and the tap went too.
        #expect(plan.timelineCuts == [CMTimeRange(start: frames(12), end: frames(38))])
        p.apply(plan)
        #expect(p.timeline.clips.count == 1)
    }

    @Test func theShortestPauseIsTheLengthOfTheQuiet() {
        let pattern = "#####..........##########" // 10 quiet frames
        let p = project(pattern)
        var longer = settings
        longer.minimumPause = frames(11)
        #expect(SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: longer).isEmpty)
        longer.minimumPause = frames(10)
        #expect(SilencePlan.make(for: p, levels: [p.assets[0].id: levels(pattern)], settings: longer).timelineCuts.count == 1)
    }

    @Test func suggestedThresholdSitsBetweenNoiseAndSpeech() {
        let room = AudioLevels(decibels: Array(repeating: -60, count: 50) + Array(repeating: -15, count: 50))
        let threshold = room.suggestedThreshold
        #expect(threshold > -60 && threshold < -15)
    }
}
