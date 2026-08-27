import XCTest
@testable import ReFocus

final class MacNetworkFilterPolicyCachePlannerTests: XCTestCase {
    func testNewFlowDoesNotReloadDefaults() {
        XCTAssertFalse(
            MacNetworkFilterPolicyCachePlanner.shouldReloadCache(trigger: .newFlow)
        )
        XCTAssertTrue(MacNetworkFilterPolicyCachePlanner.shouldReloadCache(trigger: .start))
        XCTAssertTrue(MacNetworkFilterPolicyCachePlanner.shouldReloadCache(trigger: .darwin))
    }

    func testFingerprintUsesCanonicalNormalization() {
        let messy = MacNetworkFilterPolicyCachePlanner.fingerprint(
            domains: ["https://WWW.YouTube.com/watch?v=1", "youtube.com"],
            blockingIsActive: true
        )
        let clean = MacNetworkFilterPolicyCachePlanner.fingerprint(
            domains: ["youtube.com"],
            blockingIsActive: true
        )
        XCTAssertEqual(messy, clean)
        XCTAssertEqual(messy, "1|youtube.com")
    }

    func testInactiveFingerprintDiffers() {
        XCTAssertNotEqual(
            MacNetworkFilterPolicyCachePlanner.fingerprint(domains: ["x.com"], blockingIsActive: true),
            MacNetworkFilterPolicyCachePlanner.fingerprint(domains: ["x.com"], blockingIsActive: false)
        )
    }

    func testCountMatchRequiresSameNormalizedCount() {
        XCTAssertTrue(MacNetworkFilterPolicyCachePlanner.countsMatch(savedNormalizedCount: 3, requestedNormalizedCount: 3))
        XCTAssertFalse(MacNetworkFilterPolicyCachePlanner.countsMatch(savedNormalizedCount: 2, requestedNormalizedCount: 3))
    }

    func testDarwinNameMatchesPostedHook() {
        XCTAssertEqual(
            MacNetworkFilterPolicyCachePlanner.darwinNotificationName,
            "com.refocus.domainsUpdated"
        )
    }
}
