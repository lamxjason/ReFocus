import XCTest
@testable import ReFocus

final class SyncRecordVersionTests: XCTestCase {
    private let deviceID = UUID(uuidString: "AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE")!
    private let recordID = UUID(uuidString: "11111111-2222-4333-8444-555555555555")!
    private let mutationID = UUID(uuidString: "99999999-8888-4777-8666-555555555555")!

    func testMutationDescriptorKeepsOneMutationIdentity() throws {
        let mutation = SyncMutationDescriptor(
            recordID: recordID,
            mutationID: mutationID,
            baseRevision: 4,
            modifiedByDeviceID: deviceID,
            kind: .upsert
        )

        XCTAssertEqual(mutation.recordID, recordID)
        XCTAssertEqual(mutation.mutationID, mutationID)
        XCTAssertEqual(mutation.baseRevision, 4)
        XCTAssertEqual(mutation.modifiedByDeviceID, deviceID)
        XCTAssertEqual(mutation.kind, .upsert)

        let data = try JSONEncoder().encode(mutation)
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )
        XCTAssertEqual(object["mutation_id"] as? String, mutationID.uuidString)
        XCTAssertEqual(object["record_id"] as? String, recordID.uuidString)
        XCTAssertEqual(object["base_revision"] as? Int, 4)

        let decoded = try JSONDecoder().decode(SyncMutationDescriptor.self, from: data)
        XCTAssertEqual(decoded, mutation)
        XCTAssertEqual(decoded.mutationID, mutationID)
    }

    func testAcknowledgedMutationProducesOneServerResult() {
        let version = SyncRecordVersion(
            revision: 5,
            modifiedAt: Date(timeIntervalSince1970: 500),
            modifiedByDeviceID: deviceID,
            deletedAt: nil
        )

        XCTAssertEqual(
            SyncMergeResolver.decision(
                localBaseRevision: 4,
                pendingMutationID: mutationID,
                acknowledgedMutationID: mutationID,
                remote: version
            ),
            .acknowledgeLocal
        )
    }

    func testNewerServerRevisionIsAcceptedWithoutPendingIntent() {
        let version = SyncRecordVersion(
            revision: 8,
            modifiedAt: Date(timeIntervalSince1970: 800),
            modifiedByDeviceID: deviceID,
            deletedAt: nil
        )

        XCTAssertEqual(
            SyncMergeResolver.decision(
                localBaseRevision: 5,
                pendingMutationID: nil,
                acknowledgedMutationID: nil,
                remote: version
            ),
            .acceptRemote
        )
    }

    func testStaleClientIntentRetriesAgainstNewRevision() {
        let version = SyncRecordVersion(
            revision: 9,
            modifiedAt: Date(timeIntervalSince1970: 900),
            modifiedByDeviceID: deviceID,
            deletedAt: nil
        )

        XCTAssertEqual(
            SyncMergeResolver.decision(
                localBaseRevision: 6,
                pendingMutationID: mutationID,
                acknowledgedMutationID: nil,
                remote: version
            ),
            .retainLocalAndRetry
        )
    }

    func testRebaseUsesAuthoritativeRevisionAndNewMutationIdentity() {
        let mutation = SyncMutationDescriptor(
            recordID: recordID,
            mutationID: mutationID,
            baseRevision: 2,
            modifiedByDeviceID: deviceID,
            kind: .upsert
        )
        let replacementID = UUID(uuidString: "12345678-1234-4234-8234-123456789ABC")!

        let rebased = mutation.rebased(on: 7, mutationID: replacementID)

        XCTAssertEqual(rebased.recordID, recordID)
        XCTAssertEqual(rebased.baseRevision, 7)
        XCTAssertEqual(rebased.mutationID, replacementID)
        XCTAssertNotEqual(rebased.mutationID, mutation.mutationID)
    }

    func testRemoteTombstoneWinsOverStalePendingUpdate() {
        let tombstone = SyncRecordVersion(
            revision: 10,
            modifiedAt: Date(timeIntervalSince1970: 1_000),
            modifiedByDeviceID: deviceID,
            deletedAt: Date(timeIntervalSince1970: 999)
        )

        XCTAssertEqual(
            SyncMergeResolver.decision(
                localBaseRevision: 7,
                pendingMutationID: mutationID,
                acknowledgedMutationID: nil,
                remote: tombstone
            ),
            .acceptRemote
        )
    }

    func testVersionDatabaseKeysRoundTrip() throws {
        let version = SyncRecordVersion(
            revision: 12,
            modifiedAt: Date(timeIntervalSince1970: 1_200),
            modifiedByDeviceID: deviceID,
            deletedAt: Date(timeIntervalSince1970: 1_199)
        )

        let data = try JSONEncoder().encode(version)
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        XCTAssertEqual(object["revision"] as? Int, 12)
        XCTAssertNotNil(object["modified_at"])
        XCTAssertEqual(object["modified_by_device_id"] as? String, deviceID.uuidString)
        XCTAssertNotNil(object["deleted_at"])
    }
}
