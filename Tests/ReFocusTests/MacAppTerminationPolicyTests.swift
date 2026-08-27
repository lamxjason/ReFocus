import XCTest
@testable import ReFocus

final class MacAppTerminationPolicyTests: XCTestCase {
    func testAlreadyDeadIsRecordedTerminatedWithoutAnotherAttempt() {
        let action = MacAppTerminationPolicy.nextAction(
            isTerminated: true,
            politeAttempted: false,
            forceAttempted: false,
            hasAccessibilityPermission: true
        )
        XCTAssertEqual(action, .recordTerminated)
    }

    func testFirstStepIsPoliteTerminate() {
        let action = MacAppTerminationPolicy.nextAction(
            isTerminated: false,
            politeAttempted: false,
            forceAttempted: false,
            hasAccessibilityPermission: true
        )
        XCTAssertEqual(action, .politeTerminate)
    }

    func testPoliteFailureWithAccessibilityEscalatesToForce() {
        let action = MacAppTerminationPolicy.nextAction(
            isTerminated: false,
            politeAttempted: true,
            forceAttempted: false,
            hasAccessibilityPermission: true
        )
        XCTAssertEqual(action, .forceTerminate)
    }

    func testPoliteFailureWithoutAccessibilityDoesNotClaimSuccess() {
        let action = MacAppTerminationPolicy.nextAction(
            isTerminated: false,
            politeAttempted: true,
            forceAttempted: false,
            hasAccessibilityPermission: false
        )
        XCTAssertEqual(action, .recordStillRunning)
    }

    func testForceFailureRecordsStillRunning() {
        let action = MacAppTerminationPolicy.nextAction(
            isTerminated: false,
            politeAttempted: true,
            forceAttempted: true,
            hasAccessibilityPermission: true
        )
        XCTAssertEqual(action, .recordStillRunning)
    }

    func testHonestyDoesNotClaimActiveFromObserverAlone() {
        let honesty = MacAppEnforcementHonestyPolicy.decide(
            targetCount: 3,
            isEnabled: true,
            observerAttached: true,
            hasAccessibilityPermission: true,
            snapshot: nil
        )
        XCTAssertEqual(honesty.state, .preparing)
        XCTAssertNotEqual(honesty.state, .active)
    }

    func testHonestyIsDegradedWhenTargetsStillRun() {
        let honesty = MacAppEnforcementHonestyPolicy.decide(
            targetCount: 2,
            isEnabled: true,
            observerAttached: true,
            hasAccessibilityPermission: true,
            snapshot: MacAppTerminationSnapshot(attemptedCount: 2, stillRunningCount: 1)
        )
        XCTAssertEqual(honesty.state, .degraded)
    }

    func testHonestyDoesNotClaimActiveWhenNothingWasTerminated() {
        let empty = MacAppEnforcementHonestyPolicy.decide(
            targetCount: 3,
            isEnabled: true,
            observerAttached: true,
            hasAccessibilityPermission: true,
            snapshot: .empty
        )
        XCTAssertEqual(empty.state, .preparing)
        XCTAssertNotEqual(empty.state, .active)
    }

    func testHonestyIsActiveOnlyAfterZeroStillRunning() {
        let honesty = MacAppEnforcementHonestyPolicy.decide(
            targetCount: 2,
            isEnabled: true,
            observerAttached: true,
            hasAccessibilityPermission: true,
            snapshot: MacAppTerminationSnapshot(attemptedCount: 2, stillRunningCount: 0)
        )
        XCTAssertEqual(honesty.state, .active)
        XCTAssertEqual(honesty.reasonCode, .none)
    }

    func testHonestyFailsWithoutAccessibility() {
        let honesty = MacAppEnforcementHonestyPolicy.decide(
            targetCount: 1,
            isEnabled: true,
            observerAttached: true,
            hasAccessibilityPermission: false,
            snapshot: MacAppTerminationSnapshot(attemptedCount: 1, stillRunningCount: 1)
        )
        XCTAssertEqual(honesty.state, .failed)
        XCTAssertEqual(honesty.reasonCode, .accessibilityDenied)
    }
}

final class MacAppCatalogPlannerTests: XCTestCase {
    func testSearchRootsIncludeSystemAndUserApplications() {
        let roots = MacAppCatalogPlanner.searchRoots(homeDirectory: "/Users/jason")
        XCTAssertEqual(roots, [
            "/Applications",
            "/System/Applications",
            "/Users/jason/Applications"
        ])
    }

    func testCollectsAppBundlesAndDescendsUtilities() {
        XCTAssertTrue(MacAppCatalogPlanner.shouldCollectApp(pathExtension: "app"))
        XCTAssertTrue(MacAppCatalogPlanner.shouldCollectApp(pathExtension: "APP"))
        XCTAssertFalse(MacAppCatalogPlanner.shouldCollectApp(pathExtension: "plist"))
        XCTAssertTrue(
            MacAppCatalogPlanner.shouldDescendOneLevel(
                name: "Utilities",
                pathExtension: "",
                isDirectory: true
            )
        )
        XCTAssertFalse(
            MacAppCatalogPlanner.shouldDescendOneLevel(
                name: "Messages.app",
                pathExtension: "app",
                isDirectory: true
            )
        )
        XCTAssertFalse(
            MacAppCatalogPlanner.shouldDescendOneLevel(
                name: ".hidden",
                pathExtension: "",
                isDirectory: true
            )
        )
    }

    func testDedupesBundleIdsKeepingFirst() {
        XCTAssertEqual(
            MacAppCatalogPlanner.uniqueBundleIdsKeepingFirst([
                "com.apple.MobileSMS",
                "com.apple.Music",
                "com.apple.MobileSMS",
                ""
            ]),
            ["com.apple.MobileSMS", "com.apple.Music"]
        )
    }
}
