import XCTest
@testable import ReFocus

final class SyncRefreshPlannerTests: XCTestCase {
    func testForegroundRefreshFetchesBeforeReplayingMutations() {
        let steps = SyncRefreshPlanner.foregroundSteps
        XCTAssertEqual(
            steps,
            [
                .refreshStats,
                .registerDevice,
                .fetchWebsites,
                .retryWebsiteMutations,
                .fetchModes,
                .retryModeMutations,
                .fetchSchedules,
                .retryScheduleMutations,
                .fetchTimer,
                .fetchSettings,
                .fetchSessions,
            ]
        )
        XCTAssertLessThan(
            steps.firstIndex(of: .fetchWebsites)!,
            steps.firstIndex(of: .retryWebsiteMutations)!
        )
        XCTAssertLessThan(
            steps.firstIndex(of: .fetchModes)!,
            steps.firstIndex(of: .retryModeMutations)!
        )
        XCTAssertLessThan(
            steps.firstIndex(of: .fetchSchedules)!,
            steps.firstIndex(of: .retryScheduleMutations)!
        )
    }

    func testPushIdsSkipRemotePresentRowsWithoutPendingMutation() {
        let localOnly = UUID()
        let remoteAlsoLocal = UUID()
        let pendingEdit = UUID()

        let pushIds = IdentifiableSyncMutationPlanner.idsToPush(
            localIds: [localOnly, remoteAlsoLocal, pendingEdit],
            remoteIds: [remoteAlsoLocal, pendingEdit],
            previouslySyncedIds: [remoteAlsoLocal, pendingEdit],
            pendingRemoteDeleteIds: [],
            pendingSyncIds: [pendingEdit],
            failedSyncIds: []
        )

        XCTAssertTrue(pushIds.contains(localOnly))
        XCTAssertTrue(pushIds.contains(pendingEdit))
        XCTAssertFalse(pushIds.contains(remoteAlsoLocal))
    }

    func testStaleRevisionOnCleanRowAcceptsRemote() {
        XCTAssertTrue(
            StaleRevisionPolicy.shouldAcceptRemote(
                isLocallyDirty: false,
                remoteIsDeleted: false
            )
        )
        XCTAssertFalse(
            StaleRevisionPolicy.shouldAcceptRemote(
                isLocallyDirty: true,
                remoteIsDeleted: false
            )
        )
        XCTAssertTrue(
            StaleRevisionPolicy.shouldAcceptRemote(
                isLocallyDirty: true,
                remoteIsDeleted: true
            )
        )
    }
}
