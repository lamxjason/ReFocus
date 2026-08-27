import XCTest
@testable import ReFocus

final class MacWebsiteLiveFilterPlannerTests: XCTestCase {
    func testLiveHostsMustEnableTheSystemFilter() {
        XCTAssertTrue(
            MacWebsiteLiveFilterPlanner.mustEnableSystemFilter(
                compiledHosts: ["instagram.com"],
                shouldBlock: true
            )
        )
    }

    func testIdleOrEmptyHostsDoNotEnable() {
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.mustEnableSystemFilter(
                compiledHosts: ["instagram.com"],
                shouldBlock: false
            )
        )
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.mustEnableSystemFilter(
                compiledHosts: [],
                shouldBlock: true
            )
        )
    }

    func testUnsignedOrUnentitledBuildsMustNotPrompt() {
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.mayAttemptEnable(
                hasRequiredEntitlements: false,
                needsSignedBuild: false
            )
        )
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.mayAttemptEnable(
                hasRequiredEntitlements: true,
                needsSignedBuild: true
            )
        )
        XCTAssertTrue(
            MacWebsiteLiveFilterPlanner.mayAttemptEnable(
                hasRequiredEntitlements: true,
                needsSignedBuild: false
            )
        )
    }

    func testFilterOffIsTheOnlyRetryableRefusal() {
        XCTAssertTrue(
            MacWebsiteLiveFilterPlanner.shouldAttemptEnableBeforeRefusal(
                refusalIsFilterOff: true
            )
        )
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.shouldAttemptEnableBeforeRefusal(
                refusalIsFilterOff: false
            )
        )
    }

    func testLiveScheduleHostChangeMustEnable() {
        XCTAssertTrue(
            MacWebsiteLiveFilterPlanner.hostChangeMustEnableSystemFilter(
                compiledHosts: ["instagram.com"],
                shouldBlock: true,
                sessionReceiptWillEnable: false
            )
        )
    }

    func testSessionReceiptHostChangeDoesNotDoubleEnable() {
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.hostChangeMustEnableSystemFilter(
                compiledHosts: ["instagram.com"],
                shouldBlock: true,
                sessionReceiptWillEnable: true
            )
        )
    }

    func testIdleHostChangeOnlyStages() {
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.hostChangeMustEnableSystemFilter(
                compiledHosts: ["instagram.com"],
                shouldBlock: false,
                sessionReceiptWillEnable: false
            )
        )
        XCTAssertFalse(
            MacWebsiteLiveFilterPlanner.hostChangeMustEnableSystemFilter(
                compiledHosts: [],
                shouldBlock: true,
                sessionReceiptWillEnable: false
            )
        )
    }
}
