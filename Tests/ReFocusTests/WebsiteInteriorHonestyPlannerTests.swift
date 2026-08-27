import XCTest
@testable import ReFocus

final class WebsiteInteriorHonestyPlannerTests: XCTestCase {
    func testEmptyAsksToAdd() {
        let surface = WebsiteInteriorHonestyPlanner.surface(
            hasSites: false,
            isSimulator: false,
            isMac: false,
            safariEnabled: false,
            macFilterEnabled: false,
            macNeedsSignedBuild: false,
            sessionReceiptActive: false
        )
        XCTAssertEqual(surface, .empty)
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.subtitle(surface), "Add sites for Focus.")
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.rowStatus(surface), "Add")
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.title, "Sites")
    }

    func testSavedDoesNotClaimBlocked() {
        let surface = WebsiteInteriorHonestyPlanner.surface(
            hasSites: true,
            isSimulator: false,
            isMac: false,
            safariEnabled: true,
            macFilterEnabled: true,
            macNeedsSignedBuild: false,
            sessionReceiptActive: false
        )
        XCTAssertEqual(surface, .saved)
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.rowStatus(surface), "Saved")
        XCTAssertFalse(WebsiteInteriorHonestyPlanner.subtitle(surface).localizedCaseInsensitiveContains("block"))
    }

    func testSimulatorNeverClaimsBlocked() {
        let surface = WebsiteInteriorHonestyPlanner.surface(
            hasSites: true,
            isSimulator: true,
            isMac: false,
            safariEnabled: false,
            macFilterEnabled: false,
            macNeedsSignedBuild: false,
            sessionReceiptActive: true
        )
        XCTAssertEqual(surface, .simulator)
        let idle = WebsiteInteriorHonestyPlanner.surface(
            hasSites: true,
            isSimulator: true,
            isMac: false,
            safariEnabled: false,
            macFilterEnabled: false,
            macNeedsSignedBuild: false,
            sessionReceiptActive: false
        )
        XCTAssertEqual(idle, .simulator)
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.rowStatus(idle), "Saved")
        XCTAssertTrue(WebsiteInteriorHonestyPlanner.subtitle(idle).contains("Chrome"))
    }

    func testBlockedNowRequiresReceipt() {
        let surface = WebsiteInteriorHonestyPlanner.surface(
            hasSites: true,
            isSimulator: false,
            isMac: false,
            safariEnabled: true,
            macFilterEnabled: true,
            macNeedsSignedBuild: false,
            sessionReceiptActive: true
        )
        XCTAssertEqual(surface, .blockedNow)
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.rowStatus(surface), "Blocked now")
    }

    func testMacUnsignedIsHonest() {
        let surface = WebsiteInteriorHonestyPlanner.surface(
            hasSites: true,
            isSimulator: false,
            isMac: true,
            safariEnabled: true,
            macFilterEnabled: false,
            macNeedsSignedBuild: true,
            sessionReceiptActive: false
        )
        XCTAssertEqual(surface, .macUnsigned)
        XCTAssertEqual(WebsiteInteriorHonestyPlanner.rowStatus(surface), "Saved")
        XCTAssertTrue(WebsiteInteriorHonestyPlanner.subtitle(surface).contains("signed"))
    }
}
