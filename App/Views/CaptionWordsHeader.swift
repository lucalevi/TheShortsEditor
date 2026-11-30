import EditorCore
import SwiftUI

/// Above the words: show or hide them, the spoken language (and making them again in another),
/// and a suggestion when the words don't sound like the language picked.
struct CaptionWordsHeader: View {
    @Bindable var model: EditorModel

    private var captioning: CaptionsModel { model.captioning }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle("Show captions", isOn: Binding(get: { model.project.captions.isVisible }, set: { model.setCaptionsVisible($0) }))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                Spacer()
                CaptionsMoreMenu(model: model)
            }
            let language = captioning.languageForNewCaptions
            let missing = model.project.assetsNeedingTranscription(in: language)
            let switching = model.project.captionLanguageInUse.map { $0 != language } ?? false
            HStack(spacing: 6) {
                Text("Spoken language").font(.callout)
                // The captions' own language (never "Find automatically" once they exist).
                Picker("Spoken language", selection: Binding(get: { language }, set: { captioning.languageChoice = .language($0) })) {
                    ForEach(CaptionLanguage.allCases) { Text($0.displayName).tag($0) }
                }
                .labelsHidden()
                .controlSize(.small)
                .fixedSize()
                .help("The language people speak in your clips. Pick another to make the captions again in it.")
                Spacer(minLength: 0)
                if !missing.isEmpty {
                    Button(switching ? "Make in \(language.englishName)" : "Update") { captioning.make() }
                        .controlSize(.small)
                        .help(
                            switching
                                ? "Make the captions again in \(language.englishName), replacing these"
                                : "Make captions for clips and voice-overs that don't have them yet")
                }
            }
            if let suggestion = captioning.languageSuggestion {
                LanguageSuggestionBar(model: model, picked: model.project.captionLanguageInUse ?? language, suggestion: suggestion)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

/// "These sound like Italian, not English": the captions were made in a language picked by hand
/// and listening found another.
private struct LanguageSuggestionBar: View {
    let model: EditorModel
    let picked: CaptionLanguage
    let suggestion: CaptionLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("This sounds like \(suggestion.englishName), not \(picked.englishName).", systemImage: "exclamationmark.bubble")
                .font(.callout.weight(.semibold))
            Text("Captions in the wrong language come out as nonsense.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button("Make Them in \(suggestion.englishName)") { model.captioning.useSuggestedLanguage() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                Button("Keep \(picked.englishName)") { model.captioning.languageSuggestion = nil }
                    .controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.yellow.opacity(0.6)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Language suggestion")
    }
}
