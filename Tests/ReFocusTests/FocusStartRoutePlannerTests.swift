import XCTest
@testable import ReFocus

final class FocusStartRoutePlannerTests: XCTestCase {
    private func ios(
        idle: Bool = true,
        apps: Bool = false,
        sites: Bool = false,
        screenTime: Bool = true,
        safari: Bool = true,
        simulator: Bool = false
    ) -> FocusStartRoutePlanner.Inputs {
        FocusStartRoutePlanner.Inputs(
            isTimerIdle: idle,
            hasAppTargets: apps,
            hasWebsiteTargets: sites,
            screenTimeApproved: screenTime,
            safariEnabled: safari,
            isSimulator: simulator,
            isMac: false,
            macFilterEnabled: true,
            macNeedsSignedBuild: false
        )
    }

    private func mac(
        idle: Bool = true,
        apps: Bool = false,
        sites: Bool = false,
        filter: Bool = true,
        signedBuild: Bool = false,
        accessibility: Bool = true
    ) -> FocusStartRoutePlanner.Inputs {
        FocusStartRoutePlanner.Inputs(
            isTimerIdle: idle,
            hasAppTargets: apps,
            hasWebsiteTargets: sites,
            screenTimeApproved: true,
            safariEnabled: true,
            isSimulator: false,
            isMac: true,
            macFilterEnabled: filter,
            macNeedsSignedBuild: signedBuild,
            macAccessibilityApproved: accessibility
        )
    }

    func testEmptyTimerIdleOpensBlockerSetup() {
        XCTAssertEqual(FocusStartRoutePlanner.route(ios()), .chooseBlocks)
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .chooseBlocks),
            "Choose what to block"
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startDetail(for: .chooseBlocks),
            "Pick apps or sites first."
        )
        XCTAssertFalse(FocusStartRoutePlanner.mayStartSession(for: .chooseBlocks))
        XCTAssertFalse(FocusStartRoutePlanner.showsTargetStatus(for: .chooseBlocks))
        XCTAssertFalse(FocusStartRoutePlanner.showsSeparateBlockersDoor(for: .chooseBlocks))
    }

    func testEmptyTimerIdleBeatsSafariAndScreenTimeRepair() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(
                ios(apps: false, sites: false, screenTime: false, safari: false)
            ),
            .chooseBlocks
        )
    }

    func testAppsNeedScreenTimeOnARealDevice() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(ios(apps: true, screenTime: false)),
            .grantScreenTime
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .grantScreenTime),
            "Allow Screen Time"
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startDetail(for: .grantScreenTime),
            "Apps need Screen Time first."
        )
        XCTAssertFalse(FocusStartRoutePlanner.mayStartSession(for: .grantScreenTime))
    }

    func testSimulatorDoesNotAskForScreenTime() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(
                ios(apps: true, screenTime: false, simulator: true)
            ),
            .start
        )
    }

    func testPreparedDeviceNeedsSafariRepair() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(ios(sites: true, safari: false)),
            .turnOnSafari
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .turnOnSafari),
            "Turn on Safari"
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startDetail(for: .turnOnSafari),
            "Sites need Safari on first."
        )
        XCTAssertFalse(FocusStartRoutePlanner.mayStartSession(for: .turnOnSafari))
    }

    func testScreenTimeBeatsSafariWhenBothNeedRepair() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(
                ios(apps: true, sites: true, screenTime: false, safari: false)
            ),
            .grantScreenTime
        )
    }

    func testSimulatorDoesNotClaimSafariRepair() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(
                ios(sites: true, safari: false, simulator: true)
            ),
            .start
        )
    }

    func testPreparedIdleStarts() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(ios(apps: true, sites: true)),
            .start
        )
        XCTAssertTrue(FocusStartRoutePlanner.mayStartSession(for: .start))
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .start),
            "Start Focus"
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startDetail(for: .start),
            "Begin this session."
        )
        XCTAssertTrue(FocusStartRoutePlanner.showsTargetStatus(for: .start))
        XCTAssertTrue(FocusStartRoutePlanner.showsSeparateBlockersDoor(for: .start))
    }

    func testRepairRoutesKeepTargetStatusWithoutASecondChoose() {
        XCTAssertTrue(FocusStartRoutePlanner.showsTargetStatus(for: .turnOnSafari))
        XCTAssertTrue(FocusStartRoutePlanner.showsTargetStatus(for: .grantScreenTime))
        XCTAssertTrue(FocusStartRoutePlanner.showsSeparateBlockersDoor(for: .turnOnSafari))
    }

    func testMacUnsignedFilterIsSetUpMac() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(mac(sites: true, filter: false, signedBuild: true)),
            .setUpMac
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .setUpMac),
            "Set up Mac"
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startDetail(for: .setUpMac),
            "Website blocking needs a signed Mac build."
        )
        XCTAssertFalse(FocusStartRoutePlanner.mayStartSession(for: .setUpMac))
    }

    func testMacFilterOffIsTurnOnMac() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(mac(sites: true, filter: false)),
            .turnOnMac
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .turnOnMac),
            "Turn on Mac"
        )
        XCTAssertFalse(FocusStartRoutePlanner.mayStartSession(for: .turnOnMac))
    }

    func testMacAppsOnlyCanStartWithoutFilter() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(mac(apps: true, sites: false, filter: false)),
            .start
        )
    }

    func testMacAppsNeedAccessibility() {
        XCTAssertEqual(
            FocusStartRoutePlanner.route(mac(apps: true, sites: false, accessibility: false)),
            .allowAccessibility
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: .allowAccessibility),
            "Allow Accessibility"
        )
        XCTAssertEqual(
            FocusStartRoutePlanner.startDetail(for: .allowAccessibility),
            "Apps need Accessibility first."
        )
        XCTAssertFalse(FocusStartRoutePlanner.mayStartSession(for: .allowAccessibility))
        XCTAssertEqual(
            FocusStartRoutePlanner.route(mac(apps: true, sites: false, accessibility: true)),
            .start
        )
    }

    func testScheduleSurfaceDoesNotStealTimerEmptySetup() {
        XCTAssertEqual(FocusStartRoutePlanner.route(ios(idle: false)), .start)
    }

    func testRoutedStartUsesSameEmptyRuleAsIdle() {
        let routed = FocusStartRoutePlanner.route(ios(simulator: true))
        XCTAssertEqual(routed, .chooseBlocks)
        XCTAssertEqual(
            FocusStartRoutePlanner.startTitle(for: routed),
            "Choose what to block"
        )
    }
}
