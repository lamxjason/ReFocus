import XCTest
@testable import ReFocus

final class BlockerIdentityTokenSyncPlannerTests: XCTestCase {
    func testInstagramTokenLabelBecomesSitesAndMacApp() {
        XCTAssertEqual(
            BlockerIdentityCatalog.identities(matchingTokenLabel: "Instagram").map(\.id),
            ["instagram"]
        )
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

    func testInstagramDomainTokenLabelMatchesCatalogHost() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: ["https://www.instagram.com/reels"]),
            ["instagram.com", "instagr.am"]
        )
    }

    func testTwitterTokenLabelMapsToXIdentity() {
        XCTAssertEqual(
            BlockerIdentityCatalog.identities(matchingTokenLabel: "Twitter").map(\.id),
            ["x"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: ["Twitter"]),
            ["twitter.com", "x.com"]
        )
    }

    func testCategoryLabelDoesNotInventInstagram() {
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingTokenLabel: "Social Networking").isEmpty
        )
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.domains(
                matchingTokenLabels: ["Social Networking", "Entertainment"]
            ).isEmpty
        )
    }

    func testLookalikeLabelDoesNotMatch() {
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingTokenLabel: "Instagrammable").isEmpty
        )
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingTokenLabel: "not-instagram.com").isEmpty
        )
    }

    func testPickerInstagramAddsMissingSites() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: ["Instagram"],
            readableTokenCount: 1,
            expectedTokenCount: 1,
            selectionIsEmpty: false,
            existingDomains: [],
            linkedDomains: []
        )
        XCTAssertEqual(plan.domainsToAdd, ["instagr.am", "instagram.com"])
        XCTAssertTrue(plan.domainsToRemove.isEmpty)
        XCTAssertEqual(plan.nextLinkedDomains, ["instagr.am", "instagram.com"])
    }

    func testClearingPickerRemovesOnlyTokenLinkedSites() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: [],
            readableTokenCount: 0,
            expectedTokenCount: 0,
            selectionIsEmpty: true,
            existingDomains: ["instagram.com", "instagr.am", "youtube.com"],
            linkedDomains: ["instagram.com", "instagr.am"]
        )
        XCTAssertTrue(plan.domainsToAdd.isEmpty)
        XCTAssertEqual(plan.domainsToRemove, ["instagr.am", "instagram.com"])
        XCTAssertTrue(plan.nextLinkedDomains.isEmpty)
    }

    func testCatalogPickedInstagramSurvivesScreenTimeDeselect() {
        let selected = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: ["Instagram"],
            readableTokenCount: 1,
            expectedTokenCount: 1,
            selectionIsEmpty: false,
            existingDomains: ["instagram.com", "instagr.am"],
            linkedDomains: []
        )
        XCTAssertTrue(selected.domainsToAdd.isEmpty)
        XCTAssertTrue(selected.nextLinkedDomains.isEmpty)

        let deselected = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: [],
            readableTokenCount: 0,
            expectedTokenCount: 0,
            selectionIsEmpty: true,
            existingDomains: ["instagram.com", "instagr.am"],
            linkedDomains: selected.nextLinkedDomains
        )
        XCTAssertTrue(deselected.domainsToRemove.isEmpty)
    }

    func testCategoryOnlySelectionClearsTokenLinkedSites() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: [],
            readableTokenCount: 0,
            expectedTokenCount: 0,
            selectionIsEmpty: false,
            existingDomains: ["instagram.com", "instagr.am", "youtube.com"],
            linkedDomains: ["instagram.com", "instagr.am"]
        )
        XCTAssertTrue(plan.domainsToAdd.isEmpty)
        XCTAssertEqual(plan.domainsToRemove, ["instagr.am", "instagram.com"])
        XCTAssertTrue(plan.nextLinkedDomains.isEmpty)
    }

    func testUnreadTokensDoNotDeleteLinkedSites() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: [],
            readableTokenCount: 0,
            expectedTokenCount: 2,
            selectionIsEmpty: false,
            existingDomains: ["instagram.com", "instagr.am"],
            linkedDomains: ["instagram.com", "instagr.am"]
        )
        XCTAssertTrue(plan.domainsToAdd.isEmpty)
        XCTAssertTrue(plan.domainsToRemove.isEmpty)
        XCTAssertEqual(plan.nextLinkedDomains, ["instagram.com", "instagr.am"])
    }

    func testPartialReadOnlyAdds() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: ["Instagram"],
            readableTokenCount: 1,
            expectedTokenCount: 2,
            selectionIsEmpty: false,
            existingDomains: [],
            linkedDomains: ["youtube.com"]
        )
        XCTAssertEqual(plan.domainsToAdd, ["instagr.am", "instagram.com"])
        XCTAssertTrue(plan.domainsToRemove.isEmpty)
        XCTAssertEqual(
            plan.nextLinkedDomains,
            ["instagram.com", "instagr.am", "youtube.com"]
        )
    }

    func testIncompleteEmptyScheduleDoesNotUnlinkAppsInstagram() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: [],
            readableTokenCount: 0,
            expectedTokenCount: 0,
            selectionIsEmpty: true,
            existingDomains: ["instagram.com", "instagr.am", "youtube.com"],
            linkedDomains: ["instagram.com", "instagr.am"],
            contextIsComplete: false
        )
        XCTAssertTrue(plan.domainsToAdd.isEmpty)
        XCTAssertTrue(plan.domainsToRemove.isEmpty)
        XCTAssertEqual(plan.nextLinkedDomains, ["instagram.com", "instagr.am"])
    }

    func testIncompleteInstagramModeAddsSitesWithoutRemovingSiblings() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: ["Instagram"],
            readableTokenCount: 1,
            expectedTokenCount: 1,
            selectionIsEmpty: false,
            existingDomains: ["youtube.com"],
            linkedDomains: ["youtube.com"],
            contextIsComplete: false
        )
        XCTAssertEqual(plan.domainsToAdd, ["instagr.am", "instagram.com"])
        XCTAssertTrue(plan.domainsToRemove.isEmpty)
        XCTAssertEqual(
            plan.nextLinkedDomains,
            ["instagram.com", "instagr.am", "youtube.com"]
        )
    }

    func testRoutineAttachesInstagramHostsWithoutDroppingTypedSiblings() {
        let attached = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: ["youtube.com"],
            tokenLabels: ["Instagram"]
        )
        XCTAssertEqual(attached, ["youtube.com", "instagr.am", "instagram.com"])
    }

    func testRoutineDoesNotDuplicateExistingInstagramHost() {
        let attached = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: ["instagram.com"],
            tokenLabels: ["Instagram"]
        )
        XCTAssertEqual(attached, ["instagram.com", "instagr.am"])
    }

    func testUnknownRoutineLabelAttachesNothing() {
        let attached = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: ["example.com"],
            tokenLabels: ["Notes"]
        )
        XCTAssertEqual(attached, ["example.com"])
    }

    func testMacInstagramBundleAttachesCatalogHosts() {
        let attached = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: ["youtube.com"],
            tokenLabels: [],
            macBundleIds: ["com.burbn.instagram"]
        )
        XCTAssertEqual(attached, ["youtube.com", "instagr.am", "instagram.com"])
    }

    func testUnknownMacBundleAttachesNothing() {
        let attached = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: ["example.com"],
            tokenLabels: [],
            macBundleIds: ["com.apple.Notes"]
        )
        XCTAssertEqual(attached, ["example.com"])
    }

    func testUnknownAppLabelPersistsNothing() {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: ["Notes"],
            readableTokenCount: 1,
            expectedTokenCount: 1,
            selectionIsEmpty: false,
            existingDomains: [],
            linkedDomains: []
        )
        XCTAssertTrue(plan.domainsToAdd.isEmpty)
        XCTAssertTrue(plan.domainsToRemove.isEmpty)
        XCTAssertTrue(plan.nextLinkedDomains.isEmpty)
    }
}
