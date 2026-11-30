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
    public let banglaTransliteration: String
    public let meaning: String
    public let banglaMeaning: String
    public let source: String

    public init(id: String, kind: Kind, arabic: String, transliteration: String, banglaTransliteration: String,
                meaning: String, banglaMeaning: String, source: String) {
        self.id = id
        self.kind = kind
        self.arabic = arabic
        self.transliteration = transliteration
        self.banglaTransliteration = banglaTransliteration
        self.meaning = meaning
        self.banglaMeaning = banglaMeaning
        self.source = source
    }
}

extension Remembrance {
    public func sound(in language: Language) -> String { language == .bangla ? banglaTransliteration : transliteration }
    public func meaning(in language: Language) -> String { language == .bangla ? banglaMeaning : meaning }
}
