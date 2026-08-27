import XCTest
@testable import ReFocus

final class UserSettingsMutationPayloadPlannerTests: XCTestCase {
    private let month = Date(timeIntervalSince1970: 1_787_000_000)

    private func snapshot(
        strict: Bool = false,
        commitment: Int = 5,
        exits: Int = 0,
        goal: Double = 10
    ) -> UserSettingsPreferenceSnapshot {
        UserSettingsPreferenceSnapshot(
            isStrictModeEnabled: strict,
            minimumCommitmentMinutes: commitment,
            exitsUsedThisMonth: exits,
            monthStartDate: month,
            weeklyGoalHours: goal
        )
    }

    func testFirstInsertSendsEveryPreference() {
        let patch = UserSettingsMutationPayloadPlanner.patch(
            from: nil,
            to: snapshot(strict: true, commitment: 10, exits: 1, goal: 8)
        )
        XCTAssertEqual(patch.presentKeyCount, 5)
        XCTAssertEqual(patch.isStrictModeEnabled, true)
        XCTAssertEqual(patch.minimumCommitmentMinutes, 10)
        XCTAssertEqual(patch.exitsUsedThisMonth, 1)
        XCTAssertEqual(patch.weeklyGoalHours, 8)
    }

    func testReconnectReplayUsesPreEditBaseNotCurrentServer() {
        let preEdit = snapshot(strict: false, goal: 10)
        let localPending = snapshot(strict: false, goal: 12)
        let currentServer = snapshot(strict: true, goal: 10)

        let replay = UserSettingsMutationPayloadPlanner.patch(
            from: preEdit,
            to: localPending
        )
        XCTAssertEqual(replay.presentKeyCount, 1)
        XCTAssertEqual(replay.weeklyGoalHours, 12)
        XCTAssertNil(replay.isStrictModeEnabled)

        let clobber = UserSettingsMutationPayloadPlanner.patch(
            from: currentServer,
            to: localPending
        )
        XCTAssertEqual(clobber.isStrictModeEnabled, false)
    }

    func testWeeklyGoalEditOmitsUnchangedStrictModeAndExits() {
        let patch = UserSettingsMutationPayloadPlanner.patch(
            from: snapshot(strict: true, exits: 2, goal: 10),
            to: snapshot(strict: true, exits: 2, goal: 12)
        )
        XCTAssertEqual(patch.presentKeyCount, 1)
        XCTAssertNil(patch.isStrictModeEnabled)
        XCTAssertNil(patch.exitsUsedThisMonth)
        XCTAssertEqual(patch.weeklyGoalHours, 12)
    }

    func testUnchangedSettingsEncodeNoPreferenceKeys() throws {
        let patch = UserSettingsMutationPayloadPlanner.patch(
            from: snapshot(),
            to: snapshot()
        )
        XCTAssertEqual(patch.presentKeyCount, 0)
        let data = try JSONEncoder().encode(patch)
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(object?.isEmpty, true)
    }
}
