import XCTest
@testable import ReFocus

final class MacFilterSetupPolicyPlannerTests: XCTestCase {
    func testLiveScheduleKeepsHostAndDropFlag() {
        let write = MacFilterSetupPolicyPlanner.persist(
            setupDomains: ["youtube.com"],
            compiledLive: ["instagram.com", "youtube.com"],
            liveShouldBlock: true
        )
        XCTAssertTrue(write.blockingIsActive)
        XCTAssertTrue(write.domains.contains("instagram.com"))
        XCTAssertTrue(write.domains.contains("youtube.com"))
    }

    func testSetupDoesNotDropAScheduleOnlyHost() {
        let write = MacFilterSetupPolicyPlanner.persist(
            setupDomains: ["youtube.com"],
            compiledLive: ["tiktok.com"],
            liveShouldBlock: true
        )
        XCTAssertTrue(write.domains.contains("tiktok.com"))
        XCTAssertTrue(write.blockingIsActive)
    }

    func testIdleSetupDoesNotClaimDrops() {
        let write = MacFilterSetupPolicyPlanner.persist(
            setupDomains: ["youtube.com"],
            compiledLive: [],
            liveShouldBlock: false
        )
        XCTAssertFalse(write.blockingIsActive)
        XCTAssertEqual(write.domains, ["youtube.com"])
    }
}
