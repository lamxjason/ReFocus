import Foundation
import XCTest
@testable import ReFocus

final class TimerOfflineStopPlannerTests: XCTestCase {
    func testQueuedStopRequiresMatchingSessionAndVersion() {
        let sessionID = UUID(uuidString: "50000000-0000-0000-0000-000000000001")!
        let queuedAt = Date(timeIntervalSince1970: 1_721_391_600)

        XCTAssertTrue(
            TimerOfflineStopPlanner.shouldApply(
                pendingSessionId: sessionID.uuidString,
                pendingExpectedVersion: 4,
                pendingQueuedAt: queuedAt,
                remoteSessionId: sessionID,
                remoteActiveSessionId: sessionID,
                remoteStateVersion: 4,
                remoteStartTime: queuedAt.addingTimeInterval(-60),
                remoteIsActive: true
            )
        )
        XCTAssertFalse(
            TimerOfflineStopPlanner.shouldApply(
                pendingSessionId: sessionID.uuidString,
                pendingExpectedVersion: 4,
                pendingQueuedAt: queuedAt,
                remoteSessionId: sessionID,
                remoteActiveSessionId: sessionID,
                remoteStateVersion: 5,
                remoteStartTime: queuedAt.addingTimeInterval(-60),
                remoteIsActive: true
            )
        )
    }
}
