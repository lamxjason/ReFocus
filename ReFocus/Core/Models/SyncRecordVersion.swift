import Foundation

/// Server-authored ordering metadata shared by every cross-device record.
///
/// `revision` is the only ordering source. Client clocks are retained for
/// diagnostics, but never decide which mutation wins.
struct SyncRecordVersion: Codable, Equatable, Sendable {
    let revision: Int64
    let modifiedAt: Date
    let modifiedByDeviceID: UUID
    let deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case revision
        case modifiedAt = "modified_at"
        case modifiedByDeviceID = "modified_by_device_id"
        case deletedAt = "deleted_at"
    }

    var isDeleted: Bool {
        deletedAt != nil
    }
}

enum SyncMergeDecision: Equatable, Sendable {
    case acceptRemote
    case retainLocalAndRetry
    case acknowledgeLocal
}

enum SyncMutationKind: String, Codable, Equatable, Sendable {
    case upsert
    case delete
}

enum SharedSyncMutationOutcome: String, Codable, Equatable, Sendable {
    case applied
    case alreadyApplied = "already_applied"
    case staleRevision = "stale_revision"
}

struct SharedSyncMutationResult<Record: Decodable & Sendable>: Decodable, Sendable {
    let outcome: SharedSyncMutationOutcome
    let authoritativeRecord: Record?

    enum CodingKeys: String, CodingKey {
        case outcome
        case authoritativeRecord = "authoritative_record"
    }
}

/// Stable client identity for one logical server mutation.
///
/// A transport retry reuses the descriptor, allowing the server to replay the
/// first result. A conflict rebase creates a new mutation ID against the
/// authoritative revision so the retry is a distinct logical mutation.
struct SyncMutationDescriptor: Codable, Equatable, Sendable {
    let recordID: UUID
    let mutationID: UUID
    let baseRevision: Int64
    let modifiedByDeviceID: UUID
    let kind: SyncMutationKind

    enum CodingKeys: String, CodingKey {
        case recordID = "record_id"
        case mutationID = "mutation_id"
        case baseRevision = "base_revision"
        case modifiedByDeviceID = "modified_by_device_id"
        case kind
    }

    func rebased(
        on authoritativeRevision: Int64,
        mutationID: UUID = UUID()
    ) -> SyncMutationDescriptor {
        SyncMutationDescriptor(
            recordID: recordID,
            mutationID: mutationID,
            baseRevision: authoritativeRevision,
            modifiedByDeviceID: modifiedByDeviceID,
            kind: kind
        )
    }
}

enum StaleRevisionPolicy {
    /// A stale_revision on a clean (non-dirty) row means accept remote.
    /// Only a user-initiated pending mutation rebases and retries.
    static func shouldAcceptRemote(isLocallyDirty: Bool, remoteIsDeleted: Bool) -> Bool {
        remoteIsDeleted || !isLocallyDirty
    }
}

enum SyncMergeResolver {
    static func decision(
        localBaseRevision: Int64,
        pendingMutationID: UUID?,
        acknowledgedMutationID: UUID?,
        remote: SyncRecordVersion
    ) -> SyncMergeDecision {
        if let pendingMutationID,
           acknowledgedMutationID == pendingMutationID {
            return .acknowledgeLocal
        }

        // A server tombstone is authoritative even when an older device still
        // carries an update intent. This prevents resurrection after delete.
        if remote.isDeleted {
            return .acceptRemote
        }

        if pendingMutationID != nil {
            return .retainLocalAndRetry
        }

        // With no unsent local intent, the server row is authoritative. The
        // revision comparison remains explicit to document the ordering rule
        // and make accidental timestamp-based merging harder to introduce.
        if remote.revision >= localBaseRevision {
            return .acceptRemote
        }

        return .acceptRemote
    }
}
