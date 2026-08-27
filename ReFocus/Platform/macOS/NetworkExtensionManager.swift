import Foundation

#if os(macOS)
import NetworkExtension
import Security

/// Manages the Network Extension for website blocking on macOS
/// Requires com.apple.developer.networking.networkextension entitlement
@MainActor
final class NetworkExtensionManager: ObservableObject {
    static let shared = NetworkExtensionManager()

    // MARK: - Published State

    @Published private(set) var isEnabled: Bool = false
    @Published private(set) var systemFilterIsEnabled: Bool = false
    @Published private(set) var providerIsConfigured: Bool = false
    @Published private(set) var hasRequiredBlockingEntitlements: Bool = false
    @Published private(set) var hasNetworkExtensionEntitlement: Bool = false
    @Published private(set) var hasAppGroupEntitlement: Bool = false
    @Published private(set) var savedPolicyDomainCount: Int = 0
    @Published private(set) var policyBlockingIsActive: Bool = false
    @Published private(set) var savedPolicyHosts: Set<String> = []
    @Published private(set) var lastPolicyUpdatedAt: Date?
    @Published private(set) var observedFlowCount: Int = 0
    @Published private(set) var blockedFlowCount: Int = 0
    @Published private(set) var lastObservedHost: String?
    @Published private(set) var lastObservedAt: Date?
    @Published private(set) var lastBlockedHost: String?
    @Published private(set) var lastBlockedAt: Date?
    @Published private(set) var status: String = "Not Configured"
    @Published private(set) var error: Error?

    // MARK: - App Group for sharing data with extension

    private static let appGroupId = "group.com.refocus.shared"
    private static let networkExtensionEntitlementKey = "com.apple.developer.networking.networkextension"
    private static let appGroupEntitlementKey = "com.apple.security.application-groups"
    private static let contentFilterProviderEntitlement = "content-filter-provider"
    private static let blockedDomainsKey = "blockedDomains"
    private static let blockingIsActiveKey = "networkFilterBlockingIsActive"
    private static let blockedDomainsCountKey = "blockedDomainsCount"
    private static let blockedDomainsUpdatedAtKey = "blockedDomainsUpdatedAt"
    private static let observedFlowCountKey = "networkFilterObservedFlowCount"
    private static let blockedFlowCountKey = "networkFilterBlockedFlowCount"
    private static let lastObservedHostKey = "networkFilterLastObservedHost"
    private static let lastObservedAtKey = "networkFilterLastObservedAt"
    private static let lastBlockedHostKey = "networkFilterLastBlockedHost"
    private static let lastBlockedAtKey = "networkFilterLastBlockedAt"
    static let filterProviderBundleIdentifier = "Zero.Re-Focus.NetworkFilter"

    private var filterManager: NEFilterManager {
        NEFilterManager.shared()
    }

    private init() {
        refreshRuntimeEntitlementStatus()

        Task {
            await loadFilterConfiguration()
        }
    }

    // MARK: - Configuration

    /// Load current filter configuration
    func loadFilterConfiguration() async {
        refreshRuntimeEntitlementStatus()

        do {
            try await filterManager.loadFromPreferences()
            loadSavedPolicySummary()
            error = nil
            updateStatus()
        } catch {
            self.error = error
            status = "Error: \(error.localizedDescription)"
        }
    }

    /// Enable the content filter with the given blocked domains
    func enableFilter(domains: Set<String>, blockingIsActive: Bool) {
        Task {
            await enableFilterAndWait(domains: domains, blockingIsActive: blockingIsActive)
        }
    }

