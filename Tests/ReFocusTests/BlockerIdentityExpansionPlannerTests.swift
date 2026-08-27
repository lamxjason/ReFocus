import XCTest
@testable import ReFocus

final class BlockerIdentityExpansionPlannerTests: XCTestCase {
    func testInstagramDomainExpandsToSiblingsAndMacApp() {
        let domains = BlockerIdentityExpansionPlanner.expandedDomains(from: ["https://www.instagram.com/reels"])
        XCTAssertEqual(domains, ["instagram.com", "instagr.am"])
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.macBundleIds(matchingDomains: domains),
            ["com.burbn.instagram"]
        )
    }

    func testMacInstagramBundleExpandsToSites() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingMacBundleIds: ["com.burbn.instagram"]),
            ["instagram.com", "instagr.am"]
        )
    }

    func testAddingKnownSitePersistsMissingSiblingsOnly() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domainsToPersist(
                adding: "instagram.com",
                existing: []
            ),
            ["instagr.am", "instagram.com"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domainsToPersist(
                adding: "instagram.com",
                existing: ["instagram.com"]
            ),
            ["instagr.am"]
        )
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.domainsToPersist(
                adding: "instagram.com",
                existing: ["instagram.com", "instagr.am"]
            ).isEmpty
        )
    }

    func testUnknownDomainDoesNotInventSiblings() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domainsToPersist(
                adding: "example.com",
                existing: []
            ),
            ["example.com"]
        )
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.macBundleIds(matchingDomains: ["example.com"]).isEmpty
        )
    }

    func testPublicSuffixDoesNotMatchEveryCatalogHost() {
        XCTAssertTrue(BlockerIdentityCatalog.identities(matchingDomain: "com").isEmpty)
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.macBundleIds(matchingDomains: ["com"]).isEmpty
        )
    }

    func testLookalikeHostDoesNotMatchInstagram() {
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingDomain: "not-instagram.com").isEmpty
        )
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingDomain: "instagram.com.evil.example").isEmpty
        )
    }

    func testXMatchesTwitterSibling() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.expandedDomains(from: ["x.com"]),
            ["twitter.com", "x.com"]
        )
    }

    func testRemoveInstagramClearsOnlyThatIdentity() {
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.siblingDomains(
                matching: "instagram.com",
                existing: ["instagram.com", "instagr.am", "youtube.com"]
            ),
            ["instagr.am"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domainsAfterRemoving(
                "instagram.com",
                from: ["instagram.com", "instagr.am", "youtube.com"]
            ),
            ["youtube.com"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domainsAfterRemoving(
                "example.com",
                from: ["example.com", "other.com"]
            ),
            ["other.com"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domainsAfterRemoving(
                "   ",
                from: ["example.com"]
            ),
            ["example.com"]
        )
    }

    func testInvalidDomainPersistsNothing() {
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.domainsToPersist(adding: "   ", existing: []).isEmpty
        )
    }

    func testInstagramDisplayNameExpandsToSiblings() {
        XCTAssertEqual(
            BlockerIdentityCatalog.identities(matchingDisplayName: "Instagram").map(\.id),
            ["instagram"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingDisplayNames: ["Instagram"]),
            ["instagram.com", "instagr.am"]
        )
    }

    func testTwitterDisplayNameAliasesToX() {
        XCTAssertEqual(
            BlockerIdentityCatalog.identities(matchingDisplayName: "Twitter").map(\.id),
            ["x"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingDisplayNames: ["Twitter"]),
            ["twitter.com", "x.com"]
        )
        XCTAssertEqual(
            BlockerIdentityExpansionPlanner.domains(matchingDisplayNames: ["X"]),
            ["twitter.com", "x.com"]
        )
    }

    func testUnknownDisplayNamePersistsNothing() {
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingDisplayName: "NotACatalogApp").isEmpty
        )
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.domains(matchingDisplayNames: ["NotACatalogApp"]).isEmpty
        )
        XCTAssertTrue(
            BlockerIdentityCatalog.identities(matchingDisplayName: "   ").isEmpty
        )
        XCTAssertTrue(
            BlockerIdentityExpansionPlanner.domains(matchingDisplayNames: ["   ", ""]).isEmpty
        )
    }
}
