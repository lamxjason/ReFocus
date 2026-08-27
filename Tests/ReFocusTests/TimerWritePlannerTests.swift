import Foundation
import XCTest
@testable import ReFocus

final class TimerWritePlannerTests: XCTestCase {
    private let timerID = UUID(uuidString: "40000000-0000-0000-0000-000000000001")!
    private let userID = UUID(uuidString: "40000000-0000-0000-0000-000000000002")!
    private let sessionID = UUID(uuidString: "40000000-0000-0000-0000-000000000003")!
    private let now = Date(timeIntervalSince1970: 1_721_391_600)

    func testExpectedSessionIdReturnsActiveSessionIdentity() {
        let state = timerState(isActive: true, activeSessionId: sessionID)

        XCTAssertEqual(TimerWritePlanner.expectedSessionId(forActiveState: state), sessionID)
    }

    func testExpectedSessionIdIsNilWhenInactive() {
        let state = timerState(isActive: false, activeSessionId: sessionID)

        XCTAssertNil(TimerWritePlanner.expectedSessionId(forActiveState: state))
    }

    func testExpectedSessionIdFallsBackToTimerIdWhenActiveSessionMissing() {
        let state = timerState(isActive: true, activeSessionId: nil)

        XCTAssertEqual(TimerWritePlanner.expectedSessionId(forActiveState: state), timerID)
    }

    private func timerState(isActive: Bool, activeSessionId: UUID?) -> SharedTimerState {
        SharedTimerState(
            id: timerID,
            userId: userID,
            isActive: isActive,
            startTime: now,
            endTime: now.addingTimeInterval(1_500),
            plannedDurationSeconds: 1_500,
            activeSessionId: activeSessionId,
            lastModifiedBy: "iphone",
            lastModifiedAt: now,
            stateVersion: 4,
            originDeviceId: "iphone"
        )
    }
}
