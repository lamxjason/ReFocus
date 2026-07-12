import Foundation
import Supabase
import Combine

/// Manages trusted accountability features.
@MainActor
final class SocialManager: ObservableObject {
    static let shared = SocialManager()

    // MARK: - Published State

    @Published private(set) var friends: [FocusFriend] = []
    @Published private(set) var currentUsername: String?
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var error: Error?

    // MARK: - Dependencies

    private var supabase: SupabaseManager { .shared }

    private init() {}

    // MARK: - Friends

    func fetchFriends() async {
        guard supabase.isAuthenticated else { return }

        do {
            let userId = try supabase.requireUserId()

            let friendRows: [FriendRow] = try await supabase.client
                .from("friends")
                .select()
                .or("user_id.eq.\(userId.uuidString),friend_user_id.eq.\(userId.uuidString)")
                .eq("status", value: "accepted")
                .execute()
                .value

            let friendUserIds = Array(Set(friendRows.map { $0.otherUserId(currentUserId: userId) }))
            guard !friendUserIds.isEmpty else {
                friends = []
                return
            }

            let profiles: [SocialProfileRow] = try await supabase.client
                .from("user_stats")
                .select("user_id, username, avatar_url, current_streak")
                .in("user_id", values: friendUserIds.map { $0.uuidString })
                .execute()
                .value

            let profilesByUserId = Dictionary(uniqueKeysWithValues: profiles.map { ($0.userId, $0) })
            friends = friendRows.map { row in
                let friendUserId = row.otherUserId(currentUserId: userId)
                return row.toFriend(
                    currentUserId: userId,
                    profile: profilesByUserId[friendUserId]
                )
            }
            
        } catch {
            self.error = error
        }
    }
    
    func addFriend(userId: UUID) async throws {
        let currentUserId = try supabase.requireUserId()
        
        try await supabase.client
            .from("friends")
            .insert([
                "user_id": currentUserId.uuidString,
                "friend_user_id": userId.uuidString,
                "status": "pending"
            ])
            .execute()
    }
    
    func acceptFriendRequest(_ friendId: UUID) async throws {
        try await supabase.client
            .from("friends")
            .update(["status": "accepted"])
            .eq("id", value: friendId.uuidString)
            .execute()
        
        await fetchFriends()
    }
    
    func removeFriend(_ friendId: UUID) async throws {
        try await supabase.client
            .from("friends")
            .delete()
            .eq("id", value: friendId.uuidString)
            .execute()

        friends.removeAll { $0.id == friendId }
    }

    /// Send a friend request by username
    func sendFriendRequestByUsername(_ username: String) async throws {
        let normalizedUsername = username.trimmingCharacters(in: .whitespaces).lowercased()

        guard !normalizedUsername.isEmpty else {
            throw SocialError.invalidUsername
        }

        // Look up the user through the narrow definer RPC. Direct user_stats
        // reads are scoped to self + confirmed connections (social privacy
        // migration), so exact-match username search goes through this instead.
        let response: [FriendLookupRow] = try await supabase.client
            .rpc("find_user_by_username", params: ["p_username": normalizedUsername])
            .execute()
            .value

        guard let foundUser = response.first else {
            throw SocialError.userNotFound
        }

        // Check if already friends or pending
        let currentUserId = try supabase.requireUserId()

        if foundUser.userId == currentUserId {
            throw SocialError.cannotAddSelf
        }

        // Check existing friendship
        let existingFriends: [FriendRow] = try await supabase.client
            .from("friends")
            .select()
            .or("and(user_id.eq.\(currentUserId.uuidString),friend_user_id.eq.\(foundUser.userId.uuidString)),and(user_id.eq.\(foundUser.userId.uuidString),friend_user_id.eq.\(currentUserId.uuidString))")
            .execute()
            .value

        if !existingFriends.isEmpty {
            throw SocialError.alreadyFriends
        }

        // Send the friend request
        try await addFriend(userId: foundUser.userId)
    }

    /// Fetch and cache the current user's username
    func fetchCurrentUsername() async {
        guard supabase.isAuthenticated else { return }

        do {
            let userId = try supabase.requireUserId()
            let response: [FriendLookupRow] = try await supabase.client
                .from("user_stats")
                .select("user_id, username")
                .eq("user_id", value: userId.uuidString)
                .limit(1)
                .execute()
                .value

            currentUsername = response.first?.username
        } catch {
            currentUsername = nil
        }
    }
}

// MARK: - Database Row Types

private struct FriendRow: Codable {
    let id: UUID
    let userId: UUID
    let friendUserId: UUID
    let status: String
    let createdAt: Date
    let friend: FriendInfo?
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case friendUserId = "friend_user_id"
        case status
        case createdAt = "created_at"
        case friend
    }
    
    func otherUserId(currentUserId: UUID) -> UUID {
        friendUserId == currentUserId ? userId : friendUserId
    }

    func toFriend(currentUserId: UUID, profile: SocialProfileRow?) -> FocusFriend {
        let displayUserId = otherUserId(currentUserId: currentUserId)

        return FocusFriend(
            id: id,
            userId: displayUserId,
            username: profile?.username ?? "Unknown",
            avatarURL: profile?.avatarUrl,
            currentStreak: profile?.currentStreak ?? 0,
            status: FocusFriend.FriendStatus(rawValue: status) ?? .pending,
            addedAt: createdAt
        )
    }
}

private struct FriendInfo: Codable {
    let username: String?
    let avatarUrl: String?
    let currentStreak: Int
    
    enum CodingKeys: String, CodingKey {
        case username
        case avatarUrl = "avatar_url"
        case currentStreak = "current_streak"
    }
}

private struct SocialProfileRow: Codable {
    let userId: UUID
    let username: String?
    let avatarUrl: String?
    let currentStreak: Int

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case username
        case avatarUrl = "avatar_url"
        case currentStreak = "current_streak"
    }
}

// MARK: - Friend Lookup

private struct FriendLookupRow: Codable {
    let userId: UUID
    let username: String?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case username
    }
}

// MARK: - Errors

enum SocialError: LocalizedError {
    case notAuthenticated
    case invalidUsername
    case userNotFound
    case cannotAddSelf
    case alreadyFriends

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Please sign in to use social features."
        case .invalidUsername:
            return "Please enter a valid username."
        case .userNotFound:
            return "No user found with that username."
        case .cannotAddSelf:
            return "You can't add yourself as a friend."
        case .alreadyFriends:
            return "You're already friends or have a pending request."
        }
    }
}
