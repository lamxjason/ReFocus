import Foundation
#if !SWIFT_PACKAGE && os(iOS)
import UIKit
#endif

enum ProtectionRepairAction: Equatable, Sendable {
    case addBlockers
    case enableScreenTime
    case enableSafariExtension
    case grantAccessibility
    case enableNetworkFilter
    case refreshWebsitePolicy
    case retryVerification
}

struct ProtectionDevice: Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let platformName: String
}

struct ProtectionLocalSnapshot: Equatable, Sendable {
    let sessionID: UUID
    let websitePolicyFingerprint: String
    let localAppCount: Int
    let websiteCount: Int
    let appEnforcementState: EnforcementState
    let websiteEnforcementState: EnforcementState
    let reasonCode: EnforcementReasonCode
    let verifiedAt: Date
}

struct ProtectionTruthContext: Equatable, Sendable {
    let sessionID: UUID?
    let sessionIsActive: Bool
    let originDeviceID: String?
    let localDeviceID: String
    let localSnapshot: ProtectionLocalSnapshot?
    let receipts: [EnforcementReceipt]
    let devices: [ProtectionDevice]
    let websitePolicyFingerprint: String
    let hasSavedWebsites: Bool
    let hasSavedTargets: Bool
    let now: Date
    let freshnessInterval: TimeInterval

    init(
        sessionID: UUID?,
        sessionIsActive: Bool,
        originDeviceID: String?,
        localDeviceID: String,
        localSnapshot: ProtectionLocalSnapshot?,
        receipts: [EnforcementReceipt],
        devices: [ProtectionDevice],
        websitePolicyFingerprint: String,
        hasSavedWebsites: Bool,
        hasSavedTargets: Bool? = nil,
        now: Date = Date(),
        freshnessInterval: TimeInterval = 150
    ) {
        self.sessionID = sessionID
        self.sessionIsActive = sessionIsActive
        self.originDeviceID = originDeviceID
        self.localDeviceID = localDeviceID
        self.localSnapshot = localSnapshot
        self.receipts = receipts
        self.devices = devices
        self.websitePolicyFingerprint = websitePolicyFingerprint
        self.hasSavedWebsites = hasSavedWebsites
        self.hasSavedTargets = hasSavedTargets ?? hasSavedWebsites
        self.now = now
        self.freshnessInterval = freshnessInterval
    }
}

struct ProtectionTruth: Equatable, Sendable {
    enum State: Equatable, Sendable {
        case localActive(platformName: String)
        case allActive
        case waiting(deviceName: String)
        case needsSetup(deviceName: String, action: ProtectionRepairAction)
        case degraded(deviceName: String, reason: String)
        case localOnly
    }

    let state: State
    let title: String
    let detail: String?

    static func resolve(_ context: ProtectionTruthContext) -> ProtectionTruth {
        guard context.sessionIsActive, let sessionID = context.sessionID else {
            if context.hasSavedTargets {
                return ProtectionTruth(
                    state: .localOnly,
                    title: "Saved for Focus",
                    detail: context.hasSavedWebsites
                        ? "Websites are not blocked until Focus starts."
                        : "Apps are not blocked until Focus starts."
                )
            }

            return ProtectionTruth(
                state: .localOnly,
                title: "Choose what to block",
                detail: "Add apps or sites for Focus."
            )
        }

        let devices = normalizedDevices(context)
        for device in devices {
            guard let evidence = freshestEvidence(
                for: device,
                sessionID: sessionID,
                context: context
            ) else {
                return waiting(for: device)
            }

            if evidence.websiteCount > 0,
               !context.websitePolicyFingerprint.isEmpty,
               evidence.websitePolicyFingerprint != context.websitePolicyFingerprint {
                return setup(
                    device: device,
                    action: .refreshWebsitePolicy,
                    detail: "Open ReFocus on this device to refresh its website list."
                )
            }

            let overallState = resolveOverallState(
                localAppCount: evidence.localAppCount,
                websiteCount: evidence.websiteCount,
                app: evidence.appEnforcementState,
                website: evidence.websiteEnforcementState
            )

            if evidence.localAppCount == 0, evidence.websiteCount == 0 {
                return setup(
                    device: device,
                    action: .addBlockers,
                    detail: "Choose at least one app or website to protect."
                )
            }

            switch overallState {
            case .active:
                continue
            case .preparing:
                return waiting(for: device)
            case .failed, .degraded, .inactive:
                return repairTruth(
                    for: device,
                    state: overallState,
                    reasonCode: evidence.reasonCode
                )
            }
        }

        if devices.count > 1 {
            return ProtectionTruth(
                state: .allActive,
                title: "Protected on all devices",
                detail: "Each device has confirmed this Focus session."
            )
        }

        let localPlatform = devices.first?.platformName ?? "device"
        return ProtectionTruth(
            state: .localActive(platformName: localPlatform),
            title: "Protected on this \(localPlatform)",
            detail: context.originDeviceID == context.localDeviceID
                ? "This device has confirmed your Focus session."
                : "This device has joined and confirmed the synced session."
        )
    }

