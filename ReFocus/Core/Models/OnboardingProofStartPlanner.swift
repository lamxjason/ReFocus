import Foundation

/// Live first-run is blockers, then permission only when a chosen pipe
/// is still off. Leftover promise, proof, result, Premium, and leftover
/// ready extra steps stay deleted. No tour. No account.
enum OnboardingProofStartPlanner {
    /// Lands on Focus. Not a receipt. Start is the repair verb.
    static let permissionContinueTitle = "Continue to Focus"

    static func canContinueFromBlockers(hasAppTargets: Bool, hasWebsiteTargets: Bool) -> Bool {
        hasAppTargets || hasWebsiteTargets
    }

    /// Permission is only for chosen blockers whose pipe is still off.
    /// A ready pipe does not skip a pipe that is still off.
    static func needsPermissionStep(
        hasAppTargets: Bool,
        appsAuthorized: Bool,
        hasWebsiteTargets: Bool,
        websitesEnabled: Bool
    ) -> Bool {
        (hasAppTargets && !appsAuthorized) || (hasWebsiteTargets && !websitesEnabled)
    }

    /// Leftover ready extra step stays deleted. When the chosen pipe
    /// comes on, first-run finishes. That is not a receipt.
    static func shouldFinishPermission(
        hasAppTargets: Bool,
        appsAuthorized: Bool,
        hasWebsiteTargets: Bool,
        websitesEnabled: Bool
    ) -> Bool {
        !needsPermissionStep(
            hasAppTargets: hasAppTargets,
            appsAuthorized: appsAuthorized,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: websitesEnabled
        )
    }

    /// Whose leftover: "must enable the pipe before leaving first-run."
    /// That traps people. Focus Start already repairs the pipe.
    static func showsPermissionContinueToFocus(
        hasAppTargets: Bool,
        appsAuthorized: Bool,
        hasWebsiteTargets: Bool,
        websitesEnabled: Bool
    ) -> Bool {
        needsPermissionStep(
            hasAppTargets: hasAppTargets,
            appsAuthorized: appsAuthorized,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: websitesEnabled
        )
    }

    static func shouldFinalizeFailedCheck(reasonRaw: String) -> Bool {
        reasonRaw != "enforcement_recovery"
    }
}
