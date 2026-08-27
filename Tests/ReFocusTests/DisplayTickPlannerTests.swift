import XCTest
@testable import ReFocus

final class DisplayTickPlannerTests: XCTestCase {
    func testActiveRemainingUsesEndTimeNotIdle() {
        let now = Date(timeIntervalSince1970: 1_000)
        let end = now.addingTimeInterval(125)
        XCTAssertEqual(
            DisplayTickPlanner.remainingSeconds(
                now: now,
                endTime: end,
                isActive: true,
                idleSeconds: 25 * 60
            ),
            125
        )
    }

    func testIdleUsesPlannedSeconds() {
        XCTAssertEqual(
            DisplayTickPlanner.remainingSeconds(
                now: Date(),
                endTime: nil,
                isActive: false,
                idleSeconds: 1500
            ),
            1500
        )
    }

    func testClockStringIsMinuteSecondUntilAnHour() {
        XCTAssertEqual(DisplayTickPlanner.clockString(remainingSeconds: 125), "02:05")
        XCTAssertEqual(DisplayTickPlanner.clockString(remainingSeconds: 3601), "1:00:01")
    }

    func testTenHertzSameSecondDoesNotPublish() {
        XCTAssertFalse(
            DisplayTickPlanner.shouldPublishDisplayRemaining(
                previousPublishedSeconds: 20,
                remaining: 20.4
            )
        )
        XCTAssertTrue(
            DisplayTickPlanner.shouldPublishDisplayRemaining(
                previousPublishedSeconds: 20,
                remaining: 19.9
            )
        )
        XCTAssertTrue(
            DisplayTickPlanner.shouldPublishDisplayRemaining(
                previousPublishedSeconds: 1,
                remaining: 0
            )
        )
    }

    func testLogicTickIsOneSecondNotOneHundredMilliseconds() {
        XCTAssertEqual(DisplayTickPlanner.logicTickNanoseconds, 1_000_000_000)
        XCTAssertNotEqual(DisplayTickPlanner.logicTickNanoseconds, 100_000_000)
    }
}
