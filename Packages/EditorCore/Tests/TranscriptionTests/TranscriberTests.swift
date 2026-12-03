@preconcurrency import AVFoundation
import EditorCore
import Foundation
import Speech
import Testing

@testable import Transcription

/// A command-line tool didn't finish in time.
private struct ToolTimeout: Error, CustomStringConvertible {
    let tool: String
    let seconds: Double
    var description: String { "\(tool) didn't finish within \(seconds) s and was stopped" }
}

/// Runs a command-line tool, stopping it (and throwing) if it takes longer than `seconds`.
private func run(_ tool: String, _ arguments: [String], seconds: Double) throws {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    let finished = DispatchSemaphore(value: 0)
    process.terminationHandler = { _ in finished.signal() }
    try process.run()
    guard finished.wait(timeout: .now() + seconds) == .timedOut else { return }
    // Not `terminate()`: a stuck tool may ignore it.
    kill(process.processIdentifier, SIGKILL)
    throw ToolTimeout(tool: tool, seconds: seconds)
}

/// Speech for the tests, spoken by macOS's own `say` into a file. `say` once got stuck and held up
/// `make check` for 24 minutes (2026-12-03), so it has a time limit and a second try.
private func spoken(_ text: String, voice: String? = nil) throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: "speech-\(UUID().uuidString).aiff")
    let arguments = (voice.map { ["-v", $0] } ?? []) + ["-o", url.path, text]
    do {
        try run("/usr/bin/say", arguments, seconds: 30)
    } catch is ToolTimeout {
        try run("/usr/bin/say", arguments, seconds: 30)
    }
    return url
}

@Test func aStuckToolIsStopped() {
    let start = ContinuousClock.now
    #expect(throws: ToolTimeout.self) { try run("/bin/sleep", ["60"], seconds: 0.5) }
    #expect(start.duration(to: .now) < .seconds(20))
}

private var englishInstalled: Bool {
    get async {
        guard SpeechTranscriber.isAvailable,
            let locale = try? await Transcriber.locale(for: .english)
        else { return false }
        return await SpeechTranscriber.installedLocales.contains(locale)
    }
}

private func installed(_ language: CaptionLanguage) async -> Bool {
    guard SpeechTranscriber.isAvailable, let locale = try? await Transcriber.locale(for: language) else { return false }
    return await SpeechTranscriber.installedLocales.contains(locale)
}

@MainActor
struct TranscriberTests {
    @Test func picksARealRegionForEachLanguage() async throws {
        // A plain "it" would map to Swiss Italian; the main region is the better guess.
        let italian = try await Transcriber.locale(for: .italian, current: Locale(identifier: "en_US"))
        #expect(italian.identifier == "it_IT")
        let swiss = try await Transcriber.locale(for: .italian, current: Locale(identifier: "it_CH"))
        #expect(swiss.identifier == "it_CH")
    }

    @Test func runsBecomeWordsWithPunctuationAttached() {
        var text = AttributedString("Hello")
        text.audioTimeRange = CMTimeRange(start: .zero, duration: CMTime(value: 1, timescale: 2))
        var comma = AttributedString(",")
        comma.audioTimeRange = CMTimeRange(start: CMTime(value: 1, timescale: 2), duration: .zero)
        var pair = AttributedString(" big world")
        pair.audioTimeRange = CMTimeRange(start: CMTime(value: 1, timescale: 1), duration: CMTime(value: 1, timescale: 1))
        let words = Transcriber.words(in: text + comma + pair)
        #expect(words.map(\.text) == ["Hello,", "big", "world"])
        #expect(words[2].start == CMTime(value: 3, timescale: 2))
    }

    @Test func anApostropheHeardTwiceIsWrittenOnce() {
        var word = AttributedString("un po'")
        word.audioTimeRange = CMTimeRange(start: .zero, duration: CMTime(value: 1, timescale: 2))
        var apostrophe = AttributedString("'")
        apostrophe.audioTimeRange = CMTimeRange(start: CMTime(value: 1, timescale: 2), duration: .zero)
        var next = AttributedString(" di")
        next.audioTimeRange = CMTimeRange(start: CMTime(value: 1, timescale: 1), duration: CMTime(value: 1, timescale: 2))
        #expect(Transcriber.words(in: word + apostrophe + next).map(\.text) == ["un", "po'", "di"])
    }

    /// Italian speech captioned with English picked by hand: the check after making the captions
    /// finds Italian (the app then suggests making them in Italian).
    @Test(.timeLimit(.minutes(2)))
    func italianSpeechIsFoundWhenEnglishWasPicked() async throws {
        guard await installed(.english), await installed(.italian) else { return } // Needs both models on this Mac.
        let url = try spoken(
            "Ecco qua un filmato della mia camera, dove si vedono le cose più importanti che ho. Poi qua ci sono altre icone.",
            voice: "Alice")
        let heard = try await Transcriber.detectLanguage(of: url, name: "speech", fallback: .english)
        #expect(heard == .italian)
    }

    @Test(.timeLimit(.minutes(2)))
    func transcribesSpeechWithWordTimes() async throws {
        guard await englishInstalled else { return } // Needs the English model on this Mac.
        let url = try spoken("Welcome to my channel. Today we make a short video.", voice: "Samantha")
        let transcript = try await Transcriber.transcribe(url, name: "speech", language: .english)
        let text = transcript.words.map(\.text).joined(separator: " ").lowercased()
        #expect(text.contains("welcome"))
        #expect(text.contains("video"))
        let starts = transcript.words.map(\.start)
        #expect(starts == starts.sorted())
        #expect(transcript.words.allSatisfy { $0.duration >= .zero })
    }
}
