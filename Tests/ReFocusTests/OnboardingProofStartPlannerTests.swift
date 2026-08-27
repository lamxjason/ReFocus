import XCTest
@testable import ReFocus

final class OnboardingProofStartPlannerTests: XCTestCase {
    func testEmptyTargetsDoNotContinue() {
        XCTAssertFalse(
            OnboardingProofStartPlanner.canContinueFromBlockers(
                hasAppTargets: false,
                hasWebsiteTargets: false
            )
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.canContinueFromBlockers(
                hasAppTargets: false,
                hasWebsiteTargets: true
            )
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.canContinueFromBlockers(
                hasAppTargets: true,
                hasWebsiteTargets: false
            )
        )
    }

    func testPermissionOnlyWhenAChosenPipeIsOff() {
        XCTAssertFalse(
            OnboardingProofStartPlanner.needsPermissionStep(
                hasAppTargets: true,
                appsAuthorized: true,
                hasWebsiteTargets: true,
                websitesEnabled: true
            )
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.needsPermissionStep(
                hasAppTargets: false,
                appsAuthorized: false,
                hasWebsiteTargets: false,
                websitesEnabled: false
            )
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.needsPermissionStep(
                hasAppTargets: true,
                appsAuthorized: false,
                hasWebsiteTargets: false,
                websitesEnabled: true
            )
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.needsPermissionStep(
                hasAppTargets: false,
                appsAuthorized: false,
                hasWebsiteTargets: true,
                websitesEnabled: false
            )
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.needsPermissionStep(
                hasAppTargets: true,
                appsAuthorized: false,
                hasWebsiteTargets: true,
                websitesEnabled: true
            )
        )
    }

    func testPermissionContinueLandsOnFocusWithoutAReceipt() {
        XCTAssertEqual(
            OnboardingProofStartPlanner.permissionContinueTitle,
            "Continue to Focus"
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.permissionContinueTitle
                .localizedCaseInsensitiveContains("ready")
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.permissionContinueTitle
                .localizedCaseInsensitiveContains("skip")
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.permissionContinueTitle
                .localizedCaseInsensitiveContains("blocked")
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.showsPermissionContinueToFocus(
                hasAppTargets: false,
                appsAuthorized: false,
                hasWebsiteTargets: true,
                websitesEnabled: false
            )
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.showsPermissionContinueToFocus(
                hasAppTargets: true,
                appsAuthorized: true,
                hasWebsiteTargets: true,
                websitesEnabled: true
            )
        )
    }

    func testLeftoverReadyExtraStepFinishes() {
        XCTAssertTrue(
            OnboardingProofStartPlanner.shouldFinishPermission(
                hasAppTargets: true,
                appsAuthorized: true,
                hasWebsiteTargets: true,
                websitesEnabled: true
            )
        )
        XCTAssertTrue(
            OnboardingProofStartPlanner.shouldFinishPermission(
                hasAppTargets: false,
                appsAuthorized: false,
                hasWebsiteTargets: false,
                websitesEnabled: false
            )
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.shouldFinishPermission(
                hasAppTargets: true,
                appsAuthorized: false,
                hasWebsiteTargets: false,
                websitesEnabled: true
            )
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.permissionContinueTitle
                .localizedCaseInsensitiveContains("account")
        )
        XCTAssertFalse(
            OnboardingProofStartPlanner.permissionContinueTitle
                .localizedCaseInsensitiveContains("tour")
        )
    }
}
