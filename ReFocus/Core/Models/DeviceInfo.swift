import Foundation

#if os(iOS)
import UIKit
#endif

#if os(macOS)
import IOKit
import AppKit
#endif

/// Represents the current device for multi-device tracking
struct DeviceInfo: Codable, Sendable, Identifiable {
    let rowId: UUID?
    let deviceId: String
    var userId: UUID
    let deviceName: String
    let platform: Platform
    let osVersion: String?
    var lastSeenAt: Date
    let websitePolicyDomainCount: Int?
    let websitePolicyFingerprint: String?
    let websitePolicyUpdatedAt: Date?
    let createdAt: Date?

    var id: String { deviceId }

    var hasWebsitePolicySnapshot: Bool {
        websitePolicyDomainCount != nil &&
            websitePolicyFingerprint != nil &&
            websitePolicyUpdatedAt != nil
    }

    enum Platform: String, Codable, Sendable {
        case ios
        case macos
    }

    enum CodingKeys: String, CodingKey {
        case rowId = "id"
        case deviceId = "device_id"
        case userId = "user_id"
        case deviceName = "device_name"
        case platform
        case osVersion = "os_version"
        case lastSeenAt = "last_seen_at"
        case websitePolicyDomainCount = "website_policy_domain_count"
        case websitePolicyFingerprint = "website_policy_fingerprint"
        case websitePolicyUpdatedAt = "website_policy_updated_at"
        case createdAt = "created_at"
    }

    init(
        rowId: UUID? = nil,
        deviceId: String,
        userId: UUID,
        deviceName: String,
        platform: Platform,
        osVersion: String? = nil,
        lastSeenAt: Date = Date(),
        websitePolicyDomainCount: Int? = nil,
        websitePolicyFingerprint: String? = nil,
        websitePolicyUpdatedAt: Date? = nil,
        createdAt: Date? = nil
    ) {
        self.rowId = rowId
        self.deviceId = deviceId
        self.userId = userId
        self.deviceName = deviceName
        self.platform = platform
        self.osVersion = osVersion
        self.lastSeenAt = lastSeenAt
        self.websitePolicyDomainCount = websitePolicyDomainCount
        self.websitePolicyFingerprint = websitePolicyFingerprint
        self.websitePolicyUpdatedAt = websitePolicyUpdatedAt
        self.createdAt = createdAt
    }

    /// Creates a DeviceInfo for the current device
    @MainActor
    static func current(userId: UUID, websiteDomains: Set<String>? = nil) -> DeviceInfo {
        let policySnapshot = websiteDomains.map { WebsitePolicySnapshot(domains: $0) }
        return DeviceInfo(
            deviceId: currentDeviceId,
            userId: userId,
            deviceName: currentDeviceName,
            platform: currentPlatform,
            osVersion: currentOSVersion,
            lastSeenAt: Date(),
            websitePolicyDomainCount: policySnapshot?.domainCount,
            websitePolicyFingerprint: policySnapshot?.fingerprint,
            websitePolicyUpdatedAt: policySnapshot?.updatedAt
        )
    }

    /// Unique identifier for this device
    static var currentDeviceId: String {
        #if os(iOS)
        return stableFallbackDeviceId(prefix: "ios")
        #elseif os(macOS)
        return macHardwareUUID ?? stableFallbackDeviceId(prefix: "mac")
        #else
        return stableFallbackDeviceId(prefix: "unknown")
        #endif
    }

    /// Stable UUID used by revisioned shared-record mutations.
    ///
    /// The device registry identifier predates the convergence protocol and
    /// can contain a platform prefix, while the database mutation columns are
    /// intentionally typed UUID. Keep a separate durable UUID instead of
    /// weakening the server schema to arbitrary client strings.
    static var currentSyncDeviceUUID: UUID {
        let key = "refocus.sharedSync.deviceUUID"

        if let stored = UserDefaults.standard.string(forKey: key),
           let uuid = UUID(uuidString: stored) {
            return uuid
        }

        let uuid = UUID()
        UserDefaults.standard.set(uuid.uuidString, forKey: key)
        return uuid
    }

    /// Human-readable device name
    @MainActor
    static var currentDeviceName: String {
        #if os(iOS)
        return UIDevice.current.name
        #elseif os(macOS)
        return Host.current().localizedName ?? "Mac"
        #else
        return "Unknown Device"
        #endif
    }

    /// Current platform
    static var currentPlatform: Platform {
        #if os(iOS)
        return .ios
        #elseif os(macOS)
        return .macos
        #else
        return .ios
        #endif
    }

    /// Current OS version for device registry display.
    static var currentOSVersion: String {
        #if os(iOS)
        return processOSVersion
        #elseif os(macOS)
        return processOSVersion
        #else
        return "Unknown"
        #endif
    }

    private static var processOSVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    private static func stableFallbackDeviceId(prefix: String) -> String {
        let key = "refocus.deviceRegistry.fallbackDeviceId.\(prefix)"

        if let existingId = UserDefaults.standard.string(forKey: key) {
            return existingId
        }

        let newId = "unknown-\(prefix)-\(UUID().uuidString)"
        UserDefaults.standard.set(newId, forKey: key)
        return newId
    }

    #if os(macOS)
    /// Gets the hardware UUID on macOS
    private static var macHardwareUUID: String? {
        let platformExpertDevice = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("IOPlatformExpertDevice")
        )

        guard platformExpertDevice != 0 else { return nil }
        defer { IOObjectRelease(platformExpertDevice) }

        guard let uuidProperty = IORegistryEntryCreateCFProperty(
            platformExpertDevice,
            kIOPlatformUUIDKey as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? String else {
            return nil
        }

        return uuidProperty
    }
    #endif
}
