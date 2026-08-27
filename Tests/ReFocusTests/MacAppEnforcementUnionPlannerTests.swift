import XCTest
@testable import ReFocus

final class MacAppEnforcementUnionPlannerTests: XCTestCase {
    func testScheduleOnlyDoesNotRequireGlobalList() {
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: [],
            schedule: ["com.tinyspeck.slackmacgap"]
        )
        XCTAssertEqual(compiled, ["com.tinyspeck.slackmacgap"])
        XCTAssertTrue(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: false,
                scheduleActive: true
            )
        )
    }

    func testSessionAndScheduleStack() {
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: ["com.apple.MobileSMS"],
            schedule: ["com.tinyspeck.slackmacgap"]
        )
        XCTAssertEqual(
            compiled,
            ["com.apple.MobileSMS", "com.tinyspeck.slackmacgap"]
        )
    }

    func testIdleSessionOmitsSavedList() {
        let session = MacAppEnforcementUnionPlanner.sessionTargets(
            saved: ["com.apple.Music"],
            sessionActive: false
        )
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: session,
            schedule: ["com.tinyspeck.slackmacgap"]
        )
        XCTAssertEqual(compiled, ["com.tinyspeck.slackmacgap"])
        XCTAssertFalse(compiled.contains("com.apple.Music"))
    }

    func testScheduleAppsDoNotTerminateUntilScheduleContextIsActive() {
        let compiled: Set<String> = ["com.tinyspeck.slackmacgap"]
        XCTAssertFalse(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: false,
                scheduleActive: false
            )
        )
        XCTAssertTrue(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: false,
                scheduleActive: true
            )
        )
    }

    func testSessionOnlyAppsMustLeaveWhenFocusEnds() {
        let previousSession: Set<String> = ["com.apple.MobileSMS", "com.tinyspeck.slackmacgap"]
        let schedule: Set<String> = ["com.tinyspeck.slackmacgap"]
        XCTAssertEqual(
            MacAppEnforcementUnionPlanner.leftoverSessionApps(
                previousSession: previousSession,
                schedule: schedule,
                remaining: previousSession.union(schedule)
            ),
            ["com.apple.MobileSMS"]
        )
        XCTAssertFalse(
            MacAppEnforcementUnionPlanner.sessionContributionRemoved(
                previousSession: previousSession,
                schedule: schedule,
                remaining: previousSession.union(schedule)
            )
        )
        XCTAssertTrue(
            MacAppEnforcementUnionPlanner.sessionContributionRemoved(
                previousSession: previousSession,
                schedule: schedule,
                remaining: schedule
            )
        )
    }

    func testNonTimerAppsTerminateWithoutSessionOrSchedule() {
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: [],
            schedule: [],
            nonTimer: ["com.apple.Music"]
        )
        XCTAssertEqual(compiled, ["com.apple.Music"])
        XCTAssertTrue(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: false,
                scheduleActive: false,
                nonTimerActive: true
            )
        )
        XCTAssertFalse(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: false,
                scheduleActive: false,
                nonTimerActive: false
            )
        )
    }

    func testScheduleTerminatorDoesNotCoverMissingGuardApps() {
        XCTAssertFalse(
            MacAppEnforcementUnionPlanner.savedAppsAreEnforcing(
                saved: ["com.apple.Music"],
                enforcing: ["com.tinyspeck.slackmacgap"]
            )
        )
        XCTAssertTrue(
            MacAppEnforcementUnionPlanner.savedAppsAreEnforcing(
                saved: ["com.apple.Music"],
                enforcing: ["com.apple.Music", "com.tinyspeck.slackmacgap"]
            )
        )
    }

    func testIdentityAppsStackWithSavedAndSchedule() {
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: ["com.apple.MobileSMS"],
            schedule: ["com.tinyspeck.slackmacgap"],
            identity: ["com.burbn.instagram"]
        )
        XCTAssertEqual(
            compiled,
            ["com.apple.MobileSMS", "com.burbn.instagram", "com.tinyspeck.slackmacgap"]
        )
    }

    func testSyncedInstagramDomainMapsToIdentityAppAndGatesTerminate() {
        let identity = BlockerIdentityExpansionPlanner.macBundleIds(
            matchingDomains: ["instagram.com"]
        )
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: [],
            schedule: [],
            identity: identity
        )
        XCTAssertEqual(compiled, ["com.burbn.instagram"])
        XCTAssertTrue(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: true,
                scheduleActive: false
            )
        )
        XCTAssertFalse(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: compiled,
                sessionActive: false,
                scheduleActive: false
            )
        )
    }

    func testEmptyCompiledDoesNotTerminate() {
        XCTAssertFalse(
            MacAppEnforcementUnionPlanner.shouldTerminate(
                compiled: [],
                sessionActive: true,
                scheduleActive: true
            )
        )
    }

    func testNormalizedDropsBlanksAndDupes() {
        XCTAssertEqual(
            MacAppEnforcementUnionPlanner.normalized([
                " com.apple.Music ",
                "com.apple.Music",
                "",
                "com.apple.MobileSMS"
            ]),
            ["com.apple.Music", "com.apple.MobileSMS"]
        )
    }
}
