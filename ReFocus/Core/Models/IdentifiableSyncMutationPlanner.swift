import Foundation

/// Shared merge/push rules for UUID-keyed sync entities (focus modes, schedules).
/// Remote deletes win once an id has been synced — unless the user has a pending
/// local mutation for that same id (offline re-create / edit queue).
enum IdentifiableSyncMutationPlanner {
    static func mergeDecision(
        localBaseRevision: Int64,
        pendingMutationID: UUID?,
        acknowledgedMutationID: UUID?,
        remoteVersion: SyncRecordVersion
    ) -> SyncMergeDecision {
        SyncMergeResolver.decision(
            localBaseRevision: localBaseRevision,
            pendingMutationID: pendingMutationID,
            acknowledgedMutationID: acknowledgedMutationID,
            remote: remoteVersion
        )
    }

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

    /// Push only local-only rows plus rows that already carry a pending or
    /// failed mutation. Remote-present locals without a dirty descriptor must
    /// not be re-uploaded — that overwrites another device's edit.
    static func idsToPush(
        localIds: [UUID],
        remoteIds: Set<UUID>,
        previouslySyncedIds: Set<UUID>,
        pendingRemoteDeleteIds: Set<UUID>,
        pendingSyncIds: Set<UUID>,
        failedSyncIds: Set<UUID> = []
    ) -> Set<UUID> {
        let localOnly = Set(
            localOnlyIdsForPush(
                localIds: localIds,
                remoteIds: remoteIds,
                previouslySyncedIds: previouslySyncedIds,
                pendingRemoteDeleteIds: pendingRemoteDeleteIds,
                pendingSyncIds: pendingSyncIds
            )
        )
        return localOnly.union(pendingSyncIds).union(failedSyncIds)
    }
}
