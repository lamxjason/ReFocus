import XCTest
@testable import ReFocus

final class HowStrictPlannerTests: XCTestCase {
    func testMissingPreferenceStaysSoft() {
        XCTAssertEqual(
            HowStrictPlanner.resolvedChoice(
                savedWantsLock: nil,
                isPremium: true
            ),
            .soft
        )
    }

    func testSavedLockRequiresPremium() {
        XCTAssertEqual(
            HowStrictPlanner.resolvedChoice(
                savedWantsLock: true,
                isPremium: true
            ),
            .locked
        )
        XCTAssertEqual(
            HowStrictPlanner.resolvedChoice(
                savedWantsLock: true,
                isPremium: false
            ),
            .soft
        )
    }

    func testUnsetPreferenceIgnoresBuriedToggles() {
        XCTAssertEqual(
            HowStrictPlanner.resolvedChoice(
                savedWantsLock: nil,
                isPremium: true
            ),
            .soft
        )
        XCTAssertEqual(
            HowStrictPlanner.resolvedChoice(
                savedWantsLock: false,
                isPremium: true
            ),
            .soft
        )
    }

    func testSelectingLockedWithoutPlanDoesNotApply() {
        XCTAssertEqual(
            HowStrictPlanner.selecting(.locked, isPremium: false),
            .requiresPlan
        )
        XCTAssertEqual(
            HowStrictPlanner.selecting(.locked, isPremium: true),
            .applied(.locked)
        )
        XCTAssertEqual(
            HowStrictPlanner.selecting(.soft, isPremium: false),
            .applied(.soft)
        )
    }

    func testStartIsStrictOnlyWhenLockedIsApplied() {
        XCTAssertFalse(HowStrictPlanner.startIsStrict(.soft))
        XCTAssertTrue(HowStrictPlanner.startIsStrict(.locked))
    }

    func testScheduleLockCopyNeverClaimsProtection() {
        XCTAssertEqual(HowStrictPlanner.lockedTitle, "Locked")
        XCTAssertEqual(HowStrictPlanner.scheduleRowTitle, "Lock")
        XCTAssertEqual(
            HowStrictPlanner.scheduleRowDetail(isLocked: false),
            "Can turn off early."
        )
        XCTAssertEqual(
            HowStrictPlanner.scheduleRowDetail(isLocked: true),
            "Can't turn off while this window is on."
        )
        XCTAssertFalse(
            HowStrictPlanner.scheduleRowDetail(isLocked: true)
                .localizedCaseInsensitiveContains("protect")
        )
        XCTAssertFalse(
            HowStrictPlanner.scheduleRowDetail(isLocked: true)
                .localizedCaseInsensitiveContains("block")
        )
    }

    func testRuntimeProofDoesNotPersistLock() {
        XCTAssertTrue(
            HowStrictPlanner.shouldPersistPreferredLock(
                isRuntimeProofTest: false,
                pendingRuntimeProofTestStart: false
            )
        )
        XCTAssertFalse(
            HowStrictPlanner.shouldPersistPreferredLock(
                isRuntimeProofTest: true,
                pendingRuntimeProofTestStart: false
            )
        )
        XCTAssertFalse(
            HowStrictPlanner.shouldPersistPreferredLock(
                isRuntimeProofTest: false,
                pendingRuntimeProofTestStart: true
            )
        )
        XCTAssertEqual(HowStrictPlanner.persistValue(.locked), true)
        XCTAssertEqual(HowStrictPlanner.persistValue(.soft), false)
        XCTAssertEqual(HowStrictPlanner.savedWantsLock(object: true), true)
        XCTAssertNil(HowStrictPlanner.savedWantsLock(object: nil))
    }
}
