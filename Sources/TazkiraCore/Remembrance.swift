import Foundation

/// One piece of text to recite: a Zikr, a Dua or a Durood.
public struct Remembrance: Identifiable, Hashable, Sendable {
    public enum Kind: String, Sendable {
        case zikr = "Zikr"
        case dua = "Dua"
        case durood = "Durood"
    }

    public let id: String
    public let kind: Kind
    public let arabic: String
    public let transliteration: String
    /// How the Arabic sounds written in Bangla script, shown under the English transliteration.
    public let banglaTransliteration: String
    public let meaning: String
    public let source: String

    public init(id: String, kind: Kind, arabic: String, transliteration: String, banglaTransliteration: String, meaning: String, source: String) {
        self.id = id
        self.kind = kind
        self.arabic = arabic
        self.transliteration = transliteration
        self.banglaTransliteration = banglaTransliteration
        self.meaning = meaning
        self.source = source
    }
}
