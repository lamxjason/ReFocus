import XCTest
@testable import ReFocus

final class WebsiteEnforcementUnionPlannerTests: XCTestCase {
    func testSessionStartKeepsScheduleOnlyHost() {
        let compiled = WebsiteEnforcementUnionPlanner.compiled(
            global: ["youtube.com"],
            session: ["twitter.com"],
            schedule: ["instagram.com"]
        )
        XCTAssertEqual(
            compiled,
            ["youtube.com", "youtu.be", "twitter.com", "x.com", "instagram.com", "instagr.am"]
        )
        XCTAssertTrue(compiled.contains("instagram.com"))
    }

    func testSessionOnlyWriteWouldHaveDroppedTheScheduleHost() {
        let sessionOnly = WebsiteEnforcementUnionPlanner.compiled(
            global: ["youtube.com"],
            session: ["twitter.com"],
            schedule: []
        )
        XCTAssertFalse(sessionOnly.contains("instagram.com"))
        let union = WebsiteEnforcementUnionPlanner.compiled(
            global: ["youtube.com"],
            session: ["twitter.com"],
            schedule: ["instagram.com"]
        )
        XCTAssertTrue(union.contains("instagram.com"))
    }

    func testNormalizeDedupesWWWAndScheme() {
        let compiled = WebsiteEnforcementUnionPlanner.compiled(
            global: ["https://www.Instagram.com/reel"],
            session: ["instagram.com"],
            schedule: []
        )
        XCTAssertEqual(compiled, ["instagram.com", "instagr.am"])
    }

    func testIdentityOnlyCompilesInstagramSiblings() {
        let compiled = WebsiteEnforcementUnionPlanner.compiled(
            global: [],
            session: [],
            schedule: [],
            identity: ["instagram.com"]
        )
        XCTAssertEqual(compiled, ["instagram.com", "instagr.am"])
        XCTAssertTrue(compiled.contains("instagram.com"))
        XCTAssertTrue(compiled.contains("instagr.am"))
    }

    func testSyncedOnlyHostCompilesAndGatesShouldBlock() {
        let compiled = WebsiteEnforcementUnionPlanner.compiled(
            global: ["instagram.com"],
            session: [],
            schedule: []
        )
        XCTAssertEqual(compiled, ["instagram.com", "instagr.am"])
        XCTAssertTrue(
            WebsiteEnforcementUnionPlanner.shouldBlock(
                compiled: compiled,
                sessionActive: true,
                nonTimerContextActive: false
            )
        )
        XCTAssertFalse(
            WebsiteEnforcementUnionPlanner.shouldBlock(
                compiled: compiled,
                sessionActive: false,
                nonTimerContextActive: false
            )
        )
    }

    func testShouldBlockRequiresALiveContextAndHosts() {
        XCTAssertFalse(
            WebsiteEnforcementUnionPlanner.shouldBlock(
                compiled: ["instagram.com"],
                sessionActive: false,
                nonTimerContextActive: false
            )
        )
        XCTAssertTrue(
            WebsiteEnforcementUnionPlanner.shouldBlock(
                compiled: ["instagram.com"],
                sessionActive: false,
                nonTimerContextActive: true
            )
        )
        XCTAssertFalse(
            WebsiteEnforcementUnionPlanner.shouldBlock(
                compiled: [],
                sessionActive: true,
                nonTimerContextActive: true
            )
        )
    }

    func testSettingsCheckDuringScheduleMustNotFlipOff() {
        let compiled = WebsiteEnforcementUnionPlanner.compiled(
            global: ["youtube.com"],
            session: [],
            schedule: ["instagram.com"]
        )
        XCTAssertTrue(
            WebsiteEnforcementUnionPlanner.shouldBlock(
                compiled: compiled,
                sessionActive: false,
                nonTimerContextActive: true
            )
        )
        XCTAssertTrue(compiled.contains("instagram.com"))
    }

    func testEmptyWriteDoesNotCountWhenSitesAreNeeded() {
        XCTAssertFalse(
            WebsiteEnforcementUnionPlanner.websiteWriteMayCount(
                needsWebsite: true,
                shouldBlock: true,
                wroteCompiledHosts: false,
                writeSucceeded: true
            )
        )
        XCTAssertTrue(
            WebsiteEnforcementUnionPlanner.websiteWriteMayCount(
                needsWebsite: true,
                shouldBlock: true,
                wroteCompiledHosts: true,
                writeSucceeded: true
            )
        )
        XCTAssertFalse(
            WebsiteEnforcementUnionPlanner.websitePipeReady(
                writeMayCount: true,
                needsWebsite: true,
                blockerEnabled: false
            )
        )
        XCTAssertTrue(
            WebsiteEnforcementUnionPlanner.websitePipeReady(
                writeMayCount: true,
                needsWebsite: true,
                blockerEnabled: true
            )
        )
    }
}
