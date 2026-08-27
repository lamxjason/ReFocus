import XCTest
@testable import ReFocus

final class ScheduleNextPlannerTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        self.calendar = calendar
    }

    func testOvernightIsNextBeforeStart() {
        let late = ScheduleNextPlanner.Window(
            id: "late",
            startMinutes: 22 * 60,
            endMinutes: 6 * 60,
            selectedWeekdays: [2]
        )
        let next = ScheduleNextPlanner.next(
            windows: [late],
            now: date(day: 17, hour: 21, minute: 30),
            calendar: calendar
        )
        XCTAssertEqual(next?.id, "late")
        XCTAssertEqual(
            ScheduleNextPlanner.secondsUntilNextStart(
                late,
                now: date(day: 17, hour: 21, minute: 30),
                calendar: calendar
            ),
            30 * 60
        )
    }

    func testOvernightInWindowIsCurrentNotNext() {
        let late = ScheduleNextPlanner.Window(
            id: "late",
            startMinutes: 22 * 60,
            endMinutes: 6 * 60,
            selectedWeekdays: [2]
        )
        XCTAssertNil(
            ScheduleNextPlanner.next(
                windows: [late],
                now: date(day: 18, hour: 1, minute: 0),
                calendar: calendar
            )
        )
    }

    func testSoonestStartWins() {
        let evening = ScheduleNextPlanner.Window(
            id: "evening",
            startMinutes: 21 * 60,
            endMinutes: 22 * 60,
            selectedWeekdays: [2]
        )
        let late = ScheduleNextPlanner.Window(
            id: "late",
            startMinutes: 22 * 60,
            endMinutes: 6 * 60,
            selectedWeekdays: [2]
        )
        let next = ScheduleNextPlanner.next(
            windows: [late, evening],
            now: date(day: 17, hour: 20, minute: 0),
            calendar: calendar
        )
        XCTAssertEqual(next?.id, "evening")
    }

    func testOvernightProgressDoesNotGoNegative() {
        let progress = ScheduleNextPlanner.progress(
            startMinutes: 22 * 60,
            endMinutes: 6 * 60,
            remainingSeconds: 5 * 3600
        )
        XCTAssertEqual(progress, 3.0 / 8.0, accuracy: 0.0001)
        XCTAssertGreaterThan(progress, 0)
        XCTAssertLessThan(progress, 1)
    }

    private func date(day: Int, hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 8
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components)!
    }
}
