import XCTest
@testable import ReFocus

final class ScheduleEditorCopyPlannerTests: XCTestCase {
    func testNewAndEditTitles() {
        XCTAssertEqual(ScheduleEditorCopyPlanner.title(isEditing: false), "New schedule")
        XCTAssertEqual(ScheduleEditorCopyPlanner.title(isEditing: true), "Edit schedule")
        XCTAssertEqual(ScheduleEditorCopyPlanner.subtitle, "Days, time, and blocks.")
    }

    func testTimeDetailUsesTwelveHourClock() {
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.timeDetail(startMinutes: 9 * 60, endMinutes: 12 * 60),
            "9:00 AM – 12:00 PM"
        )
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.clockLabel(minutes: 17 * 60 + 30),
            "5:30 PM"
        )
    }

    func testDaysDetailMatchesCommonSets() {
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.daysDetail(.none),
            "Choose days."
        )
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.daysDetail(.weekdays),
            "Weekdays"
        )
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.daysDetail(
                ScheduleEditorCopyPlanner.daysSummary(
                    isEmpty: false,
                    isWeekdays: false,
                    isWeekend: false,
                    isEveryDay: false,
                    customLabel: "Mon, Wed"
                )
            ),
            "Mon, Wed"
        )
    }

    func testBlocksDetailNeverClaimsProtection() {
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.blocksDetail(appCount: 0, siteCount: 0),
            "Choose apps or sites."
        )
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.blocksDetail(appCount: 2, siteCount: 1),
            "2 apps, 1 site"
        )
        XCTAssertFalse(
            ScheduleEditorCopyPlanner.blocksDetail(appCount: 2, siteCount: 1)
                .localizedCaseInsensitiveContains("protect")
        )
        XCTAssertFalse(
            ScheduleEditorCopyPlanner.blocksDetail(appCount: 2, siteCount: 1)
                .localizedCaseInsensitiveContains("block")
        )
    }

    func testAutomaticNameJoinsDaysAndTime() {
        XCTAssertEqual(
            ScheduleEditorCopyPlanner.automaticName(
                daysDetail: "Weekdays",
                timeDetail: "9:00 AM – 5:00 PM"
            ),
            "Weekdays · 9:00 AM – 5:00 PM"
        )
    }
}
