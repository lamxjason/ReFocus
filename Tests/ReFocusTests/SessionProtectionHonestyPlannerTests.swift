import XCTest
@testable import ReFocus

final class SessionProtectionHonestyPlannerTests: XCTestCase {
    func testSelectedTargetsWithoutReceiptAreFocusedNotProtected() {
        let session = SessionProtectionHonestyPlanner.SessionInput(
            duration: 240,
            blockedAppCount: 5,
            blockedWebsiteCount: 2,
            enforcementOverallState: nil
        )

        XCTAssertFalse(SessionProtectionHonestyPlanner.countsAsProtected(session))
        XCTAssertEqual(SessionProtectionHonestyPlanner.protectedDuration(in: [session]), 0)
        XCTAssertEqual(SessionProtectionHonestyPlanner.focusedDuration(in: [session]), 240)
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.weeklyTimeLabel(protectedDuration: 0),
            "Focused time"
        )
    }

    func testActiveReceiptWithTargetsCountsAsProtected() {
        let session = SessionProtectionHonestyPlanner.SessionInput(
            duration: 1800,
            blockedAppCount: 2,
            blockedWebsiteCount: 0,
            enforcementOverallState: .active
        )

        XCTAssertTrue(SessionProtectionHonestyPlanner.countsAsProtected(session))
        XCTAssertEqual(SessionProtectionHonestyPlanner.protectedDuration(in: [session]), 1800)
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.weeklyTimeLabel(protectedDuration: 1800),
            "Protected time"
        )
    }

    func testActiveReceiptWithoutTargetsIsNotProtected() {
        let session = SessionProtectionHonestyPlanner.SessionInput(
            duration: 600,
            blockedAppCount: 0,
            blockedWebsiteCount: 0,
            enforcementOverallState: .active
        )

        XCTAssertFalse(SessionProtectionHonestyPlanner.countsAsProtected(session))
    }

    func testDegradedOrFailedReceiptsStayFocused() {
        for state: EnforcementState in [.degraded, .failed, .preparing, .inactive] {
            let session = SessionProtectionHonestyPlanner.SessionInput(
                duration: 900,
                blockedAppCount: 1,
                blockedWebsiteCount: 1,
                enforcementOverallState: state
            )
            XCTAssertFalse(
                SessionProtectionHonestyPlanner.countsAsProtected(session),
                "\(state) must not count as protected"
            )
        }
    }

    func testWeeklyNarrativeRefusesProtectedWithoutReceipt() {
        let copy = SessionProtectionHonestyPlanner.weeklyNarrative(
            sessionCount: 2,
            focusedDuration: 240,
            protectedDuration: 0,
            selectedTargetCount: 5,
            deviceCount: 1,
            formattedFocused: "4m",
            formattedProtected: "0m"
        )

        XCTAssertEqual(
            copy,
            "4m focused this week. Blocking was not confirmed, so this is not protected time."
        )
        XCTAssertFalse(copy.contains("protected this week"))
    }

    func testWeeklyNarrativeUsesProtectedOnlyWhenReceiptsExist() {
        let copy = SessionProtectionHonestyPlanner.weeklyNarrative(
            sessionCount: 3,
            focusedDuration: 3600,
            protectedDuration: 1800,
            selectedTargetCount: 4,
            deviceCount: 2,
            formattedFocused: "1h",
            formattedProtected: "30m"
        )

        XCTAssertEqual(
            copy,
            "30m protected this week. ReFocus confirmed 4 apps and sites across 2 devices."
        )
    }

    func testWeeklyReportTimeLineAndWhyItMattersFollowReceipts() {
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.weeklyReportTimeLine(
                focusedDuration: 240,
                protectedDuration: 0,
                formattedFocused: "4m",
                formattedProtected: "0m"
            ),
            "Focused time: 4m"
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.weeklyReportTimeLine(
                focusedDuration: 3600,
                protectedDuration: 1800,
                formattedFocused: "1h",
                formattedProtected: "30m"
            ),
            "Protected time: 30m"
        )

        let instagramProtected = SessionProtectionHonestyPlanner.weeklyReportWhyItMatters(
            protectedDuration: 1800,
            domains: ["instagram.com"]
        )
        let instagramFocused = SessionProtectionHonestyPlanner.weeklyReportWhyItMatters(
            protectedDuration: 0,
            domains: ["instagram.com"]
        )
        XCTAssertEqual(
            instagramProtected,
            "Why it matters: Mac and iPhone show one week of confirmed protection."
        )
        XCTAssertEqual(
            instagramFocused,
            "Why it matters: Mac and iPhone show one clear week of focused time."
        )
        XCTAssertTrue(instagramProtected.contains("Mac and iPhone"))
        XCTAssertTrue(instagramFocused.contains("Mac and iPhone"))

        let exampleProtected = SessionProtectionHonestyPlanner.weeklyReportWhyItMatters(
            protectedDuration: 1800,
            domains: ["example.com"]
        )
        let emptyFocused = SessionProtectionHonestyPlanner.weeklyReportWhyItMatters(
            protectedDuration: 0,
            domains: []
        )
        XCTAssertEqual(
            exampleProtected,
            "Why it matters: this week of confirmed protection is recorded."
        )
        XCTAssertEqual(
            emptyFocused,
            "Why it matters: this week of focused time is recorded."
        )
        XCTAssertFalse(exampleProtected.contains("Mac and iPhone"))
        XCTAssertFalse(emptyFocused.contains("Mac and iPhone"))
        XCTAssertFalse(
            SessionProtectionHonestyPlanner.weeklyReportWhyItMatters(
                protectedDuration: 0
            ).contains("Mac and iPhone")
        )
    }

    func testRecordedStatePrefersMatchingSnapshotOverReceipt() {
        let sessionId = UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")!
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.recordedState(
                sessionId: sessionId,
                snapshotSessionId: sessionId,
                snapshotOverallState: .degraded,
                receiptOverallState: .active
            ),
            .degraded
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.recordedState(
                sessionId: sessionId,
                snapshotSessionId: UUID(),
                snapshotOverallState: .active,
                receiptOverallState: .failed
            ),
            .failed
        )
        XCTAssertNil(
            SessionProtectionHonestyPlanner.recordedState(
                sessionId: sessionId,
                snapshotSessionId: nil,
                snapshotOverallState: .active,
                receiptOverallState: nil
            )
        )
    }

    func testFocusSessionLegacyPayloadHasNoEnforcementState() throws {
        let legacyJSON = """
        {
          "id": "22222222-2222-2222-2222-222222222222",
          "user_id": "11111111-1111-1111-1111-111111111111",
          "start_time": 1000,
          "end_time": 2000,
          "planned_duration_seconds": 1800,
          "actual_duration_seconds": 1800,
          "was_completed": true,
          "blocked_app_count": 3,
          "blocked_website_count": 1,
          "created_at": 1000
        }
        """.data(using: .utf8)!

        let session = try JSONDecoder().decode(FocusSession.self, from: legacyJSON)
        XCTAssertNil(session.enforcementOverallState)
        XCTAssertFalse(SessionProtectionHonestyPlanner.countsAsProtected(.init(session)))
    }

    func testReviewCopyRequiresAnActiveReceipt() {
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewSectionTitle(countsAsProtected: false),
            SessionProtectionHonestyPlanner.reviewFocusedTitle
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewSectionDetail(countsAsProtected: false),
            SessionProtectionHonestyPlanner.reviewFocusedDetail
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewTargetText(
                countsAsProtected: false,
                appCount: 3,
                websiteCount: 2
            ),
            "5 selected"
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewTargetsRowTitle(countsAsProtected: false),
            SessionProtectionHonestyPlanner.reviewSelectedTargetsTitle
        )

        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewSectionTitle(countsAsProtected: true),
            SessionProtectionHonestyPlanner.reviewProtectedTitle
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewSectionDetail(countsAsProtected: true),
            SessionProtectionHonestyPlanner.reviewProtectedDetail
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewTargetText(
                countsAsProtected: true,
                appCount: 3,
                websiteCount: 2
            ),
            "5 protected"
        )
        XCTAssertEqual(
            SessionProtectionHonestyPlanner.reviewTargetText(
                countsAsProtected: true,
                appCount: 0,
                websiteCount: 0
            ),
            "No blockers"
        )
        XCTAssertFalse(
            SessionProtectionHonestyPlanner.reviewSectionTitle(countsAsProtected: false)
                .localizedCaseInsensitiveContains("protected")
        )
    }
}