    private struct Evidence {
        let websitePolicyFingerprint: String
        let localAppCount: Int
        let websiteCount: Int
        let appEnforcementState: EnforcementState
        let websiteEnforcementState: EnforcementState
        let reasonCode: EnforcementReasonCode
        let verifiedAt: Date
    }

    private static func normalizedDevices(_ context: ProtectionTruthContext) -> [ProtectionDevice] {
        var devices = context.devices
        if !devices.contains(where: { $0.id == context.localDeviceID }) {
            devices.insert(
                ProtectionDevice(
                    id: context.localDeviceID,
                    name: "This device",
                    platformName: "device"
                ),
                at: 0
            )
        }

        return devices.sorted {
            if $0.id == context.localDeviceID { return true }
            if $1.id == context.localDeviceID { return false }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    private static func freshestEvidence(
        for device: ProtectionDevice,
        sessionID: UUID,
        context: ProtectionTruthContext
    ) -> Evidence? {
        var candidates: [Evidence] = []

        if device.id == context.localDeviceID,
           let snapshot = context.localSnapshot,
           snapshot.sessionID == sessionID {
            candidates.append(
                Evidence(
                    websitePolicyFingerprint: snapshot.websitePolicyFingerprint,
                    localAppCount: snapshot.localAppCount,
                    websiteCount: snapshot.websiteCount,
                    appEnforcementState: snapshot.appEnforcementState,
                    websiteEnforcementState: snapshot.websiteEnforcementState,
                    reasonCode: snapshot.reasonCode,
                    verifiedAt: snapshot.verifiedAt
                )
            )
        }

        candidates.append(
            contentsOf: context.receipts
                .filter { $0.sessionId == sessionID && $0.deviceId == device.id }
                .compactMap { receipt in
                    guard let freshness = receipt.serverFreshnessAt else { return nil }
                    return Evidence(
                        websitePolicyFingerprint: receipt.websitePolicyFingerprint,
                        localAppCount: receipt.localAppCount,
                        websiteCount: receipt.websiteCount,
                        appEnforcementState: receipt.appEnforcementState,
                        websiteEnforcementState: receipt.websiteEnforcementState,
                        reasonCode: receipt.reasonCode,
                        verifiedAt: freshness
                    )
                }
        )

        return candidates
            .filter { isFresh($0.verifiedAt, context: context) }
            .max { $0.verifiedAt < $1.verifiedAt }
    }

    private static func isFresh(_ date: Date, context: ProtectionTruthContext) -> Bool {
        date >= context.now.addingTimeInterval(-context.freshnessInterval) &&
            date <= context.now.addingTimeInterval(30)
    }

    private static func resolveOverallState(
        localAppCount: Int,
        websiteCount: Int,
        app: EnforcementState,
        website: EnforcementState
    ) -> EnforcementState {
        var states: [EnforcementState] = []
        if localAppCount > 0 { states.append(app) }
        if websiteCount > 0 { states.append(website) }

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

    private static func waiting(for device: ProtectionDevice) -> ProtectionTruth {
        ProtectionTruth(
            state: .waiting(deviceName: device.name),
            title: "Waiting for \(device.name)",
            detail: "That device has not confirmed protection yet."
        )
    }

    private static func setup(
        device: ProtectionDevice,
        action: ProtectionRepairAction,
        detail: String
    ) -> ProtectionTruth {
        ProtectionTruth(
            state: .needsSetup(deviceName: device.name, action: action),
            title: "\(device.name) needs setup",
            detail: detail
        )
    }

    private static func repairTruth(
        for device: ProtectionDevice,
        state: EnforcementState,
        reasonCode: EnforcementReasonCode
    ) -> ProtectionTruth {
        switch reasonCode {
        case .screenTimeDenied:
            return setup(
                device: device,
                action: .enableScreenTime,
                detail: "Allow Screen Time access so ReFocus can shield selected apps."
            )
        case .safariExtensionDisabled:
            return setup(
                device: device,
                action: .enableSafariExtension,
                detail: "Enable the ReFocus Safari extension to protect saved websites."
            )
        case .accessibilityDenied:
            return setup(
                device: device,
                action: .grantAccessibility,
                detail: "Allow Accessibility access so ReFocus can close selected apps."
            )
        case .networkFilterUnavailable:
            return setup(
                device: device,
                action: .enableNetworkFilter,
                detail: "Enable the ReFocus network filter to protect websites on this Mac."
            )
        case .policyMismatch:
            return setup(
                device: device,
                action: .refreshWebsitePolicy,
                detail: "Open ReFocus on this device to refresh its website list."
            )
        case .internalError:
            return ProtectionTruth(
                state: .degraded(
                    deviceName: device.name,
                    reason: "ReFocus could not verify every protection layer."
                ),
                title: "Protection needs attention on \(device.name)",
                detail: "ReFocus could not verify every protection layer."
            )
        case .none:
            let reason = state == .inactive
                ? "Protection is not active yet."
                : "One or more protection layers could not be confirmed."
            return ProtectionTruth(
                state: .degraded(deviceName: device.name, reason: reason),
                title: "Protection needs attention on \(device.name)",
                detail: reason
            )
        }
    }
}

#if !SWIFT_PACKAGE
@MainActor
extension ProtectionTruth {
    static func current(
        timerState: SharedTimerState?,
        localSnapshot: LocalEnforcementSnapshot?,
        receipts: [EnforcementReceipt],
        devices: [DeviceInfo],
        websiteDomains: Set<String>,
        hasSavedTargets: Bool,
        now: Date = Date()
    ) -> ProtectionTruth {
        let localDeviceID = DeviceInfo.currentDeviceId
        let sessionID = timerState?.isActive == true ? timerState?.sessionId : nil
        var protectionDevices = devices.map { device in
            ProtectionDevice(
                id: device.deviceId,
                name: displayName(for: device, localDeviceID: localDeviceID),
                platformName: platformName(for: device)
            )
        }

        if !protectionDevices.contains(where: { $0.id == localDeviceID }) {
            protectionDevices.append(
                ProtectionDevice(
                    id: localDeviceID,
                    name: "This \(currentPlatformName.lowercased())",
                    platformName: currentPlatformName
                )
            )
        }

        for receipt in receipts where receipt.sessionId == sessionID {
            guard !protectionDevices.contains(where: { $0.id == receipt.deviceId }) else {
                continue
            }
            let platformName = platformName(for: receipt.platform)
            protectionDevices.append(
                ProtectionDevice(
                    id: receipt.deviceId,
                    name: platformName,
                    platformName: platformName
                )
            )
        }

        let localTruthSnapshot = localSnapshot.map {
            ProtectionLocalSnapshot(
                sessionID: $0.sessionId,
                websitePolicyFingerprint: $0.websitePolicyFingerprint,
                localAppCount: $0.localAppCount,
                websiteCount: $0.websiteCount,
                appEnforcementState: $0.appEnforcementState,
                websiteEnforcementState: $0.websiteEnforcementState,
                reasonCode: $0.reasonCode,
                verifiedAt: $0.verifiedAt
            )
        }

        return resolve(
            ProtectionTruthContext(
                sessionID: sessionID,
                sessionIsActive: timerState?.isActive == true,
                originDeviceID: timerState?.originDeviceId,
                localDeviceID: localDeviceID,
                localSnapshot: localTruthSnapshot,
                receipts: receipts,
                devices: protectionDevices,
                websitePolicyFingerprint: WebsitePolicySnapshot(domains: websiteDomains).fingerprint,
                hasSavedWebsites: !websiteDomains.isEmpty,
                hasSavedTargets: hasSavedTargets,
                now: now
            )
        )
    }

    private static var currentPlatformName: String {
        #if os(iOS)
        return UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        #elseif os(macOS)
        return "Mac"
        #else
        return "device"
        #endif
    }

    private static func displayName(for device: DeviceInfo, localDeviceID: String) -> String {
        if device.deviceId == localDeviceID {
            return "This \(platformName(for: device).lowercased())"
        }
        if device.deviceName == "iOS device" || device.deviceName == "Unknown Device" {
            return platformName(for: device)
        }
        return device.deviceName
    }

    private static func platformName(for device: DeviceInfo) -> String {
        switch device.platform {
        case .macos:
            return "Mac"
        case .ios:
            return device.deviceName.localizedCaseInsensitiveContains("ipad") ? "iPad" : "iPhone"
        }
    }

    private static func platformName(for platform: EnforcementPlatform) -> String {
        switch platform {
        case .iOS:
            return "iPhone"
        case .iPadOS:
            return "iPad"
        case .macOS:
            return "Mac"
        }
    }
}
#endif
