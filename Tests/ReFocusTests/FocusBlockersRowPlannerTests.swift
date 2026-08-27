import XCTest
@testable import ReFocus

final class FocusBlockersRowPlannerTests: XCTestCase {
    func testIdentityNeverClaimsABlockOrTheOtherDevice() {
        let titles = [
            FocusBlockersRowPlanner.identityTitle(appCount: 0, siteCount: 0),
            FocusBlockersRowPlanner.identityTitle(appCount: 3, siteCount: 0),
            FocusBlockersRowPlanner.identityTitle(appCount: 0, siteCount: 5),
            FocusBlockersRowPlanner.identityTitle(appCount: 3, siteCount: 5)
        ]

        XCTAssertEqual(titles[0], "Add apps or sites")
        XCTAssertEqual(titles[1], "3 apps")
        XCTAssertEqual(titles[2], "5 sites")
        XCTAssertEqual(titles[3], "3 apps, 5 sites")

        for title in titles {
            XCTAssertFalse(title.localizedCaseInsensitiveContains("block"))
            XCTAssertFalse(title.contains("Mac"))
            XCTAssertFalse(title.contains("iPhone"))
        }
    }

    func testIdleStartShowsCountOnly() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 0,
                siteCount: 5,
                isSessionActive: false,
                protectionState: .localOnly,
                startRoute: .start,
                honestyTitle: "Saved for Focus",
                startDetail: "Begin this session."
            )
        )

        XCTAssertEqual(row.title, "5 sites")
        XCTAssertEqual(row.detail, "")
        XCTAssertEqual(row.status, "")
        XCTAssertEqual(row.tone, .neutral)
        XCTAssertEqual(row.accessibilityLabel, "5 sites")
    }

    func testIdleRepairShowsSetupWithoutABlockClaim() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 0,
                siteCount: 5,
                isSessionActive: false,
                protectionState: .localOnly,
                startRoute: .turnOnSafari,
                honestyTitle: "Saved for Focus",
                startDetail: "Sites need Safari on first."
            )
        )

        XCTAssertEqual(row.title, "5 sites")
        XCTAssertEqual(row.detail, "Sites need Safari on first.")
        XCTAssertEqual(row.status, "Setup")
        XCTAssertEqual(row.tone, .needsAttention)
        XCTAssertFalse(row.detail.localizedCaseInsensitiveContains("blocked"))
    }

    func testActiveWaitingKeepsTheOtherDeviceHonest() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 0,
                siteCount: 5,
                isSessionActive: true,
                protectionState: .waiting(deviceName: "Jason’s Mac"),
                startRoute: .start,
                honestyTitle: "Waiting on Jason’s Mac",
                startDetail: "Begin this session."
            )
        )

        XCTAssertEqual(row.title, "5 sites")
        XCTAssertEqual(row.detail, "Waiting on Jason’s Mac")
        XCTAssertEqual(row.status, "Waiting")
        XCTAssertEqual(row.tone, .needsAttention)
        XCTAssertFalse(row.title.contains("Mac and iPhone"))
    }

    func testActiveReceiptDoesNotBadgeBlocked() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 2,
                siteCount: 3,
                isSessionActive: true,
                protectionState: .allActive,
                startRoute: .start,
                honestyTitle: "Protected on all devices",
                startDetail: "Begin this session."
            )
        )

        XCTAssertEqual(row.title, "2 apps, 3 sites")
        XCTAssertEqual(row.detail, "")
        XCTAssertEqual(row.status, "")
        XCTAssertEqual(row.tone, .active)
        XCTAssertFalse(row.accessibilityLabel.localizedCaseInsensitiveContains("blocked"))
    }

    func testActiveNeedsSetupShowsSetup() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 0,
                siteCount: 5,
                isSessionActive: true,
                protectionState: .needsSetup(
                    deviceName: "iPhone",
                    action: .enableSafariExtension
                ),
                startRoute: .start,
                honestyTitle: "This iPhone needs setup",
                startDetail: "Begin this session."
            )
        )

        XCTAssertEqual(row.title, "5 sites")
        XCTAssertEqual(row.detail, "This iPhone needs setup")
        XCTAssertEqual(row.status, "Setup")
        XCTAssertEqual(row.tone, .needsAttention)
    }

    func testActiveDegradedShowsCheck() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 1,
                siteCount: 0,
                isSessionActive: true,
                protectionState: .degraded(
                    deviceName: "Mac",
                    reason: "Filter dropped"
                ),
                startRoute: .start,
                honestyTitle: "Protection needs attention on this Mac",
                startDetail: "Begin this session."
            )
        )

        XCTAssertEqual(row.title, "1 app")
        XCTAssertEqual(row.detail, "Protection needs attention on this Mac")
        XCTAssertEqual(row.status, "Check")
        XCTAssertEqual(row.tone, .needsAttention)
    }

    func testActiveLocalOnlyStaysNeutral() {
        let row = FocusBlockersRowPlanner.row(
            .init(
                appCount: 0,
                siteCount: 5,
                isSessionActive: true,
                protectionState: .localOnly,
                startRoute: .start,
                honestyTitle: "Saved for Focus",
                startDetail: "Begin this session."
            )
        )

        XCTAssertEqual(row.title, "5 sites")
        XCTAssertEqual(row.detail, "")
        XCTAssertEqual(row.status, "")
        XCTAssertEqual(row.tone, .neutral)
        XCTAssertFalse(FocusHeroHonestyPlanner.mayClaimBlocked(state: .localOnly))
    }
}
