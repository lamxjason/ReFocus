import XCTest
@testable import ReFocus

final class SessionReviewPromptPlannerTests: XCTestCase {
    private let first = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    private let second = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!

    func testFirstFinalizedSessionPresentsAndRecords() {
        let decision = SessionReviewPromptPlanner.consume(
            sessionId: first,
            promptedIds: [],
            alreadyReviewed: false
        )
        XCTAssertTrue(decision.shouldPresent)
        XCTAssertEqual(decision.promptedIds, [first])
    }

    func testViewRecreationDoesNotPresentSameSession() {
        let afterFirst = SessionReviewPromptPlanner.consume(
            sessionId: first,
            promptedIds: [],
            alreadyReviewed: false
        )
        let replay = SessionReviewPromptPlanner.consume(
            sessionId: first,
            promptedIds: afterFirst.promptedIds,
            alreadyReviewed: false
        )
        XCTAssertFalse(replay.shouldPresent)
        XCTAssertEqual(replay.promptedIds, [first])
    }

    func testSavedReviewBlocksPromptEvenWithoutPromptRecord() {
        let decision = SessionReviewPromptPlanner.consume(
            sessionId: first,
            promptedIds: [],
            alreadyReviewed: true
        )
        XCTAssertFalse(decision.shouldPresent)
        XCTAssertEqual(decision.promptedIds, [first])
    }

    func testNewSessionStillPresentsAfterAnotherWasPrompted() {
        let decision = SessionReviewPromptPlanner.consume(
            sessionId: second,
            promptedIds: [first],
            alreadyReviewed: false
        )
        XCTAssertTrue(decision.shouldPresent)
        XCTAssertEqual(decision.promptedIds, [second, first])
    }

    func testHistoryEvictsOldestWhenOverLimit() {
        let oldest = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        let filled = (1..<SessionReviewPromptPlanner.historyLimit).map { index in
            UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!
        } + [oldest]
        XCTAssertEqual(filled.count, SessionReviewPromptPlanner.historyLimit)

        let decision = SessionReviewPromptPlanner.consume(
            sessionId: first,
            promptedIds: filled,
            alreadyReviewed: false
        )
        XCTAssertTrue(decision.shouldPresent)
        XCTAssertEqual(decision.promptedIds.count, SessionReviewPromptPlanner.historyLimit)
        XCTAssertEqual(decision.promptedIds.first, first)
        XCTAssertFalse(decision.promptedIds.contains(oldest))
    }

    func testRoundTripPersistedIds() throws {
        let data = try XCTUnwrap(
            SessionReviewPromptPlanner.encodePromptedIds([first, second])
        )
        XCTAssertEqual(
            SessionReviewPromptPlanner.decodePromptedIds(from: data),
            [first, second]
        )
    }

    func testDecodeStringArrayFallback() throws {
        let data = try JSONEncoder().encode([first.uuidString, second.uuidString])
        XCTAssertEqual(
            SessionReviewPromptPlanner.decodePromptedIds(from: data),
            [first, second]
        )
    }
}
