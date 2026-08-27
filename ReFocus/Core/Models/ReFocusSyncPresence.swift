import SwiftUI

/// Quiet sync language: magic when healthy, clear when something needs a hand.
enum ReFocusSyncPresence: Equatable {
    case magic([String])
    case saving([String])
    case needsPlan
    case needsSignIn
    case needsAttention(String)
    case localOnly

    var isQuiet: Bool {
        switch self {
        case .magic(_), .localOnly, .saving(_):
            return true
        case .needsPlan, .needsSignIn, .needsAttention:
            return false
        }
    }

    /// Healthy enough that Focus chrome can collapse to a checkmark (or hide).
    var isMagic: Bool {
        if case .magic(_) = self { return true }
        return false
    }

    var title: String {
        switch self {
        case .magic(let domains):
            // Healthy dual-device: quiet identity, not a status parade.
            return BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac · iPhone",
                domains: domains
            )
        case .saving(_):
            return "Saving…"
        case .needsPlan:
            return "See plan for iPhone"
        case .needsSignIn:
            return "Sign in once"
        case .needsAttention(let message):
            return message
        case .localOnly:
            return "This Mac"
        }
    }

    var symbolName: String {
        switch self {
        case .magic(_):
            return "checkmark.circle.fill"
        case .saving(_):
            return "arrow.triangle.2.circlepath"
        case .needsPlan:
            return "sparkles"
        case .needsSignIn:
            return "person.crop.circle"
        case .needsAttention:
            return "exclamationmark.circle"
        case .localOnly:
            return "desktopcomputer"
        }
    }

    var tint: Color {
        switch self {
        case .magic(_), .localOnly, .saving(_):
            return DesignSystem.Colors.textTertiary
        case .needsPlan:
            return DesignSystem.Colors.brand
        case .needsSignIn, .needsAttention:
            return DesignSystem.Colors.caution
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .magic(let domains):
            return BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites ready on Mac and iPhone",
                domains: domains
            )
        case .saving(let domains):
            return BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saving to Mac and iPhone",
                domains: domains
            )
        case .needsPlan:
            return "See plan for saved sites on iPhone"
        case .needsSignIn:
            return "Sign in once for Mac and iPhone"
        case .needsAttention(let message):
            return message
        case .localOnly:
            return "Saved on this device"
        }
    }

    static func current(
        isPremium: Bool,
        isAuthenticated: Bool,
        syncStatus: SyncCoordinator.SyncStatus,
        hasWebsiteSyncFailure: Bool,
        hasPendingWebsiteSync: Bool,
        hasRecentPolicyMatch: Bool,
        hasRecentlySeenOtherDevice: Bool,
        hasSavedSites: Bool,
        hasRecentPolicyMismatch: Bool = false,
        domains: [String] = []
    ) -> ReFocusSyncPresence {
        // Free stays quiet on one device; only hint at the plan once sites exist.
        if !isPremium {
            return hasSavedSites ? .needsPlan : .localOnly
        }
        if !isAuthenticated {
            return .needsSignIn
        }
        if hasWebsiteSyncFailure || syncStatus == .error {
            return .needsAttention("Retry sync")
        }
        if hasPendingWebsiteSync || syncStatus == .connecting {
            return .saving(domains)
        }

        // Explicit mismatch is the only "check the other device" case.
        // Unknown / not-yet-matched snapshots stay quiet so healthy sync isn't loud.
        if hasSavedSites && hasRecentPolicyMismatch {
            return .needsAttention("Check iPhone")
        }
        if hasSavedSites && hasRecentPolicyMatch {
            return .magic(domains)
        }
        if syncStatus == .synced && (hasRecentlySeenOtherDevice || hasSavedSites) {
            return .magic(domains)
        }
        if syncStatus == .synced {
            return .localOnly
        }
        return .localOnly
    }
}
