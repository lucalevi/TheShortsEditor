import AVFoundation
import EditorCore
import Foundation
import Testing

@testable import Shorts_Editor

/// Fixing a caption's words, on the picture or in the Captions list (both use the same field).
@Suite(.serialized)
struct CaptionEditingTests {
    /// A Short with one clip whose transcript is "si vendono le" (one caption).
    private func shortWithCaption() async throws -> (TestEditor, CaptionPage) {
        let editor = TestEditor.withNewShort()
        await editor.importToTimeline([try await TestMedia.video(seconds: 4)])
        let model = editor.model
        let assetID = try #require(model.project.timeline.clips.first?.assetID)
        editor.step {
            model.apply("Make Captions") { project in
                project.transcripts[assetID] = Transcript(
                    language: .italian,
                    words: ["si", "vendono", "le"].enumerated().map { index, text in
                        Word(text: text, start: CMTime(value: Int64(index) * 3 + 3, timescale: 10), duration: CMTime(value: 3, timescale: 10))
                    })
            }
        }
        let page = try #require(model.captioning.pages.first)
        #expect(page.text == "si vendono le")
        return (editor, page)
    }

    @Test func returnAtTheEndSavesTheWordsWithoutSplitting() async throws {
        let (editor, page) = try await shortWithCaption()
        let model = editor.model
        let count = model.captioning.pages.count
        // What the caption field does on ↩ with the cursor at the end: ask to split, then save.
        #expect(!model.splitCaption(page, text: "si vedono le", at: 12))
        editor.step { model.editCaption(page, text: "si vedono le") }
        #expect(model.captioning.pages.count == count)
        #expect(model.captioning.pages.first?.text == "si vedono le")
        #expect(editor.undo.undoActionName == "Edit Caption")
    }

    @Test func returnWithNothingChangedAddsNoUndoStep() async throws {
        let (editor, page) = try await shortWithCaption()
        let model = editor.model
        #expect(!model.splitCaption(page, text: page.text, at: page.text.count))
        #expect(!model.splitCaption(page, text: page.text, at: 0))
        model.editCaption(page, text: page.text)
        #expect(editor.undo.undoActionName == "Make Captions")
    }

    @Test func returnInTheMiddleSplits() async throws {
        let (editor, page) = try await shortWithCaption()
        let model = editor.model
        var didSplit = false
        editor.step { didSplit = model.splitCaption(page, text: page.text, at: 3) }
        #expect(didSplit)
        #expect(model.captioning.pages.map(\.text) == ["si", "vendono le"])
        #expect(editor.undo.undoActionName == "Split Caption")
    }

    @Test func aLanguageSuggestionMakesTheCaptionsAgainInThatLanguage() async throws {
        let (editor, _) = try await shortWithCaption()
        let captioning = editor.model.captioning
        // English, as its speech model is on the Mac (German might start a download).
        captioning.languageChoice = .language(.italian)
        captioning.languageSuggestion = .english
        captioning.useSuggestedLanguage()
        #expect(captioning.languageSuggestion == nil)
        #expect(captioning.languageChoice == .language(.english))
        #expect(captioning.job != nil) // making them again
        captioning.cancel()
        _ = await waitUntil("making captions stops") { captioning.job == nil }
    }

    @Test func deletingTheCaptionsForgetsTheSuggestion() async throws {
        let (editor, _) = try await shortWithCaption()
        let model = editor.model
        model.captioning.languageSuggestion = .italian
        editor.step { model.removeAllCaptions() }
        #expect(model.captioning.languageSuggestion == nil)
    }

    @Test func languageNamesInSentencesAreEnglish() {
        #expect(CaptionLanguage.italian.englishName == "Italian")
        #expect(CaptionLanguage.italian.displayName == "Italiano")
    }
}
