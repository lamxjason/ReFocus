import XCTest
@testable import ReFocus

final class FocusHeroHonestyPlannerTests: XCTestCase {
    func testFailedReceiptDoesNotSayBlocked() {
        let truth = ProtectionTruth(
            state: .needsSetup(deviceName: "This iPhone", action: .enableScreenTime),
            title: "This iPhone needs setup",
            detail: "Allow Screen Time."
        )
        XCTAssertFalse(FocusHeroHonestyPlanner.mayClaimBlocked(state: truth.state))
    }

    func testDegradedReceiptDoesNotSayBlocked() {
        let truth = ProtectionTruth(
            state: .degraded(deviceName: "This Mac", reason: "Accessibility"),
            title: "Protection needs attention on This Mac",
            detail: "Turn on Accessibility."
        )
        XCTAssertFalse(FocusHeroHonestyPlanner.mayClaimBlocked(state: truth.state))
    }

    func testActiveReceiptMaySayBlocked() {
        let truth = ProtectionTruth(
            state: .localActive(platformName: "iPhone"),
            title: "Protected on this iPhone",
            detail: "This device has confirmed your Focus session."
        )
        XCTAssertTrue(FocusHeroHonestyPlanner.mayClaimBlocked(state: truth.state))
    }

    func testMacBlockingCopyWaitsForReceipt() {
        XCTAssertFalse(
            FocusHeroHonestyPlanner.websiteLayerMaySayBlocking(
                timerActive: true,
                websiteReceiptActive: false,
                websitePipeReady: true
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.websiteLayerMaySayBlocking(
                timerActive: true,
                websiteReceiptActive: true,
                websitePipeReady: false
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.websiteLayerMaySayBlocking(
                timerActive: false,
                websiteReceiptActive: false,
                websitePipeReady: false
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.websiteLayerMaySayBlocking(
                timerActive: false,
                websiteReceiptActive: false,
                websitePipeReady: true
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.websitePipeMaySayBlocking(
                filterEnabled: true,
                blockingIsActive: false,
                savedHosts: ["youtube.com"],
                displayedHosts: ["youtube.com"]
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.websitePipeMaySayBlocking(
                filterEnabled: true,
                blockingIsActive: true,
                savedHosts: [],
                displayedHosts: ["youtube.com"]
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.websitePipeMaySayBlocking(
                filterEnabled: true,
                blockingIsActive: true,
                savedHosts: ["youtube.com"],
                displayedHosts: ["youtube.com"]
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesMaySayActive(
                safariEnabled: true,
                shouldBlock: false,
                writtenRuleCount: 0,
                compiledHostCount: 3
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.safariRulesMaySayActive(
                safariEnabled: true,
                shouldBlock: true,
                writtenRuleCount: 3,
                compiledHostCount: 3
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.safariRulesAreAligned(
                savedHostCount: 3,
                writtenRuleCount: 0,
                compiledHostCount: 3,
                safariEnabled: true,
                shouldBlock: false
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesAreAligned(
                savedHostCount: 3,
                writtenRuleCount: 3,
                compiledHostCount: 3,
                safariEnabled: true,
                shouldBlock: false
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesMaySayActive(
                safariEnabled: false,
                shouldBlock: true,
                writtenRuleCount: 2,
                compiledHostCount: 2
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesMaySayActive(
                safariEnabled: true,
                shouldBlock: false,
                writtenRuleCount: 2,
                compiledHostCount: 2
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesMaySayActive(
                safariEnabled: true,
                shouldBlock: true,
                writtenRuleCount: 2,
                compiledHostCount: 3
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.safariRulesMaySayActive(
                safariEnabled: true,
                shouldBlock: true,
                writtenRuleCount: 2,
                compiledHostCount: 2
            )
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesStatus(
                savedHostCount: 2,
                writtenRuleCount: 2,
                compiledHostCount: 2,
                safariEnabled: false,
                shouldBlock: true
            ),
            "Check"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesStatus(
                savedHostCount: 2,
                writtenRuleCount: 2,
                compiledHostCount: 2,
                safariEnabled: true,
                shouldBlock: true
            ),
            "Active"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesStatus(
                savedHostCount: 2,
                writtenRuleCount: 0,
                compiledHostCount: 2,
                safariEnabled: true,
                shouldBlock: false
            ),
            "Idle"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesStatus(
                savedHostCount: 2,
                writtenRuleCount: 2,
                compiledHostCount: 2,
                safariEnabled: true,
                shouldBlock: false
            ),
            "Clear"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesDetail(
                savedHostCount: 2,
                writtenRuleCount: 2,
                compiledHostCount: 2,
                safariEnabled: false,
                shouldBlock: true
            ),
            "Safari is off. Saved sites are not blocked."
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesAreAligned(
                savedHostCount: 2,
                writtenRuleCount: 2,
                compiledHostCount: 2,
                safariEnabled: false,
                shouldBlock: true
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.safariRulesAreAligned(
                savedHostCount: 2,
                writtenRuleCount: 2,
                compiledHostCount: 2,
                safariEnabled: true,
                shouldBlock: true
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterRulesMaySayActive(
                filterEnabled: true,
                blockingIsActive: false,
                shouldBlock: true,
                savedHosts: ["youtube.com"],
                compiledHosts: ["youtube.com"]
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterRulesMaySayActive(
                filterEnabled: true,
                blockingIsActive: true,
                shouldBlock: false,
                savedHosts: ["youtube.com"],
                compiledHosts: ["youtube.com"]
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.macFilterRulesMaySayActive(
                filterEnabled: true,
                blockingIsActive: true,
                shouldBlock: true,
                savedHosts: ["youtube.com"],
                compiledHosts: ["youtube.com"]
            )
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.macFilterRulesStatus(
                savedHostCount: 1,
                filterEnabled: true,
                blockingIsActive: false,
                shouldBlock: false,
                savedHosts: ["youtube.com"],
                compiledHosts: ["youtube.com"],
                needsSignedBuild: false,
                fallbackStatus: "Off"
            ),
            "Idle"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.macFilterRulesStatus(
                savedHostCount: 1,
                filterEnabled: true,
                blockingIsActive: true,
                shouldBlock: true,
                savedHosts: ["youtube.com"],
                compiledHosts: ["youtube.com"],
                needsSignedBuild: false,
                fallbackStatus: "Off"
            ),
            "Active"
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.websiteTrySiteMayOpen(
                timerActive: true,
                websiteReceiptActive: false,
                websitePipeReady: false
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.websiteTrySiteMayOpen(
                timerActive: false,
                websiteReceiptActive: false,
                websitePipeReady: false
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.websiteTrySiteMayOpen(
                timerActive: false,
                websiteReceiptActive: false,
                websitePipeReady: true
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.websiteTrySiteMayOpen(
                timerActive: true,
                websiteReceiptActive: true,
                websitePipeReady: false
            )
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceStatus("Check"),
            "Check"
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceMayShowSuccess("Check")
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceDetail("Check"),
            "The filter is on. Saved sites are not in the dropping policy."
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceDetail("Check")
                .localizedCaseInsensitiveContains("sites load")
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceStatus("Idle"),
            "On"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceDetail("Idle"),
            "The signed website filter is on for saved websites."
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.macFilterRulesSurfaceMayShowSuccess("Active")
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount("Check")
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount("Set up")
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount("Empty")
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount("Idle")
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount("Active")
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariLaunchReadinessMayCount(
                safariEnabled: true,
                diagnosticsStatus: "Check"
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariLaunchReadinessMayCount(
                safariEnabled: false,
                diagnosticsStatus: "Idle"
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.safariLaunchReadinessMayCount(
                safariEnabled: true,
                diagnosticsStatus: "Idle"
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.safariLaunchReadinessMayCount(
                safariEnabled: true,
                diagnosticsStatus: "Active"
            )
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesSurfaceStatus("Check"),
            "Check"
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesSurfaceDetail("Idle"),
            "Safari is turned on for saved websites."
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.safariRulesSurfaceDetail("Check")
                .localizedCaseInsensitiveContains("can block")
        )
        XCTAssertEqual(
            FocusHeroHonestyPlanner.safariRulesSurfaceDetail("Check"),
            "Safari is on. Saved sites are not in the rule list."
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.snapshotMayListSessionOnNow(
                timerActive: true,
                appCount: 1,
                websiteCount: 1,
                appState: .degraded,
                websiteState: .active
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.snapshotMayListSessionOnNow(
                timerActive: true,
                appCount: 0,
                websiteCount: 1,
                appState: .inactive,
                websiteState: .active
            )
        )
    }

    func testIOSSessionOnNowWaitsForReceipt() {
        let sessionId = UUID()
        XCTAssertFalse(
            FocusHeroHonestyPlanner.sessionMayListOnNow(
                timerActive: true,
                snapshotSessionId: sessionId,
                liveSessionId: sessionId,
                appCount: 0,
                websiteCount: 3,
                appState: .inactive,
                websiteState: .failed
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.sessionMayListOnNow(
                timerActive: true,
                snapshotSessionId: sessionId,
                liveSessionId: sessionId,
                appCount: 2,
                websiteCount: 3,
                appState: .active,
                websiteState: .failed
            )
        )
        XCTAssertTrue(
            FocusHeroHonestyPlanner.sessionMayListOnNow(
                timerActive: true,
                snapshotSessionId: sessionId,
                liveSessionId: sessionId,
                appCount: 2,
                websiteCount: 3,
                appState: .active,
                websiteState: .active
            )
        )
        XCTAssertFalse(
            FocusHeroHonestyPlanner.sessionMayListOnNow(
                timerActive: true,
                snapshotSessionId: sessionId,
                liveSessionId: UUID(),
                appCount: 2,
                websiteCount: 3,
                appState: .active,
                websiteState: .active
            )
        )
    }
}
