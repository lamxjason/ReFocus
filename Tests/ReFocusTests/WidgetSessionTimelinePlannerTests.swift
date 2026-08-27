import XCTest
@testable import ReFocus

final class WidgetSessionTimelinePlannerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_787_000_000)
    private let end = Date(timeIntervalSince1970: 1_787_001_500)

    func testActiveSessionAddsEndBoundaryEntry() {
        let dates = WidgetSessionTimelinePlanner.entryDates(
            now: now,
            isSessionActive: true,
            sessionEndTime: end
        )
        XCTAssertEqual(dates, [now, end])
        XCTAssertTrue(
            WidgetSessionTimelinePlanner.isActive(
                at: now,
                recordedActive: true,
                sessionEndTime: end
            )
        )
        XCTAssertFalse(
            WidgetSessionTimelinePlanner.isActive(
                at: end,
                recordedActive: true,
                sessionEndTime: end
            )
        )
    }

    func testIdleSessionHasOnlyNow() {
        let dates = WidgetSessionTimelinePlanner.entryDates(
            now: now,
            isSessionActive: false,
            sessionEndTime: end
        )
        XCTAssertEqual(dates, [now])
    }

    func testLiveActivityIdentityRoundTrip() {
        let suiteName = "LiveActivityIdentityStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertNil(LiveActivityIdentityStore.load(from: defaults))
        LiveActivityIdentityStore.persist("activity-1", defaults: defaults)
        XCTAssertEqual(LiveActivityIdentityStore.load(from: defaults), "activity-1")
        LiveActivityIdentityStore.clear(in: defaults)
        XCTAssertNil(LiveActivityIdentityStore.load(from: defaults))
    }
}
