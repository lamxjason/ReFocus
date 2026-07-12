import Foundation

// MARK: - Friend

struct FocusFriend: Identifiable, Codable, Equatable {
    let id: UUID
    let userId: UUID
    let username: String
    let avatarURL: String?
    let currentStreak: Int
    let status: FriendStatus
    let addedAt: Date
    
    enum FriendStatus: String, Codable {
        case pending = "pending"
        case accepted = "accepted"
        case blocked = "blocked"
    }
}
