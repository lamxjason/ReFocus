import Foundation
import XCTest
@testable import ReFocus

final class ProtectionTruthTests: XCTestCase {
    private let sessionID = UUID(uuidString: "70000000-0000-0000-0000-000000000001")!
    private let now = Date(timeIntervalSince1970: 1_721_391_600)
    private let policyFingerprint = "sha256:current-policy"

    func testEmptySetupNamesTheNextActionInsteadOfClaimingReadiness() {
        let truth = ProtectionTruth.resolve(
            ProtectionTruthContext(
                sessionID: nil,
                sessionIsActive: false,
                originDeviceID: nil,
                localDeviceID: "iphone",
                localSnapshot: nil,
                receipts: [],
                devices: [
                    ProtectionDevice(id: "iphone", name: "Jason's iPhone", platformName: "iPhone"),
                ],
                websitePolicyFingerprint: "",
                hasSavedWebsites: false,
                hasSavedTargets: false,
                now: now
            )
        )

        XCTAssertEqual(truth.state, .localOnly)
        XCTAssertEqual(truth.title, "Choose what to block")
        XCTAssertEqual(truth.detail, "Add apps or sites for Focus.")
    }

    func testSyncedSessionWithoutFreshReceiptDoesNotSayProtected() {
        let staleReceipt = receipt(
            deviceID: "iphone",
            platform: .iOS,
            freshness: now.addingTimeInterval(-301)
        )

        let truth = ProtectionTruth.resolve(
            context(
                originDeviceID: "mac",
                localSnapshot: nil,
                receipts: [staleReceipt]
            )
        )

        XCTAssertEqual(truth.state, .waiting(deviceName: "Jason's iPhone"))
        XCTAssertFalse(truth.title.localizedCaseInsensitiveContains("protected"))
        XCTAssertFalse(truth.detail?.localizedCaseInsensitiveContains("protected") == true)
    }

    func testMatchingFreshReceiptsSayProtectedOnAllDevices() {
        let truth = ProtectionTruth.resolve(
            context(
                originDeviceID: "iphone",
                localSnapshot: localSnapshot(),
                receipts: [
                    receipt(deviceID: "iphone", platform: .iOS, freshness: now),
                    receipt(deviceID: "mac", platform: .macOS, freshness: now),
                ],
                devices: [
                    ProtectionDevice(id: "iphone", name: "Jason's iPhone", platformName: "iPhone"),
                    ProtectionDevice(id: "mac", name: "Studio Mac", platformName: "Mac"),
                ]
            )
        )

        XCTAssertEqual(truth.state, .allActive)
        XCTAssertEqual(truth.title, "Protected on all devices")
    }

    func testLocalSessionSaysProtectedOnThisIPhone() {
        let truth = ProtectionTruth.resolve(
            context(
                originDeviceID: "iphone",
                localSnapshot: localSnapshot(),
                receipts: []
            )
        )

        XCTAssertEqual(truth.state, .localActive(platformName: "iPhone"))
        XCTAssertEqual(truth.title, "Protected on this iPhone")
    }

    func testPolicyMismatchNamesDeviceAndRepairAction() {
        let mismatchedReceipt = receipt(
            deviceID: "mac",
            platform: .macOS,
            freshness: now,
            fingerprint: "sha256:old-policy"
        )

        let truth = ProtectionTruth.resolve(
            context(
                originDeviceID: "iphone",
                localSnapshot: localSnapshot(),
                receipts: [mismatchedReceipt],
                devices: [
                    ProtectionDevice(id: "iphone", name: "Jason's iPhone", platformName: "iPhone"),
                    ProtectionDevice(id: "mac", name: "Studio Mac", platformName: "Mac"),
                ]
            )
        )

        XCTAssertEqual(
            truth.state,
            .needsSetup(deviceName: "Studio Mac", action: .refreshWebsitePolicy)
        )
        XCTAssertTrue(truth.title.contains("Studio Mac"))
    }

    func testSavedWebsiteNeverAnnouncesActiveBlockingOutsideSession() {
        let truth = ProtectionTruth.resolve(
            ProtectionTruthContext(
                sessionID: nil,
                sessionIsActive: false,
                originDeviceID: nil,
                localDeviceID: "iphone",
                localSnapshot: nil,
                receipts: [],
                devices: [
                    ProtectionDevice(id: "iphone", name: "Jason's iPhone", platformName: "iPhone"),
                ],
                websitePolicyFingerprint: policyFingerprint,
                hasSavedWebsites: true,
                now: now
            )
        )

        XCTAssertEqual(truth.state, .localOnly)
        XCTAssertEqual(truth.title, "Saved for Focus")
        XCTAssertEqual(truth.detail, "Websites are not blocked until Focus starts.")
        XCTAssertFalse(truth.title.localizedCaseInsensitiveContains("blocking"))
        XCTAssertFalse(truth.detail?.localizedCaseInsensitiveContains("active") == true)
    }

    func testSavedAppsUseAppSpecificIdleTruth() {
        let truth = ProtectionTruth.resolve(
            ProtectionTruthContext(
                sessionID: nil,
                sessionIsActive: false,
                originDeviceID: nil,
                localDeviceID: "iphone",
                localSnapshot: nil,
                receipts: [],
                devices: [
                    ProtectionDevice(id: "iphone", name: "Jason's iPhone", platformName: "iPhone"),
                ],
                websitePolicyFingerprint: "",
                hasSavedWebsites: false,
                hasSavedTargets: true,
                now: now
            )
        )

        XCTAssertEqual(truth.title, "Saved for Focus")
        XCTAssertEqual(truth.detail, "Apps are not blocked until Focus starts.")
    }

    private func context(
        originDeviceID: String,
        localSnapshot: ProtectionLocalSnapshot?,
        receipts: [EnforcementReceipt],
        devices: [ProtectionDevice]? = nil
    ) -> ProtectionTruthContext {
        ProtectionTruthContext(
            sessionID: sessionID,
            sessionIsActive: true,
            originDeviceID: originDeviceID,
            localDeviceID: "iphone",
            localSnapshot: localSnapshot,
            receipts: receipts,
            devices: devices ?? [
                ProtectionDevice(id: "iphone", name: "Jason's iPhone", platformName: "iPhone"),
            ],
            websitePolicyFingerprint: policyFingerprint,
            hasSavedWebsites: true,
            now: now
        )
    }

    private func localSnapshot() -> ProtectionLocalSnapshot {
        ProtectionLocalSnapshot(
            sessionID: sessionID,
            websitePolicyFingerprint: policyFingerprint,
            localAppCount: 3,
            websiteCount: 2,
            appEnforcementState: .active,
            websiteEnforcementState: .active,
            reasonCode: .none,
            verifiedAt: now
        )
    }

    private func receipt(
        deviceID: String,
        platform: EnforcementPlatform,
        freshness: Date,
        fingerprint: String? = nil
    ) -> EnforcementReceipt {
        EnforcementReceipt(
            sessionId: sessionID,
            deviceId: deviceID,
            platform: platform,
            websitePolicyFingerprint: fingerprint ?? policyFingerprint,
            localAppCount: 3,
            websiteCount: 2,
            appEnforcementState: .active,
            websiteEnforcementState: .active,
            reasonCode: fingerprint == nil ? .none : .policyMismatch,
            serverFreshnessAt: freshness
        )
    }
}
