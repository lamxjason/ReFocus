import Foundation
import XCTest
@testable import ReFocus

final class FocusSessionReconciliationTests: XCTestCase {
    private let timerID = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
    private let userID = UUID(uuidString: "10000000-0000-0000-0000-000000000002")!
    private let localSessionID = UUID(uuidString: "10000000-0000-0000-0000-000000000003")!
    private let remoteSessionID = UUID(uuidString: "10000000-0000-0000-0000-000000000004")!
    private let commandID = UUID(uuidString: "10000000-0000-0000-0000-000000000005")!
    private let now = Date(timeIntervalSince1970: 1_721_391_600)

    func testStaleStopNeverTargetsNewerSession() {
        let remote = state(sessionID: remoteSessionID, version: 9)
        let queuedStop = FocusSessionCommand(
            commandId: commandID,
            kind: .stop,
            expectedSessionId: localSessionID,
            expectedVersion: 4,
            completionReason: .userEnded
        )

        let decision = FocusSessionReconciliation.decision(
            local: nil,
            remote: remote,
            queuedCommand: queuedStop,
            now: now
        )

        XCTAssertEqual(decision, .discardStaleCommand)
    }

    func testOfflinePromotionKeepsLocalWhenDifferentSessionIsActive() {
        let local = state(sessionID: localSessionID, version: 0)
        let remote = state(sessionID: remoteSessionID, version: 3)

        let decision = FocusSessionReconciliation.decision(
            local: local,
            remote: remote,
            queuedCommand: nil,
            now: now
        )

        XCTAssertEqual(decision, .keepLocal)
    }

    func testSameSessionAdoptsNewerRemoteVersion() {
        let local = state(sessionID: localSessionID, version: 2)
        let remote = state(sessionID: localSessionID, version: 4)

        let decision = FocusSessionReconciliation.decision(
            local: local,
            remote: remote,
            queuedCommand: nil,
            now: now
        )

        XCTAssertEqual(decision, .adoptRemote)
    }

    func testStaleExtendNeverTargetsNewerSession() {
        let remote = state(sessionID: remoteSessionID, version: 9)
        let queuedExtend = FocusSessionCommand(
            commandId: commandID,
            kind: .extend,
            expectedSessionId: localSessionID,
            expectedVersion: 4,
            requestedExtensionSeconds: 300
        )

        let decision = FocusSessionReconciliation.decision(
            local: nil,
            remote: remote,
            queuedCommand: queuedExtend,
            now: now
        )

        XCTAssertEqual(decision, .discardStaleCommand)
    }

    func testMatchingExtendTargetsCurrentSession() {
        let remote = state(sessionID: remoteSessionID, version: 9)
        let queuedExtend = FocusSessionCommand(
            commandId: commandID,
            kind: .extend,
            expectedSessionId: remoteSessionID,
            expectedVersion: 9,
            requestedExtensionSeconds: 300
        )

        let decision = FocusSessionReconciliation.decision(
            local: nil,
            remote: remote,
            queuedCommand: queuedExtend,
            now: now
        )

        XCTAssertEqual(decision, .applyQueuedExtend)
    }

    private func state(sessionID: UUID, version: Int64) -> SharedTimerState {
        SharedTimerState(
            id: timerID,
            userId: userID,
            isActive: true,
            startTime: now.addingTimeInterval(-60),
            endTime: now.addingTimeInterval(1_440),
            plannedDurationSeconds: 1_500,
            activeSessionId: sessionID,
            lastModifiedBy: "device",
            lastModifiedAt: now,
            stateVersion: version,
            originDeviceId: "device"
        )
    }
}
