import Foundation
import XCTest
@testable import ReFocus

final class RealtimeJSONDecoderTests: XCTestCase {
    private let timerID = UUID(uuidString: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee")!
    private let userID = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!

    func testPlainDecoderCannotReadPostgresTimerTimestamp() {
        let data = timerPayload(lastModifiedAt: "2026-08-17T16:05:00.123456+00:00")
        XCTAssertThrowsError(try JSONDecoder().decode(SharedTimerState.self, from: data))
    }

    func testRealtimeDecoderReadsFractionalPostgresTimer() throws {
        let data = timerPayload(lastModifiedAt: "2026-08-17T16:05:00.123456+00:00")
        let state = try RealtimeJSONDecoder.decoder.decode(SharedTimerState.self, from: data)
        XCTAssertEqual(state.id, timerID)
        XCTAssertTrue(state.isActive)
        XCTAssertEqual(state.startTime?.timeIntervalSince1970 ?? 0, 1_786_982_700, accuracy: 1)
        XCTAssertEqual(state.lastModifiedAt.timeIntervalSince1970, 1_786_982_700.123, accuracy: 0.001)
    }

    func testRealtimeDecoderReadsZuluAndOffsetTimestamps() throws {
        let zulu = try RealtimeJSONDecoder.decoder.decode(
            SharedTimerState.self,
            from: timerPayload(lastModifiedAt: "2026-08-17T16:05:00Z")
        )
        let offset = try RealtimeJSONDecoder.decoder.decode(
            SharedTimerState.self,
            from: timerPayload(lastModifiedAt: "2026-08-17T16:05:00+00:00")
        )
        XCTAssertEqual(zulu.lastModifiedAt.timeIntervalSince1970, 1_786_982_700, accuracy: 1)
        XCTAssertEqual(offset.lastModifiedAt.timeIntervalSince1970, 1_786_982_700, accuracy: 1)
    }

    func testRealtimeDecoderReadsWebsiteTombstoneUpdate() throws {
        let json = """
        {
          "id": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
          "user_id": "11111111-2222-3333-4444-555555555555",
          "domain": "reddit.com",
          "created_at": "2026-08-17T15:00:00+00:00",
          "revision": 4,
          "modified_at": "2026-08-17T16:05:00.5Z",
          "deleted_at": "2026-08-17T16:05:00.5Z"
        }
        """.data(using: .utf8)!

        XCTAssertThrowsError(try JSONDecoder().decode(BlockedWebsite.self, from: json))
        let website = try RealtimeJSONDecoder.decoder.decode(BlockedWebsite.self, from: json)
        XCTAssertEqual(website.domain, "reddit.com")
        XCTAssertNotNil(website.deletedAt)
        XCTAssertEqual(website.createdAt.timeIntervalSince1970, 1_786_978_800, accuracy: 1)
    }

    func testRealtimeDecoderStillAcceptsNumericDates() throws {
        let json = """
        {
          "id": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
          "user_id": "11111111-2222-3333-4444-555555555555",
          "is_active": false,
          "last_modified_by": "mac",
          "last_modified_at": 1786982700,
          "origin_device_id": "mac"
        }
        """.data(using: .utf8)!
        let state = try RealtimeJSONDecoder.decoder.decode(SharedTimerState.self, from: json)
        XCTAssertEqual(state.lastModifiedAt.timeIntervalSince1970, 1_786_982_700, accuracy: 0.5)
    }

    private func timerPayload(lastModifiedAt: String) -> Data {
        """
        {
          "id": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
          "user_id": "11111111-2222-3333-4444-555555555555",
          "is_active": true,
          "start_time": "2026-08-17T16:05:00+00:00",
          "end_time": "2026-08-17T16:30:00+00:00",
          "planned_duration_seconds": 1500,
          "last_modified_by": "mac",
          "last_modified_at": "\(lastModifiedAt)",
          "state_version": 3,
          "origin_device_id": "mac"
        }
        """.data(using: .utf8)!
    }
}
