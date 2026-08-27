import Foundation

/// A context may say Active / publish its name only after every pipe it owns applied.
public enum ContextApplyHonestyPlanner {
    public static let refusedCopy = "This schedule is not active. Blocking did not apply."
    public static let refusedGuardCopy = "Not on now. Blocking did not apply."
    public static let familyLockOnDeviceTitle = "Active lock"
    public static let familyLockApprovedTitle = "Approved lock"
    public static let familyLockLockedBadge = "Locked"
    public static let familyLockNotOnDeviceBadge = "Not on this device"

    public static func needsNamedStore(
        applicationCount: Int,
        categoryCount: Int,
        webDomainCount: Int
    ) -> Bool {
        applicationCount > 0 || categoryCount > 0 || webDomainCount > 0
    }

    public static func namedStoreApplySucceeded(
        applyDidNotThrow: Bool,
        storeIsActive: Bool
    ) -> Bool {
        applyDidNotThrow && storeIsActive
    }

    public static func mayClaimActive(
        storeApplySucceeded: Bool,
        websiteWriteSucceeded: Bool,
        needsStore: Bool,
        needsWebsite: Bool
    ) -> Bool {
        guard needsStore || needsWebsite else { return false }
        if needsStore && !storeApplySucceeded {
            return false
        }
        if needsWebsite && !websiteWriteSucceeded {
            return false
        }
        return true
    }

    public static func familyLockSectionTitle(deviceApplied: Bool) -> String {
        deviceApplied ? familyLockOnDeviceTitle : familyLockApprovedTitle
    }

    public static func familyLockBadge(deviceApplied: Bool) -> String {
        deviceApplied ? familyLockLockedBadge : familyLockNotOnDeviceBadge
    }

    public static func familyLockMetricLabel(deviceApplied: Bool) -> String {
        deviceApplied ? "on device" : "approved"
    }

    public static func familyLockRequesterLine(name: String, deviceApplied: Bool) -> String {
        deviceApplied ? "Locked by \(name)" : "Approved by \(name)"
    }

    public static func guardSurfaceMayShowActive(
        protectionRecorded: Bool,
        storeOwnsApps: Bool
    ) -> Bool {
        protectionRecorded && storeOwnsApps
    }

    public static func guardRowMayShowOnNow(
        applySucceeded: Bool,
        isThisWindow: Bool,
        storeOwnsApps: Bool
    ) -> Bool {
        guardSurfaceMayShowActive(
            protectionRecorded: applySucceeded,
            storeOwnsApps: storeOwnsApps
        ) && isThisWindow
    }

    public static func scheduleMayShowActiveNow(applySucceeded: Bool) -> Bool {
        applySucceeded
    }

    public static func scheduleRowMayShowActive(
        applySucceeded: Bool,
        isThisSchedule: Bool
    ) -> Bool {
        applySucceeded && isThisSchedule
    }

    public static func shouldPublishName(mayClaimActive: Bool) -> Bool {
        mayClaimActive
    }

    public static func macNonTimerStoreSucceeded(
        hadApps: Bool,
        terminatorEnabled: Bool,
        savedApps: Set<String>,
        enforcingApps: Set<String>
    ) -> Bool {
        guard hadApps, !savedApps.isEmpty else { return false }
        return terminatorEnabled && MacAppEnforcementUnionPlanner.savedAppsAreEnforcing(
            saved: savedApps,
            enforcing: enforcingApps
        )
    }

    /// Guard / Family / Partner names only while the terminator still owns their saved apps.
    public static func macNonTimerMayListReasons(
        contextActive: Bool,
        savedApps: Set<String>,
        terminatorEnabled: Bool,
        enforcingApps: Set<String>
    ) -> Bool {
        guard contextActive else { return false }
        return macNonTimerStoreSucceeded(
            hadApps: !savedApps.isEmpty,
            terminatorEnabled: terminatorEnabled,
            savedApps: savedApps,
            enforcingApps: enforcingApps
        )
    }

    /// Mac partner lock uses the terminator as the store and the filter write as sites.
    public static func macPartnerLockMayClaim(
        hadApps: Bool,
        terminatorEnabled: Bool,
        websiteWriteSucceeded: Bool,
        hasWebsiteTargets: Bool,
        savedApps: Set<String>,
        enforcingApps: Set<String>
    ) -> Bool {
        mayClaimActive(
            storeApplySucceeded: macNonTimerStoreSucceeded(
                hadApps: hadApps,
                terminatorEnabled: terminatorEnabled,
                savedApps: savedApps,
                enforcingApps: enforcingApps
            ),
            websiteWriteSucceeded: websiteWriteSucceeded,
            needsStore: hadApps,
            needsWebsite: hasWebsiteTargets
        )
    }
}