    /// Enable the content filter and return whether macOS accepted the saved filter.
    @discardableResult
    func enableFilterAndWait(domains: Set<String>, blockingIsActive: Bool) async -> Bool {
        refreshRuntimeEntitlementStatus()

        guard hasRequiredBlockingEntitlements else {
            error = NetworkExtensionError.missingRuntimeEntitlements
            isEnabled = false
            systemFilterIsEnabled = false
            providerIsConfigured = false
            status = "Failed to enable: \(NetworkExtensionError.missingRuntimeEntitlements.localizedDescription)"
            return false
        }

        guard saveDomainsToAppGroup(domains, blockingIsActive: blockingIsActive) else {
            isEnabled = false
            return false
        }

        do {
            try await filterManager.loadFromPreferences()

            let filterConfig = NEFilterProviderConfiguration()
            // Note: filterBrowsers is deprecated on macOS 10.15+.
            // The filter intercepts traffic at the socket level instead.
            filterConfig.filterDataProviderBundleIdentifier = Self.filterProviderBundleIdentifier
            filterConfig.filterSockets = true

            filterManager.providerConfiguration = filterConfig
            filterManager.isEnabled = true

            try await filterManager.saveToPreferences()
            try await filterManager.loadFromPreferences()

            error = nil
            updateStatus()
            return isEnabled
        } catch {
            self.error = error
            isEnabled = false
            systemFilterIsEnabled = false
            providerIsConfigured = false
            status = "Failed to enable: \(error.localizedDescription)"
            return false
        }
    }

    /// Disable the content filter
    func disableFilter() {
        Task {
            _ = await disableFilterAndWait()
        }
    }

    /// Disable and reload the system configuration before reporting that the
    /// session's website policy is inactive.
    @discardableResult
    func disableFilterAndWait() async -> Bool {
        do {
            try await filterManager.loadFromPreferences()
            guard saveBlockingActiveState(false) else { return false }
            filterManager.isEnabled = false
            try await filterManager.saveToPreferences()
            try await filterManager.loadFromPreferences()

            error = nil
            updateStatus()
            return !systemFilterIsEnabled
        } catch {
            self.error = error
            return false
        }
    }

    /// Update the blocked domains list
    /// - Note: Changes are written to App Group UserDefaults and will be picked up
    ///   by the extension on the next filter evaluation. For immediate effect,
    ///   a Darwin notification is posted that the extension can listen to.
    @discardableResult
    func updateBlockedDomains(_ domains: Set<String>, blockingIsActive: Bool) -> Bool {
        saveDomainsToAppGroup(domains, blockingIsActive: blockingIsActive)
    }

