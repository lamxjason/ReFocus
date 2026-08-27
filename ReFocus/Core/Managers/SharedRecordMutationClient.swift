import Foundation
import Supabase

enum SharedRecordMutationClientError: LocalizedError {
    case missingAuthoritativeResult
    case unresolvedConflict

    var errorDescription: String? {
        switch self {
        case .missingAuthoritativeResult:
            return "The sync service did not return an authoritative record."
        case .unresolvedConflict:
            return "A newer change arrived while syncing. ReFocus kept your local change ready to retry."
        }
    }
}

private struct SharedRecordMutationParameters<Payload: Encodable & Sendable>: Encodable, Sendable {
    let recordID: UUID
    let mutationID: UUID
    let baseRevision: Int64
    let modifiedByDeviceID: UUID
    let deleteRecord: Bool
    let payload: Payload

    enum CodingKeys: String, CodingKey {
        case recordID = "p_record_id"
        case mutationID = "p_mutation_id"
        case baseRevision = "p_base_revision"
        case modifiedByDeviceID = "p_modified_by_device_id"
        case deleteRecord = "p_delete_record"
        case payload = "p_payload"
    }
}

@MainActor
enum SharedRecordMutationClient {
    static func mutate<Record: Decodable & Sendable, Payload: Encodable & Sendable>(
        using supabase: SupabaseManager,
        rpc: String,
        descriptor: SyncMutationDescriptor,
        payload: Payload
    ) async throws -> SharedSyncMutationResult<Record> {
        let parameters = SharedRecordMutationParameters(
            recordID: descriptor.recordID,
            mutationID: descriptor.mutationID,
            baseRevision: descriptor.baseRevision,
            modifiedByDeviceID: descriptor.modifiedByDeviceID,
            deleteRecord: descriptor.kind == .delete,
            payload: payload
        )

        let results: [SharedSyncMutationResult<Record>] = try await supabase.client
            .rpc(rpc, params: parameters)
            .execute()
            .value

        guard let result = results.first else {
            throw SharedRecordMutationClientError.missingAuthoritativeResult
        }
        return result
    }
}
