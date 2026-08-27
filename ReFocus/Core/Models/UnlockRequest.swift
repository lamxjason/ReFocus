import Foundation

// MARK: - Unlock Request Model

/// Request from user to unlock blocked apps, requiring partner approval
struct UnlockRequest: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var userId: UUID
    var status: RequestStatus
    var requiredApprovals: Int
    var receivedApprovals: Int
    var requestReason: String?
    var createdAt: Date
    var expiresAt: Date
    var resolvedAt: Date?
    var requestingDeviceId: String

    enum RequestStatus: String, Codable, Sendable {
        case pending
        case approved
        case expired
        case cancelled
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case status
        case requiredApprovals = "required_approvals"
        case receivedApprovals = "received_approvals"
        case requestReason = "request_reason"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case resolvedAt = "resolved_at"
        case requestingDeviceId = "requesting_device_id"
    }

    // MARK: - Computed Properties

    var isApproved: Bool {
        status == .approved || receivedApprovals >= requiredApprovals
    }

    var isPending: Bool {
        status == .pending && !hasExpired
    }

    var hasExpired: Bool {
        Date() > expiresAt
    }
}
