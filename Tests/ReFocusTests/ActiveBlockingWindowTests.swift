import Foundation
import XCTest
@testable import ReFocus

final class ActiveBlockingWindowTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    /// Monday 2026-01-05 00:00 UTC
    private func date(hour: Int, minute: Int, dayOffset: Int = 0) -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 1
        components.day = 5 + dayOffset
        components.hour = hour
        components.minute = minute
        return calendar.date(from: components)!
    }

    func testWorkHoursAndLunchUnionAtOverlapKeepsBoth() {
        let work = ActiveBlockingWindow(
            id: "work",
            weekdayRawValue: 2,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )
        let lunch = ActiveBlockingWindow(
            id: "lunch",
            weekdayRawValue: 2,
            startMinutes: 12 * 60,
            endMinutes: 13 * 60
        )

        let atOverlap = ActiveBlockingWindowMatcher.active(
            in: [work, lunch],
            at: date(hour: 12, minute: 30),
            calendar: calendar
        )
        XCTAssertEqual(Set(atOverlap.map(\.id)), ["work", "lunch"])
        XCTAssertFalse(ScheduleStoreLifecycle.shouldClearStore(activeWindowCount: atOverlap.count))
    }

    func testLunchEndDoesNotDropWorkHours() {
        let work = ActiveBlockingWindow(
            id: "work",
            weekdayRawValue: 2,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )
        let lunch = ActiveBlockingWindow(
            id: "lunch",
            weekdayRawValue: 2,
            startMinutes: 12 * 60,
            endMinutes: 13 * 60
        )

        let afterLunch = ActiveBlockingWindowMatcher.active(
            in: [work, lunch],
            at: date(hour: 13, minute: 0),
            calendar: calendar
        )
        XCTAssertEqual(afterLunch.map(\.id), ["work"])
        XCTAssertFalse(ScheduleStoreLifecycle.shouldClearStore(activeWindowCount: afterLunch.count))
    }

    func testStoreClearsOnlyWhenNoWindowContainsNow() {
        let work = ActiveBlockingWindow(
            id: "work",
            weekdayRawValue: 2,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )

        let afterClose = ActiveBlockingWindowMatcher.active(
            in: [work],
            at: date(hour: 17, minute: 0),
            calendar: calendar
        )
        XCTAssertTrue(afterClose.isEmpty)
        XCTAssertTrue(ScheduleStoreLifecycle.shouldClearStore(activeWindowCount: afterClose.count))
    }

    func testWeekendDoesNotMatchWeekdayWindow() {
        let work = ActiveBlockingWindow(
            id: "work",
            weekdayRawValue: 2,
            startMinutes: 9 * 60,
            endMinutes: 17 * 60
        )
        let saturday = ActiveBlockingWindowMatcher.active(
            in: [work],
            at: date(hour: 10, minute: 0, dayOffset: 5),
            calendar: calendar
        )
        XCTAssertTrue(saturday.isEmpty)
    }

    func testOvernightGuardMatchesBothSidesOfMidnight() {
        let lateNight = ActiveBlockingWindow(
            id: "late-night",
            weekdayRawValue: nil,
            startMinutes: 23 * 60,
            endMinutes: 6 * 60
        )

        XCTAssertTrue(
            ActiveBlockingWindowMatcher.contains(
                lateNight,
                at: date(hour: 23, minute: 30),
                calendar: calendar
            )
        )
        XCTAssertTrue(
            ActiveBlockingWindowMatcher.contains(
                lateNight,
                at: date(hour: 1, minute: 0, dayOffset: 1),
                calendar: calendar
            )
        )
        XCTAssertFalse(
            ActiveBlockingWindowMatcher.contains(
                lateNight,
                at: date(hour: 6, minute: 0, dayOffset: 1),
                calendar: calendar
            )
        )
        XCTAssertFalse(
            ActiveBlockingWindowMatcher.contains(
                lateNight,
                at: date(hour: 12, minute: 0),
                calendar: calendar
            )
        )
    }

    func testOvernightSplitProducesTwoDailySegments() {
        let segments = OvernightWindowSplit.segments(startMinutes: 23 * 60, endMinutes: 6 * 60)
        XCTAssertEqual(segments.count, 2)
        XCTAssertEqual(segments[0].start, 23 * 60)
        XCTAssertEqual(segments[0].end, 24 * 60)
        XCTAssertEqual(segments[1].start, 0)
        XCTAssertEqual(segments[1].end, 6 * 60)
    }

    func testSameDayWindowDoesNotSplit() {
        let segments = OvernightWindowSplit.segments(startMinutes: 9 * 60, endMinutes: 17 * 60)
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].start, 9 * 60)
        XCTAssertEqual(segments[0].end, 17 * 60)
    }

    func testShieldAssignmentNilsEmptyKindsSoStaleTokensCannotRemain() {
        let assignment = ShieldFieldAssignment.assigningAllThree(
            applications: Set(["mail"]),
            categories: Set<String>(),
            webDomains: Set(["reddit.com"])
        )
        XCTAssertEqual(assignment.applications, ["mail"])
        XCTAssertNil(assignment.categories)
        XCTAssertEqual(assignment.webDomains, ["reddit.com"])
    }

    func testEachContextRoutesToItsOwnStore() {
        XCTAssertEqual(EnforcementStoreRouting.store(for: .timerSession), .timer)
        XCTAssertEqual(EnforcementStoreRouting.store(for: .schedule), .schedule)
        XCTAssertEqual(EnforcementStoreRouting.store(for: .regretPrevention), .regretPrevention)
        XCTAssertEqual(EnforcementStoreRouting.store(for: .familyLock), .familyLock)
        XCTAssertEqual(EnforcementStoreRouting.store(for: .focusFilter), .focusFilter)
        XCTAssertEqual(EnforcementStoreRouting.store(for: .accountability), .accountability)
        XCTAssertEqual(EnforcementStoreRouting.store(for: .hardMode), .hardMode)
        XCTAssertTrue(EnforcementStoreRouting.timerDeactivationClears(.timer))
        XCTAssertFalse(EnforcementStoreRouting.timerDeactivationClears(.schedule))
        XCTAssertFalse(EnforcementStoreRouting.timerDeactivationClears(.regretPrevention))
        XCTAssertFalse(EnforcementStoreRouting.timerDeactivationClears(.familyLock))
    }

    func testStrictActiveScheduleCannotBeEndedOrDeleted() {
        XCTAssertFalse(StrictScheduleMutation.mayEndOrDelete(isCurrentlyActive: true, isStrict: true))
        XCTAssertTrue(StrictScheduleMutation.mayEndOrDelete(isCurrentlyActive: true, isStrict: false))
        XCTAssertTrue(StrictScheduleMutation.mayEndOrDelete(isCurrentlyActive: false, isStrict: true))
    }

    func testReasonsListEveryLiveContextAndStaySilentWhenNone() {
        XCTAssertTrue(
            BlockingReasonResolver.reasons(
                sessionActive: false,
                sessionName: nil,
                sessionLocked: false,
                activeScheduleNames: [],
                regretWindowName: nil,
                familyLockActive: false,
                focusFilterActive: false,
                accountabilityActive: false
            ).isEmpty
        )

        let reasons = BlockingReasonResolver.reasons(
            sessionActive: true,
            sessionName: "Deep work",
            sessionLocked: true,
            activeScheduleNames: ["Work hours", "Lunch"],
            regretWindowName: "Late night",
            familyLockActive: true,
            focusFilterActive: true,
            accountabilityActive: false
        )
        XCTAssertEqual(reasons.map(\.title), [
            "Deep work",
            "Work hours",
            "Lunch",
            "Late night",
            "Family lock",
            "Focus Filter"
        ])
        XCTAssertEqual(reasons.first?.detail, "Session locked")
        XCTAssertFalse(reasons.contains { $0.title.localizedCaseInsensitiveContains("protected") })
    }

    func testReasonsStayEmptyWhenCallerReportsNoEnforcedContexts() {
        let reasons = BlockingReasonResolver.reasons(
            sessionActive: false,
            sessionName: "Deep work",
            sessionLocked: true,
            activeScheduleNames: [],
            regretWindowName: nil,
            familyLockActive: false,
            focusFilterActive: false,
            accountabilityActive: false
        )
        XCTAssertTrue(reasons.isEmpty)
    }

    func testRemoteStartKeepsLocalSessionId() {
        let existing = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let requested = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let decision = FocusRemoteStartPlanner.decide(
            localIsActive: true,
            localSessionId: existing,
            isStrictLocked: true
        )
        XCTAssertFalse(decision.shouldCallRemote)
        XCTAssertEqual(decision.keepSessionId, existing)
        XCTAssertTrue(decision.message.localizedCaseInsensitiveContains("locked"))
        XCTAssertEqual(
            FocusRemoteStartPlanner.adoptedSessionId(
                localIsActive: true,
                existing: existing,
                requested: requested
            ),
            existing
        )
    }

    func testIdleRemoteStartMintsANewSessionId() {
        let requested = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let decision = FocusRemoteStartPlanner.decide(
            localIsActive: false,
            localSessionId: nil,
            isStrictLocked: false
        )
        XCTAssertTrue(decision.shouldCallRemote)
        XCTAssertEqual(
            FocusRemoteStartPlanner.adoptedSessionId(
                localIsActive: false,
                existing: nil,
                requested: requested
            ),
            requested
        )
    }

    func testLocalOnlyLockIgnoresADifferentIncomingSession() {
        let local = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let incoming = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        XCTAssertFalse(
            FocusRemoteStartPlanner.shouldApplyRemoteState(
                localIsActive: true,
                localOriginIsLocalOnly: true,
                localSessionId: local,
                incomingSessionId: incoming
            )
        )
        XCTAssertTrue(
            FocusRemoteStartPlanner.shouldApplyRemoteState(
                localIsActive: true,
                localOriginIsLocalOnly: true,
                localSessionId: local,
                incomingSessionId: local
            )
        )
        XCTAssertTrue(
            FocusRemoteStartPlanner.shouldApplyRemoteState(
                localIsActive: false,
                localOriginIsLocalOnly: true,
                localSessionId: nil,
                incomingSessionId: incoming
            )
        )
    }

    func testStartAdoptsExistingActiveSessionInsteadOfReplacingIt() {
        XCTAssertTrue(FocusStartAdoption.shouldAdoptExisting(isActive: true))
        XCTAssertFalse(FocusStartAdoption.shouldAdoptExisting(isActive: false))
        XCTAssertTrue(
            FocusStartAdoption.externalStartMessage(isStrictLocked: true)
                .localizedCaseInsensitiveContains("locked")
        )
        XCTAssertFalse(
            FocusStartAdoption.externalStartMessage(isStrictLocked: false)
                .localizedCaseInsensitiveContains("locked")
        )
    }

    func testTimerAndRegretActivityNamesAreStableAndDetectable() {
        let session = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let window = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let timerName = TimerSessionBoundary.activityName(sessionId: session)
        XCTAssertTrue(TimerSessionBoundary.isTimerSessionActivity(timerName))
        XCTAssertFalse(TimerSessionBoundary.isTimerSessionActivity("schedule-other"))
        XCTAssertTrue(RegretWindowActivity.isRegretActivity(RegretWindowActivity.activityName(windowId: window, segment: 1)))
        XCTAssertFalse(RegretWindowActivity.isRegretActivity(timerName))
    }
}
