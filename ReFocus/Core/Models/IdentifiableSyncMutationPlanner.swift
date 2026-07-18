import Foundation

/// Shared merge/push rules for UUID-keyed sync entities (focus modes, schedules).
/// Remote deletes win once an id has been synced — unless the user has a pending
/// local mutation for that same id (offline re-create / edit queue).
enum IdentifiableSyncMutationPlanner {
    static func shouldRetainLocal(
        id: UUID,
        remoteIds: Set<UUID>,
        previouslySyncedIds: Set<UUID>,
        pendingRemoteDeleteIds: Set<UUID>,
        pendingSyncIds: Set<UUID>
    ) -> Bool {
        if pendingRemoteDeleteIds.contains(id) {
            return false
        }
        if previouslySyncedIds.contains(id)
            && !remoteIds.contains(id)
            && !pendingSyncIds.contains(id) {
            return false
        }
        return true
    }

    static func localOnlyIdsForPush(
        localIds: [UUID],
        remoteIds: Set<UUID>,
        previouslySyncedIds: Set<UUID>,
        pendingRemoteDeleteIds: Set<UUID>,
        pendingSyncIds: Set<UUID>
    ) -> [UUID] {
        localIds.filter { id in
            guard !remoteIds.contains(id) else { return false }
            guard !pendingRemoteDeleteIds.contains(id) else { return false }
            if previouslySyncedIds.contains(id) && !pendingSyncIds.contains(id) {
                return false
            }
            return true
        }
    }
}
