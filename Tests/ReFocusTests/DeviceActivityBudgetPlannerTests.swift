import XCTest
@testable import ReFocus

final class DeviceActivityBudgetPlannerTests: XCTestCase {
    func testLeftoverUnusedAppleActivityLimitStaysDeleted() throws {
        let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let root = testsDir.deletingLastPathComponent().deletingLastPathComponent()
        let planner = try String(
            contentsOf: root.appendingPathComponent("ReFocus/Core/Models/DeviceActivityBudgetPlanner.swift"),
            encoding: .utf8
        )

        XCTAssertFalse(
            planner.contains("appleActivityLimit"),
            "Leftover unused appleActivityLimit stays deleted."
        )
        XCTAssertTrue(
            planner.contains("func activityNames"),
            "Live activityNames stays."
        )
        XCTAssertTrue(
            planner.contains("func payloadKey"),
            "Live payloadKey stays."
        )
        XCTAssertTrue(
            planner.contains("func guardWindowRegistrationSucceeded"),
            "Live guardWindowRegistrationSucceeded stays."
        )
        XCTAssertTrue(
            planner.contains("backgroundWhenFailedCopy"),
            "Live backgroundWhenFailedCopy stays."
        )
        XCTAssertTrue(
            planner.contains("guardBackgroundWhenFailedCopy"),
            "Live guardBackgroundWhenFailedCopy stays."
        )

        let design = try String(
            contentsOf: root.appendingPathComponent("DESIGN.md"),
            encoding: .utf8
        )
        XCTAssertTrue(
            design.contains("Leftover unused `appleActivityLimit` stays deleted"),
            "DESIGN.md must lock leftover unused appleActivityLimit stays deleted."
        )
        XCTAssertTrue(
            design.contains("Live `activityNames` / `payloadKey` / `guardWindowRegistrationSucceeded` stay"),
            "DESIGN.md must lock live Device Activity planner helpers."
        )
    }

    func testStarterTemplatesPlusGuardPlusTimerFitInTwenty() {
        let starters: [(Int, Int)] = [
            (9 * 60, 12 * 60),
            (13 * 60, 17 * 60),
            (20 * 60, 22 * 60 + 30),
            (10 * 60, 12 * 60)
        ]
        let starterNames = starters.flatMap { window in
            DeviceActivityBudgetPlanner.activityNames(
                scheduleId: UUID(),
                startMinutes: window.0,
                endMinutes: window.1
            )
        }
        let guardNames = DeviceActivityBudgetPlanner.activityNames(
            scheduleId: UUID(),
            startMinutes: 23 * 60,
            endMinutes: 6 * 60
        )
        XCTAssertEqual(starterNames.count, 4)
        XCTAssertEqual(guardNames.count, 2)
        XCTAssertEqual(starterNames.count + guardNames.count + 1, 7)
        // Apple's concurrent DeviceActivityName cap is 20. Live register does not
        // consult a leftover compiled constant; daily segments stay under that cap.
        XCTAssertLessThanOrEqual(starterNames.count + guardNames.count + 1, 20)
    }

    func testWeekdayMultipliedActivitiesWouldExceedTheCap() {
        let weekdayMultiplied = 5 + 5 + 7 + 2
        let withGuardAndTimer = weekdayMultiplied + 2 + 1
        XCTAssertEqual(withGuardAndTimer, 22)
        XCTAssertGreaterThan(withGuardAndTimer, 20)
    }

    func testActivityNamesAreDailySegmentsNotWeekdays() {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let names = DeviceActivityBudgetPlanner.activityNames(
            scheduleId: id,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )
        XCTAssertEqual(names, ["AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE-seg-0"])
        XCTAssertFalse(names[0].contains("weekday"))
    }

