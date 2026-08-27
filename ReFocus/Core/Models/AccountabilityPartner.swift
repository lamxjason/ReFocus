import Foundation

// MARK: - Partnership Model

/// Represents a partnership between a user and their accountability partner
struct AccountabilityPartnership: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var userId: UUID
    var partnerUserId: UUID
    var status: PartnershipStatus
    var createdAt: Date

    enum PartnershipStatus: String, Codable, Sendable {
        case pending
        case active
        case revoked
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case partnerUserId = "partner_user_id"
        case status
        case createdAt = "created_at"
    }
}

// MARK: - Config Model

/// Per-user accountability configuration
struct AccountabilityConfig: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var userId: UUID
    var isEnabled: Bool
    var createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case isEnabled = "is_enabled"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    static func defaultConfig(for userId: UUID) -> AccountabilityConfig {
        AccountabilityConfig(
            id: UUID(),
            userId: userId,
            isEnabled: false,
            createdAt: Date(),
            updatedAt: Date()
        )
    }
}
