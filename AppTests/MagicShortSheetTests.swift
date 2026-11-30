import AVFoundation
import EditorCore
import Foundation
import Testing

@testable import Shorts_Editor

/// The Magic Short sheet (usability pass 2).
@Suite(.serialized)
struct MagicShortSheetTests {
    /// It started on the Mac's language (English here), so Italian speech came out as nonsense
    /// and no pause was cut: now it listens for the language, unless the Short has captions.
    @Test func theLanguageIsFoundByListeningUnlessThereAreCaptions() async throws {
        let editor = TestEditor.withNewShort()
        await editor.importToTimeline([try await TestMedia.video(seconds: 4)])
        let model = editor.model
        model.beginMagic()
        #expect(model.magic?.language == .automatic)
        model.cancelMagic()

        let assetID = try #require(model.project.timeline.clips.first?.assetID)
        editor.step {
            model.apply("Make Captions") { project in
                project.transcripts[assetID] = Transcript(
                    language: .italian, words: [Word(text: "ciao", start: .zero, duration: CMTime(value: 1, timescale: 2))])
            }
        }
        model.beginMagic()
        #expect(model.magic?.language == .language(.italian))
        model.cancelMagic()
    }
}
