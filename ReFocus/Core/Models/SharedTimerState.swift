import Foundation

/// Represents the shared timer state synced across all devices via Supabase
/// This is the single source of truth for whether a focus session is active
struct SharedTimerState: Codable, Equatable, Sendable {
    let id: UUID
    let userId: UUID
    var isActive: Bool
    var startTime: Date?
    var endTime: Date?
    var plannedDurationSeconds: Int?
    var activeSessionId: UUID?
    var modeId: UUID?
    var modeName: String?
    var modeIcon: String?
    var activeWebsiteDomains: [String]
    var lastModifiedBy: String
    var lastModifiedAt: Date
    var stateVersion: Int64
    var protectionLevel: FocusProtectionLevel
    var minimumExitAt: Date?
    var lastCommandId: UUID?
    var originDeviceId: String

    // MARK: - Computed Properties

    var sessionId: UUID {
        activeSessionId ?? id
    }

    var remainingTime: TimeInterval? {
        guard isActive, let endTime = endTime else { return nil }
        return max(0, endTime.timeIntervalSinceNow)
    }

    var hasExpired: Bool {
        guard isActive, let endTime = endTime else { return false }
        return Date() >= endTime
    }

    var totalDuration: TimeInterval? {
        guard let seconds = plannedDurationSeconds else { return nil }
        return TimeInterval(seconds)
    }

    var progress: Double {
        guard let total = totalDuration, total > 0, let remaining = remainingTime else { return 0 }
        return 1.0 - (remaining / total)
    }

    var formattedRemainingTime: String {
        guard let remaining = remainingTime else { return "00:00" }
        let minutes = Int(remaining) / 60
        let seconds = Int(remaining) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Supabase Coding Keys

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case isActive = "is_active"
        case startTime = "start_time"
        case endTime = "end_time"
        case plannedDurationSeconds = "planned_duration_seconds"
        case activeSessionId = "active_session_id"
        case modeId = "mode_id"
        case modeName = "mode_name"
        case modeIcon = "mode_icon"
        case activeWebsiteDomains = "active_website_domains"
        case lastModifiedBy = "last_modified_by"
        case lastModifiedAt = "last_modified_at"
        case stateVersion = "state_version"
        case protectionLevel = "protection_level"
        case minimumExitAt = "minimum_exit_at"
        case lastCommandId = "last_command_id"
        case originDeviceId = "origin_device_id"
    }

    init(
        id: UUID,
        userId: UUID,
        isActive: Bool,
        startTime: Date?,
        endTime: Date?,
        plannedDurationSeconds: Int?,
        activeSessionId: UUID? = nil,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = [],
        lastModifiedBy: String,
        lastModifiedAt: Date,
        stateVersion: Int64 = 0,
        protectionLevel: FocusProtectionLevel = .soft,
        minimumExitAt: Date? = nil,
        lastCommandId: UUID? = nil,
        originDeviceId: String? = nil
    ) {
        self.id = id
        self.userId = userId
        self.isActive = isActive
        self.startTime = startTime
        self.endTime = endTime
        self.plannedDurationSeconds = plannedDurationSeconds
        self.activeSessionId = activeSessionId
        self.modeId = modeId
        self.modeName = modeName
        self.modeIcon = modeIcon
        self.activeWebsiteDomains = activeWebsiteDomains
        self.lastModifiedBy = lastModifiedBy
        self.lastModifiedAt = lastModifiedAt
        self.stateVersion = stateVersion
        self.protectionLevel = protectionLevel
        self.minimumExitAt = minimumExitAt
        self.lastCommandId = lastCommandId
        self.originDeviceId = originDeviceId ?? lastModifiedBy
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        userId = try container.decode(UUID.self, forKey: .userId)
        isActive = try container.decode(Bool.self, forKey: .isActive)
        startTime = try container.decodeIfPresent(Date.self, forKey: .startTime)
        endTime = try container.decodeIfPresent(Date.self, forKey: .endTime)
        plannedDurationSeconds = try container.decodeIfPresent(Int.self, forKey: .plannedDurationSeconds)
        activeSessionId = try container.decodeIfPresent(UUID.self, forKey: .activeSessionId)
        modeId = try container.decodeIfPresent(UUID.self, forKey: .modeId)
        modeName = try container.decodeIfPresent(String.self, forKey: .modeName)
        modeIcon = try container.decodeIfPresent(String.self, forKey: .modeIcon)
        activeWebsiteDomains = try container.decodeIfPresent([String].self, forKey: .activeWebsiteDomains) ?? []
        lastModifiedBy = try container.decode(String.self, forKey: .lastModifiedBy)
        lastModifiedAt = try container.decode(Date.self, forKey: .lastModifiedAt)
        stateVersion = try container.decodeIfPresent(Int64.self, forKey: .stateVersion) ?? 0
        protectionLevel = try container.decodeIfPresent(FocusProtectionLevel.self, forKey: .protectionLevel) ?? .soft
        minimumExitAt = try container.decodeIfPresent(Date.self, forKey: .minimumExitAt)
        lastCommandId = try container.decodeIfPresent(UUID.self, forKey: .lastCommandId)
        originDeviceId = try container.decodeIfPresent(String.self, forKey: .originDeviceId) ?? lastModifiedBy
    }

    // MARK: - Factory Methods

    static func inactive(userId: UUID, deviceId: String) -> SharedTimerState {
        SharedTimerState(
            id: UUID(),
            userId: userId,
            isActive: false,
            startTime: nil,
            endTime: nil,
            plannedDurationSeconds: nil,
            activeSessionId: nil,
            modeId: nil,
            modeName: nil,
            modeIcon: nil,
            activeWebsiteDomains: [],
            lastModifiedBy: deviceId,
            lastModifiedAt: Date()
        )
    }

    // MARK: - Mutations

    mutating func activate(
        duration: TimeInterval,
        deviceId: String,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = [],
        protectionLevel: FocusProtectionLevel = .soft,
        minimumExitAt: Date? = nil,
        commandId: UUID? = nil
    ) {
        let now = Date()
        isActive = true
        startTime = now
        endTime = now.addingTimeInterval(duration)
        plannedDurationSeconds = Int(duration)
        activeSessionId = UUID()
        self.modeId = modeId
        self.modeName = modeName
        self.modeIcon = modeIcon
        self.activeWebsiteDomains = activeWebsiteDomains
        self.protectionLevel = protectionLevel
        self.minimumExitAt = minimumExitAt
        lastCommandId = commandId
        originDeviceId = deviceId
        stateVersion += 1
        lastModifiedBy = deviceId
        lastModifiedAt = Date()
    }

    mutating func deactivate(deviceId: String, commandId: UUID? = nil) {
        isActive = false
        activeSessionId = nil
        modeId = nil
        modeName = nil
        modeIcon = nil
        activeWebsiteDomains = []
        protectionLevel = .soft
        minimumExitAt = nil
        lastCommandId = commandId
        stateVersion += 1
        lastModifiedBy = deviceId
        lastModifiedAt = Date()
    }

    mutating func extend(by seconds: TimeInterval, deviceId: String, commandId: UUID? = nil) {
        guard isActive, let currentEnd = endTime else { return }
        endTime = currentEnd.addingTimeInterval(seconds)
        if let current = plannedDurationSeconds {
            plannedDurationSeconds = current + Int(seconds)
        }
        lastCommandId = commandId
        stateVersion += 1
        lastModifiedBy = deviceId
        lastModifiedAt = Date()
    }
}
