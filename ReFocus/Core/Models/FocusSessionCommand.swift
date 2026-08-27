import Foundation

enum FocusProtectionLevel: String, Codable, Sendable {
    case soft
    case strict
}

struct FocusSessionCommand: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case start
        case extend
        case stop
        case reconcileExpiry = "reconcile_expiry"
    }

    let commandId: UUID
    let kind: Kind
    let expectedSessionId: UUID?
    let expectedVersion: Int64?
    let requestedDurationSeconds: Int?
    let requestedExtensionSeconds: Int?
    let completionReason: FocusSessionEndReason?

    enum CodingKeys: String, CodingKey {
        case commandId = "command_id"
        case kind
        case expectedSessionId = "expected_session_id"
        case expectedVersion = "expected_version"
        case requestedDurationSeconds = "requested_duration_seconds"
        case requestedExtensionSeconds = "requested_extension_seconds"
        case completionReason = "completion_reason"
    }

    init(
        commandId: UUID,
        kind: Kind,
        expectedSessionId: UUID? = nil,
        expectedVersion: Int64? = nil,
        requestedDurationSeconds: Int? = nil,
        requestedExtensionSeconds: Int? = nil,
        completionReason: FocusSessionEndReason? = nil
    ) {
        self.commandId = commandId
        self.kind = kind
        self.expectedSessionId = expectedSessionId
        self.expectedVersion = expectedVersion
        self.requestedDurationSeconds = requestedDurationSeconds
        self.requestedExtensionSeconds = requestedExtensionSeconds
        self.completionReason = completionReason
    }
}

enum FocusSessionCommandOutcome: String, Codable, Sendable {
    case applied
    case alreadyApplied = "already_applied"
    case adoptedExisting = "adopted_existing"
    case stale
}
