import XCTest
@testable import ReFocus

final class PreferredFocusDurationPlannerTests: XCTestCase {
    func testMissingOrInvalidValuesFallBackToTwentyFiveMinutes() {
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: nil), 25 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: 0), 25 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: 60), 25 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: 25 * 60 * 60), 25 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: .nan), 25 * 60)
    }

    func testValidSavedDurationIsRestored() {
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: 50 * 60), 50 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: 5 * 60), 5 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.resolved(savedSeconds: 8 * 3600), 8 * 3600)
    }

    func testRuntimeProofDoesNotPersistPreferredDuration() {
        XCTAssertFalse(
            PreferredFocusDurationPlanner.shouldPersistPreferredDuration(
                isRuntimeProofTest: true,
                pendingRuntimeProofTestStart: false
            )
        )
        XCTAssertFalse(
            PreferredFocusDurationPlanner.shouldPersistPreferredDuration(
                isRuntimeProofTest: false,
                pendingRuntimeProofTestStart: true
            )
        )
        XCTAssertTrue(
            PreferredFocusDurationPlanner.shouldPersistPreferredDuration(
                isRuntimeProofTest: false,
                pendingRuntimeProofTestStart: false
            )
        )
    }

    func testDefaultAndCommonSavedDurationsResolveOnLivePlanner() {
        XCTAssertEqual(PreferredFocusDurationPlanner.defaultSeconds, 25 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.minimumSeconds, 5 * 60)
        XCTAssertEqual(PreferredFocusDurationPlanner.maximumSeconds, 24 * 60 * 60)
        XCTAssertEqual(
            PreferredFocusDurationPlanner.resolved(savedSeconds: 25 * 60),
            PreferredFocusDurationPlanner.defaultSeconds
        )
        XCTAssertEqual(
            PreferredFocusDurationPlanner.resolved(savedSeconds: 45 * 60),
            45 * 60
        )
        XCTAssertEqual(
            PreferredFocusDurationPlanner.durationChoiceTitle(
                seconds: PreferredFocusDurationPlanner.defaultSeconds
            ),
            "25 min"
        )
    }

    func testDurationChoiceTitleIsOneLine() {
        XCTAssertEqual(
            PreferredFocusDurationPlanner.durationChoiceTitle(seconds: 25 * 60),
            "25 min"
        )
        XCTAssertEqual(
            PreferredFocusDurationPlanner.durationChoiceTitle(seconds: 45 * 60),
            "45 min"
        )
        XCTAssertEqual(
            PreferredFocusDurationPlanner.durationChoiceTitle(seconds: 65 * 60),
            "65 min"
        )
    }

    func testSharedStorageKeyMatchesIPhoneAndMenuBar() {
        XCTAssertEqual(
            PreferredFocusDurationPlanner.storageKey,
            "focus.preferredDurationSeconds"
        )
    }
}
