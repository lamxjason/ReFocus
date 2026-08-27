import XCTest
@testable import ReFocus

final class ShieldSubtitlePlannerTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "ShieldSubtitlePlannerTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testSessionOnlyKeepsSessionCopy() {
        let reasons = [
            ShieldSubtitlePlanner.Reason(id: "session", title: "Deep work", detail: "Focus session")
        ]
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: reasons),
            "Available after this session."
        )
    }

    func testScheduleOnlyDoesNotBlameASession() {
        let reasons = [
            ShieldSubtitlePlanner.Reason(id: "schedule-0-Work hours", title: "Work hours", detail: "Schedule")
        ]
        let copy = ShieldSubtitlePlanner.subtitle(for: reasons)
        XCTAssertEqual(copy, "Work hours")
        XCTAssertFalse(copy.localizedCaseInsensitiveContains("session"))
    }

    func testStackedReasonsJoinTitles() {
        let reasons = [
            ShieldSubtitlePlanner.Reason(id: "session", title: "Deep work", detail: "Session locked"),
            ShieldSubtitlePlanner.Reason(id: "schedule-0-Work hours", title: "Work hours", detail: "Schedule"),
            ShieldSubtitlePlanner.Reason(id: "regret", title: "Late night", detail: "Guard time")
        ]
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: reasons),
            "Deep work · Work hours · Late night"
        )
    }

    func testEmptyReasonsDoNotInventASession() {
        let copy = ShieldSubtitlePlanner.subtitle(for: [])
        XCTAssertEqual(copy, "Open ReFocus to see why.")
        XCTAssertFalse(copy.localizedCaseInsensitiveContains("session"))
    }

    func testResolverOutputFeedsTheShieldLine() {
        let live = BlockingReasonResolver.reasons(
            sessionActive: false,
            sessionName: "Deep work",
            sessionLocked: true,
            activeScheduleNames: ["Work hours"],
            regretWindowName: "Late night",
            familyLockActive: false,
            focusFilterActive: false,
            accountabilityActive: false
        )
        let payload = live.map {
            ShieldSubtitlePlanner.Reason(id: $0.id, title: $0.title, detail: $0.detail)
        }
        let copy = ShieldSubtitlePlanner.subtitle(for: payload)
        XCTAssertEqual(copy, "Work hours · Late night")
        XCTAssertFalse(copy.localizedCaseInsensitiveContains("session"))
    }

    func testPersistAndLoadRoundTrip() {
        let reasons = [
            ShieldSubtitlePlanner.Reason(id: "schedule-0-Work hours", title: "Work hours", detail: "Schedule")
        ]
        ShieldSubtitlePlanner.persist(reasons, defaults: defaults)
        XCTAssertEqual(ShieldSubtitlePlanner.load(from: defaults), reasons)
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: ShieldSubtitlePlanner.load(from: defaults)),
            "Work hours"
        )
    }

    func testEmptyPersistClearsStorage() {
        ShieldSubtitlePlanner.persist(
            [ShieldSubtitlePlanner.Reason(id: "session", title: "Deep work", detail: "Focus session")],
            defaults: defaults
        )
        ShieldSubtitlePlanner.persist([], defaults: defaults)
        XCTAssertTrue(ShieldSubtitlePlanner.load(from: defaults).isEmpty)
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: ShieldSubtitlePlanner.load(from: defaults)),
            "Open ReFocus to see why."
        )
    }

    func testSessionStartMergesWithoutWipingSchedules() {
        let existing = [
            ShieldSubtitlePlanner.Reason(id: "schedule-0-Work hours", title: "Work hours", detail: "Schedule")
        ]
        let next = ShieldSubtitlePlanner.replacingSession(
            in: existing,
            title: "Deep work",
            locked: true,
            active: true
        )
        XCTAssertEqual(next.map(\.id), ["session", "schedule-0-Work hours"])
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: next),
            "Deep work · Work hours"
        )
    }

    func testMonitorMergeKeepsSessionWhenSchedulesChange() {
        let existing = [
            ShieldSubtitlePlanner.Reason(id: "session", title: "Deep work", detail: "Focus session"),
            ShieldSubtitlePlanner.Reason(id: "schedule-0-Old", title: "Old", detail: "Schedule")
        ]
        let next = ShieldSubtitlePlanner.replacingSchedules(in: existing, names: ["Work hours"])
        XCTAssertEqual(next.map(\.id), ["session", "schedule-0-Work hours"])
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: next),
            "Deep work · Work hours"
        )
    }

    func testTimerEndRemovesSessionWithoutInventingOne() {
        let existing = [
            ShieldSubtitlePlanner.Reason(id: "session", title: "Deep work", detail: "Focus session"),
            ShieldSubtitlePlanner.Reason(id: "regret", title: "Late night", detail: "Guard time")
        ]
        let next = ShieldSubtitlePlanner.removingSession(in: existing)
        XCTAssertEqual(ShieldSubtitlePlanner.subtitle(for: next), "Late night")
        XCTAssertEqual(
            ShieldSubtitlePlanner.subtitle(for: ShieldSubtitlePlanner.removingSession(in: next)),
            "Late night"
        )
    }
}
