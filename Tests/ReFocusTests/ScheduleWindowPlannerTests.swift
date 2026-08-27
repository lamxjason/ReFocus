import XCTest
@testable import ReFocus

final class ScheduleWindowPlannerTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        self.calendar = calendar
    }

    func testOvernightMondayNightIsOnAtTuesday0100() {
        XCTAssertTrue(
            ScheduleWindowPlanner.contains(
                startMinutes: 23 * 60,
                endMinutes: 6 * 60,
                selectedWeekdays: [2],
                at: date(day: 18, hour: 1, minute: 0),
                calendar: calendar
            )
        )
    }

    func testOvernightMondayNightIsOffAtTuesday0600() {
        XCTAssertFalse(
            ScheduleWindowPlanner.contains(
                startMinutes: 23 * 60,
                endMinutes: 6 * 60,
                selectedWeekdays: [2],
                at: date(day: 18, hour: 6, minute: 0),
                calendar: calendar
            )
        )
    }

    func testSameDayMatcherStillWorks() {
        XCTAssertTrue(
            ScheduleWindowPlanner.contains(
                startMinutes: 9 * 60,
                endMinutes: 17 * 60,
                selectedWeekdays: [2],
                at: date(day: 17, hour: 12, minute: 0),
                calendar: calendar
            )
        )
        XCTAssertFalse(
            ScheduleWindowPlanner.contains(
                startMinutes: 9 * 60,
                endMinutes: 17 * 60,
                selectedWeekdays: [2],
                at: date(day: 17, hour: 18, minute: 0),
                calendar: calendar
            )
        )
    }

    func testEqualStartAndEndIsInvalid() {
        XCTAssertFalse(
            ScheduleWindowPlanner.isValid(
                startMinutes: 9 * 60,
                endMinutes: 9 * 60,
                hasDays: true
            )
        )
        XCTAssertTrue(
            ScheduleWindowPlanner.isValid(
                startMinutes: 23 * 60,
                endMinutes: 6 * 60,
                hasDays: true
            )
        )
    }

    func testOvernightDurationAndRemaining() {
        XCTAssertEqual(
            ScheduleWindowPlanner.durationMinutes(startMinutes: 23 * 60, endMinutes: 6 * 60),
            7 * 60
        )
        XCTAssertEqual(
            ScheduleWindowPlanner.durationMinutes(startMinutes: 22 * 60, endMinutes: 6 * 60),
            8 * 60
        )
        XCTAssertEqual(
            ScheduleWindowPlanner.durationMinutes(startMinutes: 9 * 60, endMinutes: 17 * 60),
            8 * 60
        )
        XCTAssertEqual(
            ScheduleWindowPlanner.durationMinutes(startMinutes: 9 * 60, endMinutes: 9 * 60),
            0
        )
        XCTAssertEqual(
            ScheduleWindowPlanner.durationMinutes(startMinutes: 22 * 60, endMinutes: 6 * 60 + 30),
            510
        )
        let remaining = ScheduleWindowPlanner.remainingSeconds(
            startMinutes: 23 * 60,
            endMinutes: 6 * 60,
            selectedWeekdays: [2],
            now: date(day: 18, hour: 1, minute: 0),
            calendar: calendar
        )
        XCTAssertEqual(remaining, 5 * 60 * 60)
    }

    func testOvernightSaturdayNightIsOnSundayMorning() {
        XCTAssertTrue(
            ScheduleWindowPlanner.contains(
                startMinutes: 22 * 60,
                endMinutes: 2 * 60,
                selectedWeekdays: [7],
                at: date(day: 16, hour: 1, minute: 0),
                calendar: calendar
            )
        )
        XCTAssertFalse(
            ScheduleWindowPlanner.contains(
                startMinutes: 22 * 60,
                endMinutes: 2 * 60,
                selectedWeekdays: [7],
                at: date(day: 16, hour: 2, minute: 0),
                calendar: calendar
            )
        )
        XCTAssertEqual(
            ScheduleWindowPlanner.remainingSeconds(
                startMinutes: 22 * 60,
                endMinutes: 2 * 60,
                selectedWeekdays: [7],
                now: date(day: 16, hour: 1, minute: 0),
                calendar: calendar
            ),
            60 * 60
        )
    }

    func testRemainingSecondsNilOutsideWindow() {
        XCTAssertFalse(
            ScheduleWindowPlanner.isValid(
                startMinutes: 9 * 60,
                endMinutes: 17 * 60,
                hasDays: false
            )
        )
        XCTAssertNil(
            ScheduleWindowPlanner.remainingSeconds(
                startMinutes: 9 * 60,
                endMinutes: 17 * 60,
                selectedWeekdays: [2],
                now: date(day: 17, hour: 18, minute: 0),
                calendar: calendar
            )
        )
        XCTAssertEqual(
            ScheduleWindowPlanner.remainingSeconds(
                startMinutes: 9 * 60,
                endMinutes: 17 * 60,
                selectedWeekdays: [2],
                now: date(day: 17, hour: 12, minute: 0),
                calendar: calendar
            ),
            5 * 60 * 60
        )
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
