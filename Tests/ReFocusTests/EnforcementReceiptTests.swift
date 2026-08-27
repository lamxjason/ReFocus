import Foundation
import XCTest
@testable import ReFocus

final class EnforcementReceiptTests: XCTestCase {
    func testReceiptOverallStateIsDegradedWhenOnlyOneEnforcerFails() {
        let receipt = EnforcementReceipt(
            sessionId: UUID(uuidString: "20000000-0000-0000-0000-000000000001")!,
            deviceId: "iphone",
            platform: .iOS,
            websitePolicyFingerprint: "sha256:policy",
            localAppCount: 4,
            websiteCount: 3,
            appEnforcementState: .active,
            websiteEnforcementState: .failed,
            reasonCode: .safariExtensionDisabled,
            serverFreshnessAt: Date(timeIntervalSince1970: 1_721_391_600)
        )

        XCTAssertEqual(receipt.overallState, .degraded)
    }

    func testReceiptEncodesDatabaseKeys() throws {
        let receipt = EnforcementReceipt(
            sessionId: UUID(uuidString: "20000000-0000-0000-0000-000000000001")!,
            deviceId: "mac",
            platform: .macOS,
            websitePolicyFingerprint: "sha256:policy",
            localAppCount: 2,
            websiteCount: 5,
            appEnforcementState: .active,
            websiteEnforcementState: .active,
            reasonCode: .none,
            serverFreshnessAt: Date(timeIntervalSince1970: 1_721_391_600)
        )

        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(receipt)) as? [String: Any]
        )

        XCTAssertNotNil(object["session_id"])
        XCTAssertNotNil(object["device_id"])
        XCTAssertEqual(object["website_policy_fingerprint"] as? String, "sha256:policy")
        XCTAssertEqual(object["overall_state"] as? String, "active")
        XCTAssertNil(object["sessionId"])
    }

    func testUnconfiguredAppEnforcerDoesNotDegradeActiveWebsiteProtection() {
        let receipt = EnforcementReceipt(
            sessionId: UUID(uuidString: "20000000-0000-0000-0000-000000000001")!,
            deviceId: "iphone",
            platform: .iOS,
            websitePolicyFingerprint: "sha256:policy",
            localAppCount: 0,
            websiteCount: 3,
            appEnforcementState: .inactive,
            websiteEnforcementState: .active,
            reasonCode: .none,
            serverFreshnessAt: Date(timeIntervalSince1970: 1_721_391_600)
        )

        XCTAssertEqual(receipt.overallState, .active)
    }
}
