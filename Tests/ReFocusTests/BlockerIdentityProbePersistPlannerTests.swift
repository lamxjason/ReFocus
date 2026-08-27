import XCTest
@testable import ReFocus

final class BlockerIdentityProbePersistPlannerTests: XCTestCase {
    func testSaveGatedEditorMustNotPersistFromProbe() {
        XCTAssertFalse(
            TokenIdentityProbePersistPlanner.mayPersistGlobalIdentities(
                contextAlreadyCommitted: false
            )
        )
    }

    func testImmediateCommitSurfaceMayPersistFromProbe() {
        XCTAssertTrue(
            TokenIdentityProbePersistPlanner.mayPersistGlobalIdentities(
                contextAlreadyCommitted: true
            )
        )
    }

    func testOpenPickerStagesInstagramCatalogHostsWithoutPersisting() {
        XCTAssertFalse(
            TokenIdentityProbePersistPlanner.mayPersistGlobalIdentities(
                contextAlreadyCommitted: false
            )
        )
        XCTAssertEqual(
            TokenIdentityProbePersistPlanner.stagedCatalogHosts(tokenLabels: ["Instagram"]),
            ["instagram.com", "instagr.am"]
        )
    }

    func testUnknownLabelStagesNothing() {
        XCTAssertTrue(
            TokenIdentityProbePersistPlanner.stagedCatalogHosts(tokenLabels: ["Notes"]).isEmpty
        )
    }

    func testCancelKeepsAlreadySavedInstagramHost() {
        XCTAssertEqual(
            TokenIdentityProbePersistPlanner.hostsToDiscardAfterCancel(
                stagedHosts: ["instagram.com", "instagr.am"],
                savedHostsBeforeEdit: ["instagram.com", "instagr.am"]
            ),
            []
        )
    }

    func testCancelDiscardsOnlyUnsavedProbeHosts() {
        XCTAssertEqual(
            TokenIdentityProbePersistPlanner.hostsToDiscardAfterCancel(
                stagedHosts: ["instagram.com", "instagr.am"],
                savedHostsBeforeEdit: []
            ),
            ["instagram.com", "instagr.am"]
        )
        XCTAssertEqual(
            TokenIdentityProbePersistPlanner.hostsToDiscardAfterCancel(
                stagedHosts: ["instagram.com", "instagr.am"],
                savedHostsBeforeEdit: ["instagram.com"]
            ),
            ["instagr.am"]
        )
    }

    func testCancelRevertDropsStagedInstagramTitles() {
        let commit = TokenIdentityProbePersistPlanner.commit(
            stagedLabels: ["Instagram"],
            stagedExpectedTokenCount: 1,
            stagedSelectionIsEmpty: false,
            currentExpectedTokenCount: 0,
            currentSelectionIsEmpty: true
        )
        XCTAssertEqual(commit.labels, [])
        XCTAssertEqual(commit.expectedTokenCount, 0)
        XCTAssertTrue(commit.selectionIsEmpty)
        XCTAssertFalse(
            TokenIdentityProbePersistPlanner.mayPersistGlobalIdentities(
                contextAlreadyCommitted: false
            )
        )
    }

    func testDoneReusesMatchingStagedInstagramTitles() {
        let commit = TokenIdentityProbePersistPlanner.commit(
            stagedLabels: ["Instagram"],
            stagedExpectedTokenCount: 1,
            stagedSelectionIsEmpty: false,
            currentExpectedTokenCount: 1,
            currentSelectionIsEmpty: false
        )
        XCTAssertEqual(commit.labels, ["Instagram"])
        XCTAssertEqual(commit.expectedTokenCount, 1)
        XCTAssertFalse(commit.selectionIsEmpty)
    }

    func testMismatchedStagedTitlesBecomeUnread() {
        let commit = TokenIdentityProbePersistPlanner.commit(
            stagedLabels: ["Instagram"],
            stagedExpectedTokenCount: 1,
            stagedSelectionIsEmpty: false,
            currentExpectedTokenCount: 2,
            currentSelectionIsEmpty: false
        )
        XCTAssertEqual(commit.labels, [])
        XCTAssertEqual(commit.expectedTokenCount, 2)
        XCTAssertFalse(commit.selectionIsEmpty)
    }

    func testPickerCancelIsDiscardAndDoneIsPersist() {
        let opened = TokenIdentityProbePersistPlanner.selectionSignature(
            applicationCount: 0,
            categoryCount: 0,
            webDomainCount: 0,
            encodedSelection: "empty"
        )
        let instagram = TokenIdentityProbePersistPlanner.selectionSignature(
            applicationCount: 1,
            categoryCount: 0,
            webDomainCount: 0,
            encodedSelection: "instagram"
        )
        XCTAssertEqual(
            TokenIdentityProbePersistPlanner.dismissAction(
                openedSelectionSignature: opened,
                currentSelectionSignature: opened
            ),
            .discardUncommitted
        )
        XCTAssertEqual(
            TokenIdentityProbePersistPlanner.dismissAction(
                openedSelectionSignature: opened,
                currentSelectionSignature: instagram
            ),
            .persistCommitted
        )
    }
}
