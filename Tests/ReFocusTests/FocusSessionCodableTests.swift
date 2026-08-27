import XCTest
@testable import ReFocus

final class FocusSessionCodableTests: XCTestCase {
    func testEncodingUsesHardModeAndMetadataKeys() throws {
        let session = FocusSession(
            userId: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            deviceId: "device-1",
            startTime: Date(timeIntervalSince1970: 1_000),
            endTime: Date(timeIntervalSince1970: 2_000),
            plannedDurationSeconds: 1_800,
            actualDurationSeconds: 1_800,
            wasCompleted: true,
            blockedWebsiteCount: 1,
            blockedAppCount: 2,
            blockedWebsites: ["youtube.com"],
            modeName: "Deep Work",
            isHardMode: true,
            createdAt: Date(timeIntervalSince1970: 1_000)
        )

        let data = try JSONEncoder().encode(session)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(object["device_id"] as? String, "device-1")
        XCTAssertEqual(object["blocked_website_count"] as? Int, 1)
        XCTAssertEqual(object["blocked_app_count"] as? Int, 2)
        XCTAssertEqual(object["blocked_websites"] as? [String], ["youtube.com"])
        XCTAssertEqual(object["mode_name"] as? String, "Deep Work")
        XCTAssertEqual(object["is_hard_mode"] as? Bool, true)
        XCTAssertNil(object["enforcement_overall_state"])
    }

    func testEnforcementOverallStateRoundTripsAndLegacyDefaultsNil() throws {
        let session = FocusSession(
            userId: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            deviceId: "device-1",
            plannedDurationSeconds: 1_800,
            actualDurationSeconds: 1_800,
            blockedWebsiteCount: 1,
            blockedAppCount: 2,
            enforcementOverallState: .active
        )

        let data = try JSONEncoder().encode(session)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["enforcement_overall_state"] as? String, "active")

        let decoded = try JSONDecoder().decode(FocusSession.self, from: data)
        XCTAssertEqual(decoded.enforcementOverallState, .active)
    }

    func testLegacyPayloadDefaultsMissingHardModeAndMetadata() throws {
        let legacyJSON = """
        {
          "id": "22222222-2222-2222-2222-222222222222",
          "user_id": "11111111-1111-1111-1111-111111111111",
          "start_time": 1000,
          "end_time": 2000,
          "planned_duration_seconds": 1800,
          "actual_duration_seconds": 1800,
          "was_completed": true,
          "created_at": 1000
        }
        """.data(using: .utf8)!

        let session = try JSONDecoder().decode(FocusSession.self, from: legacyJSON)

        XCTAssertEqual(session.deviceId, "unknown-device")
        XCTAssertEqual(session.blockedWebsiteCount, 0)
        XCTAssertEqual(session.blockedAppCount, 0)
        XCTAssertEqual(session.blockedWebsites, [])
        XCTAssertNil(session.modeName)
        XCTAssertFalse(session.isHardMode)
    }

    func testServerReasonIsAuthoritativeForCompletion() throws {
        let earlyEnd = FocusSession(
            userId: UUID(),
            deviceId: "phone",
            plannedDurationSeconds: 1_500,
            actualDurationSeconds: 600,
            wasCompleted: true,
            completionReason: .shortcut,
            finalizedAt: Date()
        )
        let expiry = FocusSession(
            userId: UUID(),
            deviceId: "mac",
            plannedDurationSeconds: 1_500,
            actualDurationSeconds: 1_500,
            wasCompleted: false,
            completionReason: .expired,
            finalizedAt: Date()
        )

        XCTAssertFalse(earlyEnd.wasCompleted)
        XCTAssertTrue(expiry.wasCompleted)
        XCTAssertFalse(FocusSessionEndReason.watch.recordsCompletedFocus)
    }
}
