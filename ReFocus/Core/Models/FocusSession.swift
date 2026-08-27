import Foundation

enum FocusSessionEndReason: String, Codable, Sendable {
    case expired = "natural_expiry"
    case userEnded = "user_ended"
    case shortcut
    case controlCenter = "control_center"
    case liveActivity = "live_activity"
    case deepLink = "deep_link"
    case watch
    case emergencyExit = "emergency_exit"
    case signedOut = "signed_out"
    case subscriptionChanged = "subscription_changed"
    case enforcementRecovery = "enforcement_recovery"

    var recordsCompletedFocus: Bool {
        self == .expired
    }
}

/// Represents a completed or in-progress focus session
struct FocusSession: Codable, Identifiable, Sendable {
    let id: UUID
    let userId: UUID
    let deviceId: String
    let startTime: Date
    var endTime: Date?
    let plannedDurationSeconds: Int
    var actualDurationSeconds: Int?
    var wasCompleted: Bool
    let blockedWebsiteCount: Int
    let blockedAppCount: Int
    let blockedWebsites: [String]  // Actual domains that were blocked
    let modeName: String?          // Focus mode used for this session
    let isHardMode: Bool           // Whether strict/hard mode was active
    var completionReason: FocusSessionEndReason?
    var finalizedAt: Date?
    /// `.active` only when a platform receipt confirmed enforcement for this session.
    /// Missing (legacy / server rows) is treated as unproven — focused, not protected.
    var enforcementOverallState: EnforcementState?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case deviceId = "device_id"
        case startTime = "start_time"
        case endTime = "end_time"
        case plannedDurationSeconds = "planned_duration_seconds"
        case actualDurationSeconds = "actual_duration_seconds"
        case wasCompleted = "was_completed"
        case blockedWebsiteCount = "blocked_website_count"
        case blockedAppCount = "blocked_app_count"
        case blockedWebsites = "blocked_websites"
        case modeName = "mode_name"
        case isHardMode = "is_hard_mode"
        case completionReason = "completion_reason"
        case finalizedAt = "finalized_at"
        case enforcementOverallState = "enforcement_overall_state"
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        userId: UUID,
        deviceId: String,
        startTime: Date = Date(),
        endTime: Date? = nil,
        plannedDurationSeconds: Int,
        actualDurationSeconds: Int? = nil,
        wasCompleted: Bool = false,
        blockedWebsiteCount: Int = 0,
        blockedAppCount: Int = 0,
        blockedWebsites: [String] = [],
        modeName: String? = nil,
        isHardMode: Bool = false,
        completionReason: FocusSessionEndReason? = nil,
        finalizedAt: Date? = nil,
        enforcementOverallState: EnforcementState? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.deviceId = deviceId
        self.startTime = startTime
        self.endTime = endTime
        self.plannedDurationSeconds = plannedDurationSeconds
        self.actualDurationSeconds = actualDurationSeconds
        self.wasCompleted = completionReason?.recordsCompletedFocus ?? wasCompleted
        self.blockedWebsiteCount = blockedWebsiteCount
        self.blockedAppCount = blockedAppCount
        self.blockedWebsites = blockedWebsites
        self.modeName = modeName
        self.isHardMode = isHardMode
        self.completionReason = completionReason
        self.finalizedAt = finalizedAt
        self.enforcementOverallState = enforcementOverallState
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        userId = try container.decode(UUID.self, forKey: .userId)
        deviceId = try container.decodeIfPresent(String.self, forKey: .deviceId) ?? "unknown-device"
        startTime = try container.decode(Date.self, forKey: .startTime)
        endTime = try container.decodeIfPresent(Date.self, forKey: .endTime)
        plannedDurationSeconds = try container.decode(Int.self, forKey: .plannedDurationSeconds)
        actualDurationSeconds = try container.decodeIfPresent(Int.self, forKey: .actualDurationSeconds)
        let encodedCompletion = try container.decodeIfPresent(Bool.self, forKey: .wasCompleted) ?? false
        blockedWebsiteCount = try container.decodeIfPresent(Int.self, forKey: .blockedWebsiteCount) ?? 0
        blockedAppCount = try container.decodeIfPresent(Int.self, forKey: .blockedAppCount) ?? 0
        blockedWebsites = try container.decodeIfPresent([String].self, forKey: .blockedWebsites) ?? []
        modeName = try container.decodeIfPresent(String.self, forKey: .modeName)
        isHardMode = try container.decodeIfPresent(Bool.self, forKey: .isHardMode) ?? false
        completionReason = try container.decodeIfPresent(
            FocusSessionEndReason.self,
            forKey: .completionReason
        )
        finalizedAt = try container.decodeIfPresent(Date.self, forKey: .finalizedAt)
        enforcementOverallState = try container.decodeIfPresent(
            EnforcementState.self,
            forKey: .enforcementOverallState
        )
        wasCompleted = completionReason?.recordsCompletedFocus ?? encodedCompletion
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? startTime
    }

    // MARK: - Computed Properties

    var duration: TimeInterval {
        if let actual = actualDurationSeconds {
            return TimeInterval(actual)
        }
        return TimeInterval(plannedDurationSeconds)
    }

    var formattedDuration: String {
        let minutes = Int(duration) / 60
        if minutes >= 60 {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60
            return "\(hours)h \(remainingMinutes)m"
        }
        return "\(minutes) min"
    }

    // MARK: - Mutations

    mutating func complete() {
        let now = Date()
        endTime = now
        actualDurationSeconds = Int(now.timeIntervalSince(startTime))
        completionReason = .expired
        finalizedAt = now
        wasCompleted = true
    }

    mutating func cancel() {
        let now = Date()
        endTime = now
        actualDurationSeconds = Int(now.timeIntervalSince(startTime))
        completionReason = .userEnded
        finalizedAt = now
        wasCompleted = false
    }

    func withEnforcementOverallState(_ state: EnforcementState?) -> FocusSession {
        var copy = self
        copy.enforcementOverallState = state
        return copy
    }
}
