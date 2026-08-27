import Foundation

/// Live Screen Time label probe may write global WebsiteSync hosts only
/// when this picker context is already committed.
///
/// Apps setup and first-run persist the `FamilyActivitySelection` immediately,
/// so a later Label scrape can resolve titles after Done. Mode, Quick Block,
/// and schedule editors keep titles in local state until Save. Cancel must
/// not leave `instagram.com` on the global list.
///
/// Staging uses the same BlockerIdentity catalog — not a second block list.
/// This planner does not invent hosts. Unread titles and unknown apps still
/// attach nothing.
public struct TokenIdentityProbeCommit: Equatable, Sendable {
    public let labels: [String]
    public let expectedTokenCount: Int
    public let selectionIsEmpty: Bool

    public init(labels: [String], expectedTokenCount: Int, selectionIsEmpty: Bool) {
        self.labels = labels
        self.expectedTokenCount = expectedTokenCount
        self.selectionIsEmpty = selectionIsEmpty
    }
}

public enum TokenIdentityProbePersistPlanner {
    public static func mayPersistGlobalIdentities(contextAlreadyCommitted: Bool) -> Bool {
        contextAlreadyCommitted
    }

    /// Catalog hosts a readable probe would add if this context is saved.
    public static func stagedCatalogHosts(tokenLabels: [String]) -> Set<String> {
        BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: tokenLabels)
    }

    /// When the picker closes, reuse staged titles only if they still describe
    /// the current selection. A Cancel revert must not keep Instagram titles.
    public static func commit(
        stagedLabels: [String],
        stagedExpectedTokenCount: Int,
        stagedSelectionIsEmpty: Bool,
        currentExpectedTokenCount: Int,
        currentSelectionIsEmpty: Bool
    ) -> TokenIdentityProbeCommit {
        if currentSelectionIsEmpty || currentExpectedTokenCount == 0 {
            return TokenIdentityProbeCommit(
                labels: [],
                expectedTokenCount: currentExpectedTokenCount,
                selectionIsEmpty: true
            )
        }
        if stagedExpectedTokenCount == currentExpectedTokenCount && !stagedSelectionIsEmpty {
            return TokenIdentityProbeCommit(
                labels: stagedLabels,
                expectedTokenCount: currentExpectedTokenCount,
                selectionIsEmpty: false
            )
        }
        return TokenIdentityProbeCommit(
            labels: [],
            expectedTokenCount: currentExpectedTokenCount,
            selectionIsEmpty: false
        )
    }

    /// Cancel may drop only hosts this probe staged that were not already saved.
    public static func hostsToDiscardAfterCancel(
        stagedHosts: Set<String>,
        savedHostsBeforeEdit: Set<String>
    ) -> Set<String> {
        let staged = Set(stagedHosts.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })
        let saved = Set(savedHostsBeforeEdit.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })
        return staged.subtracting(saved)
    }

    public static func selectionSignature(
        applicationCount: Int,
        categoryCount: Int,
        webDomainCount: Int,
        encodedSelection: String
    ) -> String {
        "\(applicationCount)|\(categoryCount)|\(webDomainCount)|\(encodedSelection)"
    }

    /// Same token set as when the picker opened is Cancel (or Done with no
    /// change). A new token set is a committed pick.
    public static func dismissAction(
        openedSelectionSignature: String,
        currentSelectionSignature: String
    ) -> TokenIdentityProbeDismissAction {
        openedSelectionSignature == currentSelectionSignature
            ? .discardUncommitted
            : .persistCommitted
    }
}

public enum TokenIdentityProbeDismissAction: Equatable, Sendable {
    case persistCommitted
    case discardUncommitted
}
