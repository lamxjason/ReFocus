import Foundation
#if os(iOS)
import SafariServices

/// Manages the Safari Content Blocker extension
/// Updates the blockerList.json and notifies Safari to reload rules
@MainActor
final class SafariContentBlockerManager: ObservableObject {
    static let shared = SafariContentBlockerManager()

    // MARK: - Constants

    private let appGroupIdentifier = "group.com.refocus.shared"
    private let blockerListFilename = "blockerList.json"
    private let contentBlockerIdentifier = "Zero.Re-Focus.ContentBlocker"

    // MARK: - Published State

    @Published private(set) var isEnabled: Bool = false
    @Published private(set) var lastUpdateError: Error?
    @Published private(set) var blockedDomainCount: Int = 0

    // MARK: - Private

    private var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    private init() {
        checkBlockerStatus()
    }

    // MARK: - Public Methods

    /// Update the blocked domains list and notify Safari
    @discardableResult
    func updateBlockedDomains(_ domains: Set<String>) async -> Bool {
        guard let containerURL = containerURL else {
            lastUpdateError = ContentBlockerError.appGroupNotFound
            return false
        }

        let blockerListURL = containerURL.appendingPathComponent(blockerListFilename)

        // Generate the blocker rules JSON
        let rules = SafariContentBlockerRuleBuilder.rules(for: domains)

        do {
            // Write the rules to the shared container
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let jsonData = try encoder.encode(rules)
            try jsonData.write(to: blockerListURL, options: .atomic)

            blockedDomainCount = domains.count

            // Notify Safari to reload the content blocker
            try await reloadContentBlocker()
            try await refreshBlockerStatus()
            lastUpdateError = nil
            return true
        } catch {
            lastUpdateError = error
            return false
        }
    }

    /// Check if the content blocker is enabled in Safari settings
    func checkBlockerStatus() {
        Task {
            await refreshStatus()
        }
    }

    /// Refresh the current Safari Settings state before a guarded start path.
    func refreshStatus() async {
        do {
            try await refreshBlockerStatus()
            lastUpdateError = nil
        } catch {
            isEnabled = false
            lastUpdateError = error
        }
    }

    // MARK: - Privacy-Safe Enforcement Reporting

    func enforcementOutcome(
        for domains: Set<String>
    ) async -> LocalEnforcementLayerOutcome {
        let targetCount = Set(
            domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty }
        ).count

        do {
            try await refreshBlockerStatus()
        } catch {
            lastUpdateError = error
        }

        if let lastUpdateError {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .failed,
                reasonCode: lastUpdateError is ContentBlockerError
                    ? .internalError
                    : .safariExtensionDisabled
            )
        }
        guard targetCount > 0 else {
            return blockedDomainCount == 0
                ? .inactive()
                : LocalEnforcementLayerOutcome(
                    targetCount: 0,
                    state: .failed,
                    reasonCode: .policyMismatch
                )
        }
        guard isEnabled else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .failed,
                reasonCode: .safariExtensionDisabled
            )
        }
        guard blockedDomainCount == targetCount else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .degraded,
                reasonCode: .policyMismatch
            )
        }

        return LocalEnforcementLayerOutcome(
            targetCount: targetCount,
            state: .active,
            reasonCode: .none
        )
    }

    // MARK: - Private Methods

    private func reloadContentBlocker() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            SFContentBlockerManager.reloadContentBlocker(
                withIdentifier: contentBlockerIdentifier
            ) { error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    private func refreshBlockerStatus() async throws {
        let state = try await SFContentBlockerManager.stateOfContentBlocker(
            withIdentifier: contentBlockerIdentifier
        )
        isEnabled = state.isEnabled
    }
}

// MARK: - Errors

enum ContentBlockerError: LocalizedError {
    case appGroupNotFound
    case invalidRules

    var errorDescription: String? {
        switch self {
        case .appGroupNotFound:
            return "Safari may not update saved sites right now."
        case .invalidRules:
            return "Safari could not update saved sites."
        }
    }
}
#endif
