import Foundation

enum EnforcementPlatform: String, Codable, Sendable {
    case iOS = "ios"
    case iPadOS = "ipados"
    case macOS = "macos"
}

enum EnforcementState: String, Codable, Sendable {
    case preparing
    case active
    case degraded
    case failed
    case inactive
}

enum EnforcementReasonCode: String, Codable, Sendable {
    case none
    case screenTimeDenied = "screen_time_denied"
    case safariExtensionDisabled = "safari_extension_disabled"
    case accessibilityDenied = "accessibility_denied"
    case networkFilterUnavailable = "network_filter_unavailable"
    case policyMismatch = "policy_mismatch"
    case internalError = "internal_error"
}

struct EnforcementReceipt: Codable, Equatable, Sendable {
    let sessionId: UUID
    let deviceId: String
    let platform: EnforcementPlatform
    let websitePolicyFingerprint: String
    let localAppCount: Int
    let websiteCount: Int
    let appEnforcementState: EnforcementState
    let websiteEnforcementState: EnforcementState
    let overallState: EnforcementState
    let reasonCode: EnforcementReasonCode
    let serverFreshnessAt: Date?

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case deviceId = "device_id"
        case platform
        case websitePolicyFingerprint = "website_policy_fingerprint"
        case localAppCount = "local_app_count"
        case websiteCount = "website_count"
        case appEnforcementState = "app_enforcement_state"
        case websiteEnforcementState = "website_enforcement_state"
        case overallState = "overall_state"
        case reasonCode = "reason_code"
        case serverFreshnessAt = "server_freshness_at"
    }

    init(
        sessionId: UUID,
        deviceId: String,
        platform: EnforcementPlatform,
        websitePolicyFingerprint: String,
        localAppCount: Int,
        websiteCount: Int,
        appEnforcementState: EnforcementState,
        websiteEnforcementState: EnforcementState,
        reasonCode: EnforcementReasonCode,
        serverFreshnessAt: Date?
    ) {
        self.sessionId = sessionId
        self.deviceId = deviceId
        self.platform = platform
        self.websitePolicyFingerprint = websitePolicyFingerprint
        self.localAppCount = localAppCount
        self.websiteCount = websiteCount
        self.appEnforcementState = appEnforcementState
        self.websiteEnforcementState = websiteEnforcementState
        self.overallState = Self.resolvedOverallState(
            localAppCount: localAppCount,
            websiteCount: websiteCount,
            app: appEnforcementState,
            website: websiteEnforcementState
        )
        self.reasonCode = reasonCode
        self.serverFreshnessAt = serverFreshnessAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sessionId = try container.decode(UUID.self, forKey: .sessionId)
        deviceId = try container.decode(String.self, forKey: .deviceId)
        platform = try container.decode(EnforcementPlatform.self, forKey: .platform)
        websitePolicyFingerprint = try container.decode(String.self, forKey: .websitePolicyFingerprint)
        localAppCount = try container.decode(Int.self, forKey: .localAppCount)
        websiteCount = try container.decode(Int.self, forKey: .websiteCount)
        appEnforcementState = try container.decode(EnforcementState.self, forKey: .appEnforcementState)
        websiteEnforcementState = try container.decode(EnforcementState.self, forKey: .websiteEnforcementState)
        reasonCode = try container.decode(EnforcementReasonCode.self, forKey: .reasonCode)
        serverFreshnessAt = try container.decodeIfPresent(Date.self, forKey: .serverFreshnessAt)
        overallState = Self.resolvedOverallState(
            localAppCount: localAppCount,
            websiteCount: websiteCount,
            app: appEnforcementState,
            website: websiteEnforcementState
        )
    }

    static func resolvedOverallState(
        localAppCount: Int,
        websiteCount: Int,
        app: EnforcementState,
        website: EnforcementState
    ) -> EnforcementState {
        var states: [EnforcementState] = []
        if localAppCount > 0 {
            states.append(app)
        }
        if websiteCount > 0 {
            states.append(website)
        }

        if states.isEmpty || states.allSatisfy({ $0 == .inactive }) {
            return .inactive
        }
        if states.allSatisfy({ $0 == .failed }) {
            return .failed
        }
        if states.allSatisfy({ $0 == .active }) {
            return .active
        }
        if states.contains(.preparing) {
            return .preparing
        }
        if states.contains(.degraded) || states.contains(.failed) || states.contains(.inactive) {
            return .degraded
        }
        return .active
    }
}