    /// Tell a running filter process to drop its cached policy.
    private func notifyFilterPolicyUpdated() {
        let notificationName = MacNetworkFilterPolicyCachePlanner.darwinNotificationName as CFString
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(notificationName),
            nil,
            nil,
            true
        )
    }

    var runtimeReceiptSummary: String {
        if let lastBlockedHost {
            return "Last blocked \(lastBlockedHost)"
        }

        if let lastObservedHost {
            return "Last checked \(lastObservedHost)"
        }

        return "No browser receipt yet"
    }

    var runtimeReceiptExportSummary: String {
        [
            "observed \(observedFlowCount)",
            "blocked \(blockedFlowCount)",
            "last checked \(lastObservedHost ?? "none") at \(Self.exportDate(lastObservedAt))",
            "last blocked \(lastBlockedHost ?? "none") at \(Self.exportDate(lastBlockedAt))"
        ].joined(separator: "; ")
    }

    var activationFailureNeedsSignedBuild: Bool {
        if !hasRequiredBlockingEntitlements {
            return true
        }

        guard let error else { return false }

        if error is NetworkExtensionError {
            return true
        }

        let nsError = error as NSError
        let diagnosticText = [
            nsError.domain,
            "\(nsError.code)",
            nsError.localizedDescription
        ]
        .joined(separator: " ")
        .lowercased()

        return [
            "entitlement",
            "app group",
            "not allowed",
            "not permitted",
            "permission",
            "configuration",
            "code signing",
            "signature"
        ].contains { diagnosticText.contains($0) }
    }

    // MARK: - Privacy-Safe Enforcement Reporting

    func enforcementOutcome(
        for domains: Set<String>,
        blockingIsActive: Bool
    ) async -> LocalEnforcementLayerOutcome {
        let normalizedDomains = Set(
            domains
                .map(BlockedWebsite.normalizeDomain)
                .filter { !$0.isEmpty }
        )
        let targetCount = normalizedDomains.count
        await loadFilterConfiguration()

        guard targetCount > 0 else {
            return .inactive()
        }
        guard blockingIsActive else {
            return .inactive(previousTargetCount: targetCount)
        }
        guard hasRequiredBlockingEntitlements else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .failed,
                reasonCode: .networkFilterUnavailable
            )
        }
        guard MacNetworkFilterPolicyCachePlanner.countsMatch(
            savedNormalizedCount: savedPolicyDomainCount,
            requestedNormalizedCount: targetCount
        ) else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .degraded,
                reasonCode: .policyMismatch
            )
        }
        guard isEnabled, systemFilterIsEnabled, providerIsConfigured else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .failed,
                reasonCode: .networkFilterUnavailable
            )
        }

        return LocalEnforcementLayerOutcome(
            targetCount: targetCount,
            state: .active,
            reasonCode: .none
        )
    }

    // MARK: - Private Methods

    private func refreshRuntimeEntitlementStatus() {
        guard let task = SecTaskCreateFromSelf(nil) else {
            hasNetworkExtensionEntitlement = false
            hasAppGroupEntitlement = false
            hasRequiredBlockingEntitlements = false
            return
        }

        let networkExtensionValue = SecTaskCopyValueForEntitlement(
            task,
            Self.networkExtensionEntitlementKey as CFString,
            nil
        )
        let appGroupValue = SecTaskCopyValueForEntitlement(
            task,
            Self.appGroupEntitlementKey as CFString,
            nil
        )

        let networkExtensionValues = networkExtensionValue as? [String] ?? []
        let appGroupValues = appGroupValue as? [String] ?? []

        hasNetworkExtensionEntitlement = networkExtensionValues.contains(Self.contentFilterProviderEntitlement)
        hasAppGroupEntitlement = appGroupValues.contains(Self.appGroupId)
        hasRequiredBlockingEntitlements = hasNetworkExtensionEntitlement && hasAppGroupEntitlement
    }

    @discardableResult
    private func saveBlockingActiveState(_ blockingIsActive: Bool) -> Bool {
        guard let defaults = UserDefaults(suiteName: Self.appGroupId) else {
            error = NetworkExtensionError.appGroupNotAvailable
            status = "Failed to save policy: \(NetworkExtensionError.appGroupNotAvailable.localizedDescription)"
            return false
        }

        defaults.set(blockingIsActive, forKey: Self.blockingIsActiveKey)
        policyBlockingIsActive = blockingIsActive
        defaults.synchronize()
        notifyFilterPolicyUpdated()
        return true
    }

    @discardableResult
    private func saveDomainsToAppGroup(_ domains: Set<String>, blockingIsActive: Bool) -> Bool {
        guard let defaults = UserDefaults(suiteName: Self.appGroupId) else {
            error = NetworkExtensionError.appGroupNotAvailable
            status = "Failed to save domains: \(NetworkExtensionError.appGroupNotAvailable.localizedDescription)"
            return false
        }

        let normalizedDomains = Set(
            domains
                .map(WebsiteDomainMatcher.normalize)
                .filter { !$0.isEmpty }
        )
        let sortedDomains = Array(normalizedDomains).sorted()
        let updatedAt = Date()

        defaults.set(sortedDomains, forKey: Self.blockedDomainsKey)
        defaults.set(blockingIsActive, forKey: Self.blockingIsActiveKey)
        defaults.set(sortedDomains.count, forKey: Self.blockedDomainsCountKey)
        defaults.set(updatedAt, forKey: Self.blockedDomainsUpdatedAtKey)

        let savedDomains = Set(defaults.stringArray(forKey: Self.blockedDomainsKey) ?? [])
        guard savedDomains == normalizedDomains else {
            error = NetworkExtensionError.policySaveFailed
            status = "Failed to save domains: \(NetworkExtensionError.policySaveFailed.localizedDescription)"
            savedPolicyDomainCount = 0
            savedPolicyHosts = []
            policyBlockingIsActive = false
            lastPolicyUpdatedAt = nil
            return false
        }

        savedPolicyDomainCount = sortedDomains.count
        savedPolicyHosts = normalizedDomains
        policyBlockingIsActive = blockingIsActive
        lastPolicyUpdatedAt = updatedAt
        defaults.synchronize()
        notifyFilterPolicyUpdated()
        return true
    }

    private func updateStatus() {
        systemFilterIsEnabled = filterManager.isEnabled
        providerIsConfigured = filterConfigurationIsValid(filterManager.providerConfiguration)

        if !hasRequiredBlockingEntitlements {
            status = "Chrome not blocked"
            isEnabled = false
        } else if systemFilterIsEnabled && providerIsConfigured {
            status = "Active"
            isEnabled = true
        } else if systemFilterIsEnabled {
            status = "Needs Setup"
            isEnabled = false
        } else {
            status = "Inactive"
            isEnabled = false
        }
    }

    private func filterConfigurationIsValid(_ configuration: NEFilterProviderConfiguration?) -> Bool {
        guard let configuration else { return false }
        return configuration.filterDataProviderBundleIdentifier == Self.filterProviderBundleIdentifier &&
            configuration.filterSockets
    }

    private func loadSavedPolicySummary() {
        guard let defaults = UserDefaults(suiteName: Self.appGroupId) else {
            savedPolicyDomainCount = 0
            savedPolicyHosts = []
            policyBlockingIsActive = false
            lastPolicyUpdatedAt = nil
            observedFlowCount = 0
            blockedFlowCount = 0
            lastObservedHost = nil
            lastObservedAt = nil
            lastBlockedHost = nil
            lastBlockedAt = nil
            return
        }

        let savedHosts = Set(
            (defaults.stringArray(forKey: Self.blockedDomainsKey) ?? [])
                .map(WebsiteDomainMatcher.normalize)
                .filter { !$0.isEmpty }
        )
        savedPolicyHosts = savedHosts
        savedPolicyDomainCount = savedHosts.isEmpty
            ? defaults.integer(forKey: Self.blockedDomainsCountKey)
            : savedHosts.count
        policyBlockingIsActive = defaults.bool(forKey: Self.blockingIsActiveKey)
        lastPolicyUpdatedAt = defaults.object(forKey: Self.blockedDomainsUpdatedAtKey) as? Date
        observedFlowCount = defaults.integer(forKey: Self.observedFlowCountKey)
        blockedFlowCount = defaults.integer(forKey: Self.blockedFlowCountKey)
        lastObservedHost = defaults.string(forKey: Self.lastObservedHostKey)
        lastObservedAt = defaults.object(forKey: Self.lastObservedAtKey) as? Date
        lastBlockedHost = defaults.string(forKey: Self.lastBlockedHostKey)
        lastBlockedAt = defaults.object(forKey: Self.lastBlockedAtKey) as? Date
    }

    private static func exportDate(_ date: Date?) -> String {
        guard let date else { return "never" }
        return ISO8601DateFormatter().string(from: date)
    }
}

// MARK: - Errors

enum NetworkExtensionError: LocalizedError {
    case appGroupNotAvailable
    case configurationFailed
    case entitlementMissing
    case missingRuntimeEntitlements
    case policySaveFailed

    var errorDescription: String? {
        switch self {
        case .appGroupNotAvailable:
            return "App Group is not available. Check your entitlements."
        case .configurationFailed:
            return "Failed to configure the network filter."
        case .entitlementMissing:
            return "Network Extension entitlement is required. Apply at developer.apple.com."
        case .missingRuntimeEntitlements:
            return "Mac app cannot block websites yet."
        case .policySaveFailed:
            return "Website policy could not be saved for the network filter."
        }
    }
}
#endif
