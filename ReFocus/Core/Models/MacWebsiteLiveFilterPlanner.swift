import Foundation

/// Mac live contexts can stage hosts without the system filter ever being accepted.
/// Timer start already awaits `enableFilterAndWait`. A live schedule, regret
/// window, partner lock, family lock, or Focus Filter that needs sites must do
/// the same — writing App Group hosts is not enforcement.
public enum MacWebsiteLiveFilterPlanner {
    /// The system filter must be enabled before a live context may claim a drop.
    public static func mustEnableSystemFilter(
        compiledHosts: Set<String>,
        shouldBlock: Bool
    ) -> Bool {
        shouldBlock && !compiledHosts.isEmpty
    }

    /// Do not prompt the OS when this build cannot own a Network Filter.
    public static func mayAttemptEnable(
        hasRequiredEntitlements: Bool,
        needsSignedBuild: Bool
    ) -> Bool {
        hasRequiredEntitlements && !needsSignedBuild
    }

    /// Filter-off is retryable after an enable attempt. Missing entitlements are not.
    public static func shouldAttemptEnableBeforeRefusal(
        refusalIsFilterOff: Bool
    ) -> Bool {
        refusalIsFilterOff
    }

    /// A live session receipt refresh already enables. A live schedule that
    /// newly has compiled hosts must not only restage App Group domains.
    public static func hostChangeMustEnableSystemFilter(
        compiledHosts: Set<String>,
        shouldBlock: Bool,
        sessionReceiptWillEnable: Bool
    ) -> Bool {
        !sessionReceiptWillEnable
            && mustEnableSystemFilter(
                compiledHosts: compiledHosts,
                shouldBlock: shouldBlock
            )
    }
}