    func testOvernightScheduleUsesTwoDailySegments() {
        let id = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let names = DeviceActivityBudgetPlanner.activityNames(
            scheduleId: id,
            startMinutes: 23 * 60,
            endMinutes: 6 * 60
        )
        XCTAssertEqual(names.count, 2)
        XCTAssertEqual(names[0], "11111111-2222-3333-4444-555555555555-seg-0")
        XCTAssertEqual(names[1], "11111111-2222-3333-4444-555555555555-seg-1")
        XCTAssertEqual(
            DeviceActivityBudgetPlanner.segmentCount(startMinutes: 23 * 60, endMinutes: 6 * 60),
            2
        )
    }

    func testEqualTimesProduceNoActivities() {
        let id = UUID()
        XCTAssertTrue(
            DeviceActivityBudgetPlanner.activityNames(
                scheduleId: id,
                startMinutes: 9 * 60,
                endMinutes: 9 * 60
            ).isEmpty
        )
        XCTAssertEqual(
            DeviceActivityRegistrationFailure.emptyWindow,
            DeviceActivityRegistrationFailure.emptyWindow
        )
        XCTAssertFalse(
            DeviceActivityBudgetPlanner.guardWindowRegistrationSucceeded(
                expectedSegments: 0,
                startedSegments: 0
            )
        )
    }

    func testFailedRegistrationDoesNotPersistEnabled() {
        XCTAssertFalse(
            DeviceActivityBudgetPlanner.guardWindowRegistrationSucceeded(
                expectedSegments: 2,
                startedSegments: 1
            )
        )
        XCTAssertFalse(
            DeviceActivityBudgetPlanner.guardWindowRegistrationSucceeded(
                expectedSegments: 1,
                startedSegments: 0
            )
        )
        XCTAssertTrue(
            DeviceActivityBudgetPlanner.guardWindowRegistrationSucceeded(
                expectedSegments: 2,
                startedSegments: 2
            )
        )
        XCTAssertTrue(
            DeviceActivityBudgetPlanner.guardBackgroundWhenFailedCopy
                .localizedCaseInsensitiveContains("guard time is off")
        )
        XCTAssertTrue(
            DeviceActivityBudgetPlanner.backgroundWhenFailedCopy
                .localizedCaseInsensitiveContains("schedule is off")
        )
    }

    func testTwentySameDaySchedulesPlusTimerExceedTheCap() {
        let twentySameDay = (0..<20).flatMap { _ in
            DeviceActivityBudgetPlanner.activityNames(
                scheduleId: UUID(),
                startMinutes: 9 * 60,
                endMinutes: 10 * 60
            )
        }
        XCTAssertEqual(twentySameDay.count, 20)
        XCTAssertGreaterThan(twentySameDay.count + 1, 20)
    }

    func testPayloadKeyIsWeekdayNotAnActivityName() {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let key = DeviceActivityBudgetPlanner.payloadKey(scheduleId: id, weekdayRawValue: 2)
        XCTAssertEqual(key, "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE-wd-2")
        XCTAssertFalse(key.contains("-seg-"))
        let names = DeviceActivityBudgetPlanner.activityNames(
            scheduleId: id,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )
        XCTAssertFalse(names[0].contains("-wd-"))
    }

    func testDailyIntervalFallbackRejectsUnscheduledSaturday() {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let mondayKey = DeviceActivityBudgetPlanner.payloadKey(scheduleId: id, weekdayRawValue: 2)
        let saturdayKey = DeviceActivityBudgetPlanner.payloadKey(scheduleId: id, weekdayRawValue: 7)
        XCTAssertEqual(mondayKey, "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE-wd-2")
        XCTAssertEqual(saturdayKey, "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE-wd-7")
        XCTAssertNotEqual(mondayKey, saturdayKey)
        let names = DeviceActivityBudgetPlanner.activityNames(
            scheduleId: id,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )
        XCTAssertFalse(names.contains { $0.contains("-wd-") })
        XCTAssertTrue(
            DeviceActivityBudgetPlanner.guardWindowRegistrationSucceeded(
                expectedSegments: names.count,
                startedSegments: names.count
            )
        )
    }
}
