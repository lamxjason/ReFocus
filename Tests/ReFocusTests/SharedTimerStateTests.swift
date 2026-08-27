import Foundation
import XCTest
@testable import ReFocus

final class SharedTimerStateTests: XCTestCase {
    private let timerID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    private let userID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
    private let sessionID = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!
    private let commandID = UUID(uuidString: "00000000-0000-0000-0000-000000000004")!
    private let start = Date(timeIntervalSince1970: 1_721_391_600)

    func testLegacyTimerPayloadDefaultsToSoftVersionZero() throws {
        let payload: [String: Any] = [
            "id": timerID.uuidString,
            "user_id": userID.uuidString,
            "is_active": true,
            "start_time": "2024-07-19T12:00:00Z",
            "end_time": "2024-07-19T12:25:00Z",
            "planned_duration_seconds": 1_500,
            "active_session_id": sessionID.uuidString,
            "active_website_domains": ["example.com"],
            "last_modified_by": "legacy-iphone",
            "last_modified_at": "2024-07-19T12:00:00Z",
        ]

        let data = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let state = try decoder.decode(SharedTimerState.self, from: data)

        XCTAssertEqual(state.stateVersion, 0)
        XCTAssertEqual(state.protectionLevel, .soft)
        XCTAssertNil(state.minimumExitAt)
        XCTAssertNil(state.lastCommandId)
        XCTAssertEqual(state.originDeviceId, "legacy-iphone")
    }

    func testStrictSessionRoundTripsMinimumExitAndCommandId() throws {
        let state = SharedTimerState(
            id: timerID,
            userId: userID,
            isActive: true,
            startTime: start,
            endTime: start.addingTimeInterval(1_500),
            plannedDurationSeconds: 1_500,
            activeSessionId: sessionID,
            activeWebsiteDomains: ["example.com"],
            lastModifiedBy: "iphone",
            lastModifiedAt: start,
            stateVersion: 7,
            protectionLevel: .strict,
            minimumExitAt: start.addingTimeInterval(300),
            lastCommandId: commandID,
            originDeviceId: "iphone"
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let decoded = try decoder.decode(SharedTimerState.self, from: encoder.encode(state))

        XCTAssertEqual(decoded, state)
        XCTAssertEqual(decoded.protectionLevel, .strict)
        XCTAssertEqual(decoded.minimumExitAt, start.addingTimeInterval(300))
        XCTAssertEqual(decoded.lastCommandId, commandID)
        XCTAssertEqual(decoded.stateVersion, 7)
    }

    func testDeactivateClearsStrictSessionMetadata() {
        var state = SharedTimerState(
            id: timerID,
            userId: userID,
            isActive: true,
            startTime: start,
            endTime: start.addingTimeInterval(1_500),
            plannedDurationSeconds: 1_500,
            activeSessionId: sessionID,
            lastModifiedBy: "iphone",
            lastModifiedAt: start,
            stateVersion: 7,
            protectionLevel: .strict,
            minimumExitAt: start.addingTimeInterval(300),
            lastCommandId: commandID,
            originDeviceId: "iphone"
        )

        state.deactivate(deviceId: "mac")

        XCTAssertEqual(state.protectionLevel, .soft)
        XCTAssertNil(state.minimumExitAt)
        XCTAssertEqual(state.stateVersion, 8)
    }
}
