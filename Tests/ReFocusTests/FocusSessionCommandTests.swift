import Foundation
import XCTest
@testable import ReFocus

final class FocusSessionCommandTests: XCTestCase {
    func testCommandEncodesAtomicRPCKeys() throws {
        let command = FocusSessionCommand(
            commandId: UUID(uuidString: "30000000-0000-0000-0000-000000000001")!,
            kind: .extend,
            expectedSessionId: UUID(uuidString: "30000000-0000-0000-0000-000000000002")!,
            expectedVersion: 8,
            requestedExtensionSeconds: 300
        )

        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(command)) as? [String: Any]
        )

        XCTAssertNotNil(object["command_id"])
        XCTAssertNotNil(object["expected_session_id"])
        XCTAssertEqual(object["expected_version"] as? Int, 8)
        XCTAssertEqual(object["requested_extension_seconds"] as? Int, 300)
        XCTAssertNil(object["commandId"])
    }

    func testOnlyExpiredRecordsCompletedFocus() {
        XCTAssertTrue(FocusSessionEndReason.expired.recordsCompletedFocus)
        XCTAssertFalse(FocusSessionEndReason.userEnded.recordsCompletedFocus)
        XCTAssertFalse(FocusSessionEndReason.emergencyExit.recordsCompletedFocus)
    }
}
