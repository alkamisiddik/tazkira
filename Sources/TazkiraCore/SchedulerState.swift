import Foundation

public struct SchedulerState: Codable, Equatable, Sendable {
    public var intervalMinutes: Int
    public var pauseEnd: Date?
    public var switchedOff: Set<String>
    public var hasLaunchedBefore: Bool
    public var pillStyle: PillStyleChoice
    public var language: Language

    public init(intervalMinutes: Int = 15, pauseEnd: Date? = nil, switchedOff: Set<String> = [],
                hasLaunchedBefore: Bool = false, pillStyle: PillStyleChoice = .island,
                language: Language = .english) {
        self.intervalMinutes = intervalMinutes
        self.pauseEnd = pauseEnd
        self.switchedOff = switchedOff
        self.hasLaunchedBefore = hasLaunchedBefore
        self.pillStyle = pillStyle
        self.language = language
    }

    // Settings saved before a field existed must still load.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        intervalMinutes = try container.decode(Int.self, forKey: .intervalMinutes)
        pauseEnd = try container.decodeIfPresent(Date.self, forKey: .pauseEnd)
        switchedOff = try container.decodeIfPresent(Set<String>.self, forKey: .switchedOff) ?? []
        // Anything saved at all means the app has run before.
        hasLaunchedBefore = try container.decodeIfPresent(Bool.self, forKey: .hasLaunchedBefore) ?? true
        // A style this version doesn't know must not throw away the rest of the settings.
        pillStyle = (try? container.decodeIfPresent(String.self, forKey: .pillStyle))
            .flatMap { $0 }.flatMap(PillStyleChoice.init(rawValue:)) ?? .island
        // Same for a language this version doesn't know.
        language = (try? container.decodeIfPresent(String.self, forKey: .language))
            .flatMap { $0 }.flatMap(Language.init(rawValue:)) ?? .english
    }
}

/// Which Pill Style the user picked. Settings lists the cases in this order.
public enum PillStyleChoice: String, Codable, CaseIterable, Sendable {
    case island, wings, dropCard, peek
}

/// The language the Pill shows how the Arabic sounds and what it means in. Settings lists the cases in this order.
public enum Language: String, Codable, CaseIterable, Sendable {
    case english, bangla
}

public struct IntervalError: Error, Equatable {
    public let minutes: Int
}

public struct LastRemembranceError: Error, Equatable {}
