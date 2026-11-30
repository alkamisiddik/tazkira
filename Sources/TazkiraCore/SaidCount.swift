import Foundation

/// How many Remembrances the user marked as said today. A new day starts from zero.
public struct SaidCount: Codable, Equatable, Sendable {
    private var count = 0
    private var lastSaid: Date?

    public init() {}

    public func today(at now: Date, calendar: Calendar = .current) -> Int {
        guard let lastSaid, calendar.isDate(lastSaid, inSameDayAs: now) else { return 0 }
        return count
    }

    /// Returns the new count for today.
    @discardableResult
    public mutating func add(at now: Date, calendar: Calendar = .current) -> Int {
        count = today(at: now, calendar: calendar) + 1
        lastSaid = now
        return count
    }
}
