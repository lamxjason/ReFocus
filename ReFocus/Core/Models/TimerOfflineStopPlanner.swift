import Foundation

/// Decides whether a queued offline timer stop should deactivate the current
/// cloud timer row. Session-scoped by design: a stop from device A must never
/// kill a newer Focus session that device B started while A was offline.
enum TimerOfflineStopPlanner {
    static func shouldApply(
        pendingSessionId: String?,
        pendingExpectedVersion: Int64?,
        pendingQueuedAt: Date,
        remoteSessionId: UUID,
        remoteActiveSessionId: UUID?,
        remoteStateVersion: Int64,
        remoteStartTime: Date?,
        remoteIsActive: Bool
    ) -> Bool {
        guard remoteIsActive else { return false }

        let cloudSessionId = (remoteActiveSessionId ?? remoteSessionId).uuidString
        if let pendingSessionId {
            guard pendingSessionId == cloudSessionId else { return false }
            if let pendingExpectedVersion {
                return pendingExpectedVersion == remoteStateVersion
            }
            return true
        }

        // Legacy queues (no session id): only stop sessions that already
        // existed when the offline stop was queued.
        if let remoteStartTime {
            return remoteStartTime <= pendingQueuedAt
        }
        return false
    }
}
