import Foundation

/// The languages captions can be made in. Each has an on-device speech model.
public enum CaptionLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case italian = "it"
    case german = "de"
    case french = "fr"
    case spanish = "es"
    case portuguese = "pt"

    public var id: String { rawValue }

    /// The language's own name, so each speaker recognises theirs.
    public var displayName: String {
        switch self {
        case .english: "English"
        case .italian: "Italiano"
        case .german: "Deutsch"
        case .french: "Français"
        case .spanish: "Español"
        case .portuguese: "Português"
        }
    }

    /// The language's name in English, for the app's sentences ("This sounds like Italian").
    public var englishName: String {
        switch self {
        case .english: "English"
        case .italian: "Italian"
        case .german: "German"
        case .french: "French"
        case .spanish: "Spanish"
        case .portuguese: "Portuguese"
        }
    }

    /// The language the user's Mac is set to, when it is one of ours.
    public static func preferred(for locale: Locale = .current) -> CaptionLanguage {
        locale.language.languageCode.flatMap { CaptionLanguage(rawValue: $0.identifier) } ?? .english
    }
}

/// The spoken-language choice for making captions: one language, or found by listening.
public enum CaptionLanguageChoice: Hashable, Identifiable, Sendable {
    case automatic
    case language(CaptionLanguage)

    public var id: String {
        switch self {
        case .automatic: "auto"
        case .language(let language): language.rawValue
        }
    }

    public var displayName: String {
        switch self {
        case .automatic: "Find automatically"
        case .language(let language): language.displayName
        }
    }

    static var allCases: [CaptionLanguageChoice] { [.automatic] + CaptionLanguage.allCases.map { .language($0) } }
}

/// The simple choice of where captions go, offered instead of a free slider.
public enum CaptionPlacement: String, CaseIterable, Identifiable, Sendable {
    case top, middle, bottom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .top: "Top"
        case .middle: "Middle"
        case .bottom: "Bottom"
        }
    }

    public var verticalPosition: Double {
        switch self {
        case .top: 0.25
        case .middle: 0.5
        case .bottom: 0.66
        }
    }

    /// The placement closest to a stored position.
    public init(_ position: Double) {
        self = Self.allCases.min { abs($0.verticalPosition - position) < abs($1.verticalPosition - position) } ?? .bottom
    }
}
