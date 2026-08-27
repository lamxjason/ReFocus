import Foundation

/// When Accessibility trust must be re-read so a stale grant/revoke
/// cannot be reported as current blocking.
enum MacAccessibilityTrustPlanner {
    static let waitingPollNanoseconds: UInt64 = 1_000_000_000

    static func shouldKeepPolling(isRequestingGrant: Bool, isEnforcing: Bool) -> Bool {
        isRequestingGrant || isEnforcing
    }

    static func shouldRecheckOnActivation() -> Bool {
        true
    }

    static func shouldRefreshReceiptAfterTrustChange(
        wasTrusted: Bool,
        isTrusted: Bool,
        isEnforcing: Bool
    ) -> Bool {
        isEnforcing && wasTrusted != isTrusted
    }
}
