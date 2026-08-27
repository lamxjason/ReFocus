import XCTest
@testable import ReFocus

final class MacAccessibilityTrustPlannerTests: XCTestCase {
    func testPollsWhileRequestingGrantOrEnforcing() {
        XCTAssertTrue(
            MacAccessibilityTrustPlanner.shouldKeepPolling(isRequestingGrant: true, isEnforcing: false)
        )
        XCTAssertTrue(
            MacAccessibilityTrustPlanner.shouldKeepPolling(isRequestingGrant: false, isEnforcing: true)
        )
        XCTAssertFalse(
            MacAccessibilityTrustPlanner.shouldKeepPolling(isRequestingGrant: false, isEnforcing: false)
        )
    }

    func testForegroundAlwaysRechecks() {
        XCTAssertTrue(MacAccessibilityTrustPlanner.shouldRecheckOnActivation())
    }

    func testReceiptRefreshOnlyWhenEnforcingTrustChanges() {
        XCTAssertTrue(
            MacAccessibilityTrustPlanner.shouldRefreshReceiptAfterTrustChange(
                wasTrusted: true,
                isTrusted: false,
                isEnforcing: true
            )
        )
        XCTAssertFalse(
            MacAccessibilityTrustPlanner.shouldRefreshReceiptAfterTrustChange(
                wasTrusted: true,
                isTrusted: false,
                isEnforcing: false
            )
        )
        XCTAssertFalse(
            MacAccessibilityTrustPlanner.shouldRefreshReceiptAfterTrustChange(
                wasTrusted: true,
                isTrusted: true,
                isEnforcing: true
            )
        )
    }
}
