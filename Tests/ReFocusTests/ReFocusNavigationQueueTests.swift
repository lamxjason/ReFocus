import XCTest
@testable import ReFocus

final class ReFocusNavigationQueueTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "ReFocusNavigationQueueTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testStartSessionSurvivesUnmountedFocus() {
        ReFocusNavigationQueue.enqueue(
            tab: "focus",
            screen: "start-session",
            defaults: defaults
        )

        XCTAssertEqual(defaults.string(forKey: ReFocusNavigationQueue.pendingTabKey), "focus")
        XCTAssertEqual(defaults.string(forKey: ReFocusNavigationQueue.pendingScreenKey), "start-session")

        let request = ReFocusNavigationQueue.dequeue(from: defaults)
        XCTAssertEqual(request?.tab, "focus")
        XCTAssertEqual(request?.screen, "start-session")
        XCTAssertNil(ReFocusNavigationQueue.dequeue(from: defaults))
    }

    func testDiagnosticsAndDevicesRequestsAreQueued() {
        ReFocusNavigationQueue.enqueue(
            tab: "settings",
            screen: "protection-diagnostics",
            defaults: defaults
        )
        XCTAssertEqual(
            ReFocusNavigationQueue.dequeue(from: defaults)?.screen,
            "protection-diagnostics"
        )

        ReFocusNavigationQueue.enqueue(
            tab: "settings",
            screen: "connected-devices",
            defaults: defaults
        )
        XCTAssertEqual(
            ReFocusNavigationQueue.dequeue(from: defaults)?.screen,
            "connected-devices"
        )
    }

    func testEmptyQueueDoesNotInventARequest() {
        XCTAssertNil(ReFocusNavigationQueue.dequeue(from: defaults))
    }

    func testStartSessionAndDiagnosticsReplayAfterMount() {
        XCTAssertTrue(
            ReFocusNavigationQueue.shouldReplayAfterMount(screen: "start-session", modal: nil)
        )
        XCTAssertTrue(
            ReFocusNavigationQueue.shouldReplayAfterMount(
                screen: "protection-diagnostics",
                modal: nil
            )
        )
        XCTAssertFalse(
            ReFocusNavigationQueue.shouldReplayAfterMount(screen: "websites", modal: nil)
        )
    }

    func testScheduleListReplaysAfterUnmountedFocus() {
        XCTAssertTrue(
            ReFocusNavigationQueue.shouldReplayAfterMount(screen: "schedules", modal: nil)
        )
        XCTAssertTrue(
            ReFocusNavigationQueue.shouldReplayAfterMount(screen: "new-schedule", modal: nil)
        )
        XCTAssertFalse(
            ReFocusNavigationQueue.shouldReplayAfterMount(screen: "activity", modal: nil)
        )
    }
}
