import Foundation
import Testing
import TazkiraCore

@Suite struct SaidCountTests {
    // Dhaka, so midnight there is not midnight UTC.
    let dhaka: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Dhaka")!
        return calendar
    }()

    @Test func countsUpDuringTheDayAndStartsAgainAfterLocalMidnight() throws {
        let evening = try #require(dhaka.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 23, minute: 50)))
        var said = SaidCount()
        #expect(said.today(at: evening, calendar: dhaka) == 0)
        #expect(said.add(at: evening, calendar: dhaka) == 1)
        #expect(said.add(at: evening.adding(minutes: 5), calendar: dhaka) == 2)

        let afterMidnight = evening.adding(minutes: 15)
        #expect(said.today(at: afterMidnight, calendar: dhaka) == 0)
        #expect(said.add(at: afterMidnight, calendar: dhaka) == 1)
    }

    @Test func todaysCountSurvivesSavingAndOldSettingsStartAtZero() throws {
        var state = SchedulerState()
        state.said.add(at: start)
        state.said.add(at: start)
        let reloaded = try JSONDecoder().decode(SchedulerState.self, from: JSONEncoder().encode(state))
        #expect(reloaded.said.today(at: start) == 2)

        let old = try JSONDecoder().decode(SchedulerState.self, from: Data(#"{"intervalMinutes":15}"#.utf8))
        #expect(old.said.today(at: start) == 0)
    }
}
