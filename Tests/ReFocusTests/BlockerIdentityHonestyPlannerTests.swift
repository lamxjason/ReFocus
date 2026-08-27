import XCTest
@testable import ReFocus

final class BlockerIdentityHonestyPlannerTests: XCTestCase {
    func testInstagramMayClaimOtherDevice() {
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(tokenLabels: ["Instagram"])
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(
                macBundleIds: ["com.burbn.instagram"]
            )
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(domains: ["instagram.com"])
        )
    }

    func testNotesAndUnknownRefuseOtherDevice() {
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(tokenLabels: ["Notes"])
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(
                macBundleIds: ["com.apple.Notes"]
            )
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(domains: ["example.com"])
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(tokenLabels: [])
        )
    }

    func testUnreadLabelsRefuseOtherDeviceAndPersistNothing() {
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(
                tokenLabels: [],
                readableTokenCount: 0,
                expectedTokenCount: 2
            )
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: "com.apple.Notes").isEmpty
        )
        let unreadPlan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: [],
            readableTokenCount: 0,
            expectedTokenCount: 2,
            selectionIsEmpty: false,
            existingDomains: [],
            linkedDomains: []
        )
        XCTAssertTrue(unreadPlan.domainsToAdd.isEmpty)
        XCTAssertTrue(unreadPlan.domainsToRemove.isEmpty)
    }

    func testNotesLabelPersistsNothing() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: ["Notes"],
            readableTokenCount: 1,
            expectedTokenCount: 1,
            selectionIsEmpty: false,
            existingDomains: [],
            linkedDomains: []
        )
        XCTAssertTrue(plan.domainsToAdd.isEmpty)
        XCTAssertTrue(plan.nextLinkedDomains.isEmpty)
        XCTAssertTrue(
            TokenIdentityProbePersistPlanner.stagedCatalogHosts(tokenLabels: ["Notes"]).isEmpty
        )
    }

    func testInstagramMacPickPersistsCatalogHostsOnly() {
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: "com.burbn.instagram"),
            ["instagr.am", "instagram.com"]
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: "com.apple.MobileSMS").isEmpty
        )
    }

    func testMacHeaderRefusesCrossDeviceForUnknownApps() {
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.macAppsHeaderDetail(bundleIds: ["com.apple.Notes"]),
            "Apps stay on this Mac."
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.macAppsHeaderDetail(bundleIds: ["com.apple.Notes"])
                .contains("iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.macAppsHeaderDetail(
                bundleIds: ["com.burbn.instagram"]
            ),
            "Matching sites can be saved on iPhone."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.macAppsHeaderDetail(bundleIds: []),
            "Apps stay on this Mac."
        )
    }

    func testIPhoneCopyRefusesMacClaimUntilIdentityResolves() {
        XCTAssertNil(
            BlockerIdentityHonestyPlanner.iPhoneAppsDetail(
                tokenLabels: ["Notes"],
                hasSelection: true
            )
        )
        XCTAssertNil(
            BlockerIdentityHonestyPlanner.iPhoneAppsDetail(
                tokenLabels: [],
                hasSelection: true
            )
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.iPhoneAppsDetail(
                tokenLabels: ["Instagram"],
                hasSelection: true
            ),
            "Matching sites can be saved on Mac."
        )
        XCTAssertEqual(
            AppsSurfaceHonestyCopyPolicy.idleSubtitle(
                authorized: true,
                hasSelection: true,
                tokenLabels: ["Notes"]
            ),
            "Saved on iPhone."
        )
        XCTAssertFalse(
            AppsSurfaceHonestyCopyPolicy.idleSubtitle(
                authorized: true,
                hasSelection: true,
                tokenLabels: ["Notes"]
            ).contains("Mac")
        )
        XCTAssertEqual(
            AppsSurfaceHonestyCopyPolicy.idleSubtitle(
                authorized: true,
                hasSelection: true,
                tokenLabels: ["Instagram"]
            ),
            "Saved on iPhone. Matching sites can be saved on Mac."
        )
        XCTAssertEqual(
            AppsSurfaceHonestyCopyPolicy.idleSubtitle(
                authorized: true,
                hasSelection: true
            ),
            "Saved on iPhone."
        )
    }

    func testInstagramCrossDeviceLawStillExpandsSitesAndMacApp() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: ["Instagram"]),
            ["instagram.com", "instagr.am"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.macBundleIds(
                matchingDomains: ["instagram.com", "instagr.am"]
            ),
            ["com.burbn.instagram"]
        )
    }

    func testLeftoverReceiptCopyRefusesUnknownAndNotes() {
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverReceiptStatusTitle(
                claimedTitle: "Saved on Mac and iPhone",
                domains: ["example.com"]
            ),
            "Saved sites"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverReceiptStatusTitle(
                claimedTitle: "Mac and iPhone",
                domains: []
            ),
            "Saved sites"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverReceiptStatusTitle(
                claimedTitle: "Update Mac and iPhone",
                domains: ["example.com"]
            ),
            "Update Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverReceiptStatusTitle(
                claimedTitle: "Saved on Mac and iPhone",
                domains: ["instagram.com"]
            ),
            "Saved on Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverReceiptStatusDetail(
                claimedDetail: "Saved sites on Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Saved sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverReceiptStatusDetail(
                claimedDetail: "Sites are saved on Mac and iPhone.",
                domains: ["instagram.com"]
            ),
            "Sites are saved on Mac and iPhone."
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: "com.apple.Notes").isEmpty
        )
    }

    func testLeftoverMismatchShareRefusesUnknownAndNotes() {
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverMismatchShareState(domains: ["example.com"]),
            "State: Saved sites need updating."
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.leftoverMismatchShareState(domains: ["example.com"])
                .contains("Mac and iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverMismatchShareState(domains: ["instagram.com"]),
            "State: Saved sites need updating on Mac and iPhone."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverMismatchUpdateAction(
                domains: ["example.com"],
                currentDevicePhrase: "iPhone's sites"
            ),
            "Update action: save iPhone's sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverMismatchUpdateAccessibility(
                domains: ["example.com"]
            ),
            "Update saved sites"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.leftoverMismatchUpdateAccessibility(
                domains: ["instagram.com"]
            ),
            "Update Mac and iPhone with these sites"
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.mayClaimOtherDevice(tokenLabels: ["Notes"])
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.leftoverMismatchBlockingCheck(domains: ["example.com"])
                .contains("Mac and iPhone")
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.leftoverMismatchBlockingCheck(domains: ["instagram.com"])
                .contains("Mac and iPhone")
        )
    }

    func testLivePairCopyRefusesUnknownAndNotes() {
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac and iPhone",
                domains: ["example.com"]
            ),
            "Saved sites"
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac and iPhone",
                domains: ["example.com"]
            ).contains("Mac and iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac and iPhone",
                domains: ["instagram.com"]
            ),
            "Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Update Mac and iPhone",
                domains: ["example.com"]
            ),
            "Update Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Saved on both",
                domains: ["example.com"]
            ),
            "Saved sites"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites on Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Saved sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Ready on Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Saved sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites on Mac and iPhone.",
                domains: ["instagram.com"]
            ),
            "Saved sites on Mac and iPhone."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Save these sites for Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Save these sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.iPadBlocksPairDetail(domains: ["example.com"]),
            "Apps stay on this iPad. Sites stay on this iPad."
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.iPadBlocksPairDetail(domains: ["example.com"])
                .contains("Mac and iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.iPadBlocksPairDetail(domains: ["instagram.com"]),
            "Apps stay on this iPad. Sites can be saved for Mac and iPhone."
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: "com.apple.Notes").isEmpty
        )
    }

    func testLivePairCopyGatesMacMenuBarPresenceClaims() {
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac · iPhone",
                domains: ["instagram.com"]
            ),
            "Mac · iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac · iPhone",
                domains: ["example.com"]
            ),
            "Saved sites"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Mac · iPhone",
                domains: []
            ),
            "Saved sites"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites ready on Mac and iPhone",
                domains: ["example.com"]
            ),
            "Saved sites."
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites ready on Mac and iPhone",
                domains: ["example.com"]
            ).contains("Mac and iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites ready on Mac and iPhone",
                domains: ["instagram.com"]
            ),
            "Saved sites ready on Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saving to Mac and iPhone",
                domains: ["example.com"]
            ),
            "Saving these sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saving to Mac and iPhone",
                domains: ["instagram.com"]
            ),
            "Saving to Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairTitle(
                claimedTitle: "Update Mac and iPhone",
                domains: ["example.com"]
            ),
            "Update Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Sign in once for Mac and iPhone",
                domains: ["example.com"]
            ),
            "Sign in once for Mac and iPhone"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saving sites for Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Saving these sites."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Use the same account on Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Use the same account."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites work on Mac and iPhone. Apps stay on each device.",
                domains: ["example.com"]
            ),
            "Saved sites. Apps stay on each device."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "5 saved on Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Saved sites."
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "5 saved on Mac and iPhone.",
                domains: ["example.com"]
            ).contains("Mac and iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Saved sites work on Mac and iPhone. Apps stay on each device.",
                domains: ["instagram.com"]
            ),
            "Saved sites work on Mac and iPhone. Apps stay on each device."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.livePairDetail(
                claimedDetail: "Yearly plan for saved sites on Mac and iPhone.",
                domains: ["example.com"]
            ),
            "Yearly plan for saved sites on Mac and iPhone."
        )
    }

    func testLiveNotificationCopyRefusesUnenforcedBlockAndUnknownPair() {
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.liveNotificationMayPost(didEnforce: false)
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.liveNotificationMayPost(didEnforce: true)
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationTitle(
                claimedTitle: "App Blocked",
                didEnforce: false
            ),
            "ReFocus"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "Notes is blocked during this focus session.",
                didEnforce: false,
                tokenLabels: ["Notes"]
            ),
            "ReFocus did not block this."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationTitle(
                claimedTitle: "App Blocked",
                didEnforce: true,
                macBundleIds: ["com.apple.Notes"]
            ),
            "App Blocked"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "Notes is blocked during this focus session.",
                didEnforce: true,
                macBundleIds: ["com.apple.Notes"]
            ),
            "Notes is blocked during this focus session."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "Notes is blocked on Mac and iPhone.",
                didEnforce: true,
                tokenLabels: ["Notes"]
            ),
            "Notes is blocked."
        )
        XCTAssertFalse(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "Notes is blocked on Mac and iPhone.",
                didEnforce: true,
                tokenLabels: ["Notes"]
            ).contains("Mac and iPhone")
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "Instagram is blocked on Mac and iPhone.",
                didEnforce: true,
                domains: ["instagram.com"]
            ),
            "Instagram is blocked on Mac and iPhone."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "example.com is blocked on Mac and iPhone.",
                didEnforce: true,
                domains: ["example.com"]
            ),
            "example.com is blocked."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationTitle(
                claimedTitle: "Blocked on Mac and iPhone",
                didEnforce: true,
                domains: ["example.com"]
            ),
            "Blocked"
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationBody(
                claimedBody: "Notes is blocked on Mac and iPhone.",
                didEnforce: false,
                tokenLabels: ["Notes"]
            ),
            "ReFocus did not block this."
        )
        XCTAssertEqual(
            BlockerIdentityHonestyPlanner.liveNotificationTitle(
                claimedTitle: "Update Mac and iPhone",
                didEnforce: true,
                domains: ["example.com"]
            ),
            "Update Mac and iPhone"
        )
        XCTAssertTrue(
            BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: "com.apple.Notes").isEmpty
        )
    }
}
