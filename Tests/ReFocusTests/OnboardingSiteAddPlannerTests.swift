import XCTest
@testable import ReFocus

final class OnboardingSiteAddPlannerTests: XCTestCase {
    func testEmptyCopyMatchesSitesHonesty() {
        XCTAssertEqual(OnboardingSiteAddPlanner.sitesTitle, "Sites")
        XCTAssertEqual(OnboardingSiteAddPlanner.emptyLine, "Add sites for Focus.")
        XCTAssertEqual(OnboardingSiteAddPlanner.subtitle, "Start small. Change later.")
        XCTAssertEqual(OnboardingSiteAddPlanner.fieldPrompt, "website.com")
        XCTAssertEqual(OnboardingSiteAddPlanner.addAction, "Add")
        XCTAssertFalse(OnboardingSiteAddPlanner.emptyLine.localizedCaseInsensitiveContains("block"))
    }

    func testSavedRowDoesNotClaimBlockedWithoutReceipt() {
        XCTAssertEqual(OnboardingSiteAddPlanner.rowStatus(sessionReceiptActive: false), "Saved")
        XCTAssertEqual(OnboardingSiteAddPlanner.savedDetail, "Saved here.")
        XCTAssertFalse(OnboardingSiteAddPlanner.savedDetail.localizedCaseInsensitiveContains("block"))
        XCTAssertEqual(OnboardingSiteAddPlanner.rowStatus(sessionReceiptActive: true), "Blocked now")
    }

    func testDraftNormalizesAndRejectsEmpty() {
        XCTAssertEqual(OnboardingSiteAddPlanner.draftToAdd("https://www.youtube.com/watch?v=1"), "youtube.com")
        XCTAssertEqual(OnboardingSiteAddPlanner.draftToAdd("  Instagram.com  "), "instagram.com")
        XCTAssertNil(OnboardingSiteAddPlanner.draftToAdd("   "))
        XCTAssertNil(OnboardingSiteAddPlanner.draftToAdd(""))
    }

    func testFeaturedIdentityWritesPrimaryHostNotAPack() {
        let instagram = OnboardingSiteAddPlanner.featuredIdentities.first { $0.id == "instagram" }
        XCTAssertNotNil(instagram)
        XCTAssertEqual(OnboardingSiteAddPlanner.domainToAdd(instagram!), "instagram.com")
        XCTAssertFalse(OnboardingSiteAddPlanner.isIdentitySaved(instagram!, existingDomains: []))
        XCTAssertTrue(
            OnboardingSiteAddPlanner.isIdentitySaved(
                instagram!,
                existingDomains: ["www.instagram.com"]
            )
        )
        XCTAssertFalse(
            OnboardingSiteAddPlanner.featuredIdentities.contains { $0.id == "netflix" }
        )
    }
}
