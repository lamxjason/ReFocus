import Foundation
import Supabase
import Combine

struct WebsitePolicySnapshotRecord: Identifiable, Codable, Equatable, Sendable {
    enum Reason: String, Codable, Sendable {
        case localChange
        case remoteRefresh
        case syncSaved
        case reconciled
        case restoredSnapshot
        case cloudAdopted

        var title: String {
            switch self {
            case .localChange:
                return "Policy changed"
            case .remoteRefresh:
                return "Remote policy loaded"
            case .syncSaved:
                return "Policy saved"
            case .reconciled:
                return "Policy reconciled"
            case .restoredSnapshot:
                return "Snapshot restored"
            case .cloudAdopted:
                return "Cloud policy used"
            }
        }

        var iconName: String {
            switch self {
            case .localChange:
                return "globe.badge.plus"
            case .remoteRefresh:
                return "icloud.and.arrow.down"
            case .syncSaved:
                return "checkmark.icloud.fill"
            case .reconciled:
                return "exclamationmark.circle"
            case .restoredSnapshot:
                return "arrow.uturn.backward.circle.fill"
            case .cloudAdopted:
                return "icloud.and.arrow.down.fill"
            }
        }
    }

    let id: UUID
    let reason: Reason
    let domains: [String]
    let domainCount: Int
    let fingerprint: String
    let recordedAt: Date

    init(id: UUID = UUID(), reason: Reason, domains: Set<String>, recordedAt: Date = Date()) {
        let normalizedDomains = domains
            .map(BlockedWebsite.normalizeDomain)
            .filter { !$0.isEmpty }
            .sorted()
        let snapshot = WebsitePolicySnapshot(domains: Set(normalizedDomains), updatedAt: recordedAt)

        self.id = id
        self.reason = reason
        self.domains = normalizedDomains
        self.domainCount = snapshot.domainCount
        self.fingerprint = snapshot.fingerprint
        self.recordedAt = snapshot.updatedAt
    }

    var fingerprintPrefix: String {
        String(fingerprint.prefix(8)).uppercased()
    }
}

struct WebsiteSyncReceiptRecord: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let action: String
    let statusTitle: String
    let statusDetail: String
    let domainCount: Int
    let fingerprint: String
    let checkedAt: Date
    let lastSyncedAt: Date?
    let realtimeConnected: Bool
    let pendingSummary: String
    let failedSummary: String
    let currentDeviceRegistered: Bool
    let recentPairedDevice: Bool
    let matchedPairedPolicy: Bool

    init(
        id: UUID = UUID(),
        action: String,
        statusTitle: String,
        statusDetail: String,
        domains: Set<String>,
        checkedAt: Date = Date(),
        lastSyncedAt: Date?,
        realtimeConnected: Bool,
        pendingSummary: String,
        failedSummary: String,
        currentDeviceRegistered: Bool,
        recentPairedDevice: Bool,
        matchedPairedPolicy: Bool
    ) {
        let snapshot = WebsitePolicySnapshot(domains: domains, updatedAt: checkedAt)

        self.id = id
        self.action = action
        self.statusTitle = statusTitle
        self.statusDetail = statusDetail
        self.domainCount = snapshot.domainCount
        self.fingerprint = snapshot.fingerprint
        self.checkedAt = snapshot.updatedAt
        self.lastSyncedAt = lastSyncedAt
        self.realtimeConnected = realtimeConnected
        self.pendingSummary = pendingSummary
        self.failedSummary = failedSummary
        self.currentDeviceRegistered = currentDeviceRegistered
        self.recentPairedDevice = recentPairedDevice
        self.matchedPairedPolicy = matchedPairedPolicy
    }

    var fingerprintPrefix: String {
        String(fingerprint.prefix(8)).uppercased()
    }
}

/// Manages real-time website list synchronization via Supabase Realtime
/// Falls back to local storage when offline
@MainActor
final class WebsiteSyncManager: ObservableObject {
    static let shared = WebsiteSyncManager()

    // MARK: - Published State

    @Published private(set) var blockedWebsites: [BlockedWebsite] = []
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var syncError: Error?
    @Published private(set) var pendingWebsiteSyncDomains: Set<String> = []
    @Published private(set) var failedWebsiteSyncDomains: Set<String> = []
    @Published private(set) var pendingRemoteDeleteDomains: Set<String> = []
    @Published private(set) var lastSyncedAt: Date?
    @Published private(set) var lastPolicyReconciledAt: Date?
    @Published private(set) var websitePolicySnapshotHistory: [WebsitePolicySnapshotRecord] = []
    @Published private(set) var websiteSyncReceiptHistory: [WebsiteSyncReceiptRecord] = []
    @Published private(set) var cloudWebsitePolicySnapshot: WebsitePolicySnapshot?
    @Published private(set) var lastCloudPolicyComparedAt: Date?
    @Published private(set) var cloudPolicyComparisonError: Error?

    // MARK: - Callbacks

    var onWebsitesChanged: ((Set<String>) -> Void)?

    // MARK: - Private

    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    private var subscribedUserID: UUID?
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private static let localStorageKey = "localBlockedWebsites"
    private static let pendingRemoteDeleteDomainsKey = "pendingRemoteWebsiteDeletes"
    private static let previouslySyncedDomainsKey = "previouslySyncedWebsiteDomains"
    private static let websitePolicySnapshotHistoryKey = "websitePolicySnapshotHistory"
    private static let websiteSyncReceiptHistoryKey = "websiteSyncReceiptHistory"
    private static let pendingWebsiteMutationsKey = "pendingWebsiteMutations"
    private static let pendingDeletedWebsiteRecordsKey = "pendingDeletedWebsiteRecords"
    /// Domains that have successfully lived in Supabase. Used so a remote
    /// delete is not resurrected by offline local caches on the next fetch/push.
    private var previouslySyncedDomains: Set<String> = []
    private var recordRevisions: [String: Int64] = [:]
    private var pendingWebsiteMutations: [String: SyncMutationDescriptor] = [:]
    private var pendingDeletedWebsiteRecords: [String: BlockedWebsite] = [:]
    private static let websitePolicySnapshotHistoryLimit = 8
    private static let websiteSyncReceiptHistoryLimit = 8
    #if DEBUG
    private var isUsingPreviewWebsitesForSyncRecoveryQA = false
    #endif

    private init() {
        // Load local websites on init
        loadLocalWebsites()
        loadPendingRemoteDeleteDomains()
        loadPreviouslySyncedDomains()
        loadWebsitePolicySnapshotHistory()
        loadWebsiteSyncReceiptHistory()
        loadPendingWebsiteMutations()
        loadPendingDeletedWebsiteRecords()
    }

    #if DEBUG
    /// Seeds non-persisted domains for routed sync-recovery QA screenshots.
    func seedPreviewWebsitesForSyncRecoveryQA() {
        let userId = supabase.currentUserId ?? UUID(uuidString: "11111111-2222-4333-8444-555555555555") ?? UUID()
        isUsingPreviewWebsitesForSyncRecoveryQA = true
        blockedWebsites = [
            BlockedWebsite(userId: userId, domain: "youtube.com", createdAt: Date().addingTimeInterval(-86_400)),
            BlockedWebsite(userId: userId, domain: "instagram.com", createdAt: Date().addingTimeInterval(-172_800)),
            BlockedWebsite(userId: userId, domain: "reddit.com", createdAt: Date().addingTimeInterval(-259_200))
        ]
        pendingWebsiteSyncDomains = []
        failedWebsiteSyncDomains = []
        pendingRemoteDeleteDomains = []
        savePendingRemoteDeleteDomains()
        syncError = nil
        lastSyncedAt = Date(timeIntervalSinceNow: -120)
        isConnected = true
        notifyWebsitesChanged()
    }

    /// Clears saved sites for routed Connected Devices empty-state QA screenshots.
    func seedEmptyWebsitesForConnectedDevicesQA() {
        isUsingPreviewWebsitesForSyncRecoveryQA = true
        blockedWebsites = []
        pendingWebsiteSyncDomains = []
        failedWebsiteSyncDomains = []
        pendingRemoteDeleteDomains = []
        savePendingRemoteDeleteDomains()
        syncError = nil
        lastSyncedAt = Date(timeIntervalSinceNow: -120)
        isConnected = true
        websiteSyncReceiptHistory = []
        notifyWebsitesChanged()
    }

    /// Seeds a non-persisted receipt so routed sync-recovery screenshots prove the paid first viewport.
    func seedPreviewWebsiteSyncReceiptForQA() {
        isUsingPreviewWebsitesForSyncRecoveryQA = true
        pendingWebsiteSyncDomains = []
        failedWebsiteSyncDomains = []
        pendingRemoteDeleteDomains = []
        savePendingRemoteDeleteDomains()
        syncError = nil

        let checkedAt = Date(timeIntervalSinceNow: -60)
        lastSyncedAt = Date(timeIntervalSinceNow: -120)
        isConnected = true

        let receipt = WebsiteSyncReceiptRecord(
            action: "Preview Sync Check",
            statusTitle: "Saved sites are ready",
            statusDetail: "Sites are saved on Mac and iPhone.",
            domains: domains.isEmpty ? ["youtube.com", "instagram.com", "reddit.com"] : domains,
            checkedAt: checkedAt,
            lastSyncedAt: lastSyncedAt,
            realtimeConnected: true,
            pendingSummary: "none",
            failedSummary: "none",
            currentDeviceRegistered: true,
            recentPairedDevice: true,
            matchedPairedPolicy: true
        )

        websiteSyncReceiptHistory = [receipt]
    }
    #endif

    // MARK: - Computed Properties

    /// Set of all blocked domain strings
    var domains: Set<String> {
        blockedWebsites.domains
    }

    var currentPolicySnapshot: WebsitePolicySnapshot {
        WebsitePolicySnapshot(domains: domains)
    }

    var currentPolicyFingerprintPrefix: String {
        String(currentPolicySnapshot.fingerprint.prefix(8)).uppercased()
    }

    var hasPendingWebsiteSync: Bool {
        !pendingWebsiteSyncDomains.isEmpty || !pendingRemoteDeleteDomains.isEmpty
    }

    var hasWebsiteSyncFailure: Bool {
        !failedWebsiteSyncDomains.isEmpty || syncError != nil
    }

    var websiteSyncIssueSummary: String {
        if !failedWebsiteSyncDomains.isEmpty {
            return domainSummary(failedWebsiteSyncDomains)
        }

        if !pendingRemoteDeleteDomains.isEmpty {
            return domainSummary(pendingRemoteDeleteDomains)
        }

        if !pendingWebsiteSyncDomains.isEmpty {
            return domainSummary(pendingWebsiteSyncDomains)
        }

        return "Website changes"
    }

    // MARK: - Subscription

    /// Subscribe to website list changes for the current user
    func subscribe() async throws {
        #if DEBUG
        if isUsingPreviewWebsitesForSyncRecoveryQA {
            isConnected = true
            syncError = nil
            return
        }
        #endif

        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        if isConnected, subscribedUserID == userId {
            await fetchWebsites(userId: userId)
            return
        }

        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        let channel = supabase.client.realtimeV2.channel("websites-\(userId.uuidString)")

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "blocked_websites",
            filter: .eq("user_id", value: userId)
        )

        try await channel.subscribeWithError()

        guard self.subscriptionID == subscriptionID else {
            await channel.unsubscribe()
            return
        }

        realtimeTask = Task { [weak self] in
            for await change in changes {
                await self?.handleRealtimeChange(change, userId: userId)
            }
        }

        realtimeChannel = channel
        subscribedUserID = userId
        isConnected = true

        await fetchWebsites(userId: userId)
    }

    /// Unsubscribe from realtime updates
    func unsubscribe() async {
        subscriptionID = UUID()
        realtimeTask?.cancel()
        realtimeTask = nil
        await realtimeChannel?.unsubscribe()
        realtimeChannel = nil
        subscribedUserID = nil
        isConnected = false
    }

    // MARK: - CRUD Operations

    /// Add a website to the blocked list
    @discardableResult
    func addWebsite(_ domain: String) async throws -> BlockedWebsite? {
        let toPersist = BlockerIdentityExpansionPlanner.domainsToPersist(
            adding: domain,
            existing: domains
        )
        var firstAdded: BlockedWebsite?
        for item in toPersist {
            if let website = try await persistAddedWebsite(item) {
                firstAdded = firstAdded ?? website
            }
        }
        return firstAdded
    }

    @discardableResult
    private func persistAddedWebsite(_ domain: String) async throws -> BlockedWebsite? {
        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
        let canSync = canUsePremiumSync
        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: normalizedDomain,
            existingWebsites: blockedWebsites,
            canUsePremiumSync: canSync
        )

        guard intent != .skipInvalid, intent != .skipExisting else {
            return nil
        }

        let website = BlockedWebsite(
            userId: canSync ? (supabase.currentUserId ?? UUID()) : UUID(),
            domain: normalizedDomain
        )

        blockedWebsites.insert(website, at: 0)
        saveLocalWebsites()
        recordWebsitePolicySnapshot(reason: .localChange)
        notifyWebsitesChanged()

        guard intent == .addOptimisticallyAndSync else {
            return website
        }

        syncWebsiteToRemote(website)
        return website
    }

    /// Remove a website from the blocked list
    func removeWebsite(_ website: BlockedWebsite) async throws {
        try await removeWebsite(website, expandIdentity: true)
    }

    func removeWebsite(_ website: BlockedWebsite, expandIdentity: Bool) async throws {
        let siblings = expandIdentity
            ? BlockerIdentityExpansionPlanner.siblingDomains(
                matching: website.domain,
                existing: domains
            )
            : []
        try await removeWebsiteRecord(website)
        for sibling in siblings {
            guard let match = blockedWebsites.first(where: { $0.domain == sibling }) else {
                continue
            }
            try await removeWebsite(match, expandIdentity: false)
        }
    }

    private func removeWebsiteRecord(_ website: BlockedWebsite) async throws {
        let normalizedDomain = BlockedWebsite.normalizeDomain(website.domain)
        let shouldQueue = PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
            previouslySynced: previouslySyncedDomains.contains(normalizedDomain),
            canAttemptPremiumSync: canUsePremiumSync
        )

        if shouldQueue, let userId = mutationUserId {
            let target = WebsiteSyncMutationPlanner.deleteTarget(
                for: website,
                currentUserId: userId
            )

            pendingRemoteDeleteDomains.insert(target.domain)
            pendingDeletedWebsiteRecords[target.domain] = BlockedWebsite(
                id: website.id,
                userId: userId,
                domain: target.domain,
                createdAt: website.createdAt,
                revision: website.revision,
                modifiedAt: website.modifiedAt,
                modifiedByDeviceID: website.modifiedByDeviceID,
                lastMutationID: website.lastMutationID,
                deletedAt: website.deletedAt
            )
            savePendingRemoteDeleteDomains()
            savePendingDeletedWebsiteRecords()
            recordPendingWebsiteSync(target.domain)

            if PremiumOfflineMutationPolicy.shouldAttemptNetwork(canUsePremiumSync) {
                do {
                    try await deleteWebsiteRemote(userId: target.userId, domain: target.domain)
                    pendingRemoteDeleteDomains.remove(target.domain)
                    savePendingRemoteDeleteDomains()
                    recordSuccessfulWebsiteSync(target.domain)
                    syncError = nil
                } catch {
                    recordFailedWebsiteSync(target.domain, error: error)
                }
            }
        }

        removeLocalWebsite(id: website.id, domain: website.domain)
    }

    /// Remove website without throwing
    func removeWebsiteLocal(_ website: BlockedWebsite) {
        let siblings = BlockerIdentityExpansionPlanner.siblingDomains(
            matching: website.domain,
            existing: domains
        )
        removeLocalWebsite(id: website.id, domain: website.domain)
        for sibling in siblings {
            removeLocalWebsite(id: nil, domain: sibling)
        }
    }

    /// Remove a website by domain string
    func removeWebsite(domain: String) async throws {
        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)

        guard !normalizedDomain.isEmpty,
              let website = blockedWebsites.first(where: { $0.domain == normalizedDomain }) else {
            return
        }

        try await removeWebsite(website)
    }

    /// Fetch all websites (manual refresh)
    func fetchWebsites() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        await fetchWebsites(userId: userId)
    }

    /// Push locally cached websites to Supabase during first-time sync.
    func pushAllLocalWebsites() async throws {
        #if DEBUG
        if isUsingPreviewWebsitesForSyncRecoveryQA {
            isConnected = true
            syncError = nil
            lastSyncedAt = lastSyncedAt ?? Date()
            return
        }
        #endif

        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        try await processPendingRemoteDeletes(userId: userId)
        let remoteWebsites = try await fetchRemoteWebsites(userId: userId)
        let localOnlyWebsites = WebsiteSyncMutationPlanner.localOnlyWebsitesForPush(
            localWebsites: blockedWebsites,
            remoteWebsites: remoteWebsites,
            currentUserId: userId,
            previouslySyncedDomains: previouslySyncedDomains,
            pendingRemoteDeleteDomains: pendingRemoteDeleteDomains,
            pendingWebsiteSyncDomains: pendingWebsiteSyncDomains
        )

        var firstSyncError: Error?
        for website in localOnlyWebsites {
            recordPendingWebsiteSync(website.domain)
            do {
                try await insertWebsiteRemote(website)
                recordSuccessfulWebsiteSync(website.domain)
            } catch {
                recordFailedWebsiteSync(website.domain, error: error)
                if firstSyncError == nil {
                    firstSyncError = error
                }
            }
        }

        await fetchWebsites(userId: userId)

        if let firstSyncError {
            throw firstSyncError
        }
    }

    /// Retry queued website mutations that could not reach Supabase earlier.
    func retryPendingWebsiteMutations() async throws {
        #if DEBUG
        if isUsingPreviewWebsitesForSyncRecoveryQA {
            pendingWebsiteSyncDomains = []
            failedWebsiteSyncDomains = []
            pendingRemoteDeleteDomains = []
            syncError = nil
            lastSyncedAt = lastSyncedAt ?? Date()
            return
        }
        #endif

        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()

        var firstSyncError: Error?
        do {
            try await processPendingRemoteDeletes(userId: userId)
        } catch {
            firstSyncError = error
        }

        do {
            try await pushAllLocalWebsites()
        } catch {
            if firstSyncError == nil {
                firstSyncError = error
            }
        }

        if let firstSyncError {
            throw firstSyncError
        }
    }

    /// Repair a paired-device policy mismatch from this device's current website policy.
    func reconcileWebsitePolicyMismatch() async throws {
        try await retryPendingWebsiteMutations()
        await DeviceRegistryManager.shared.updateCurrentDeviceWebsitePolicy(domains: domains)
        try await DeviceRegistryManager.shared.fetchDevices()
        lastPolicyReconciledAt = Date()
        recordWebsitePolicySnapshot(reason: .reconciled)
    }

    /// Load the account's current cloud website policy as a privacy-preserving snapshot.
    @discardableResult
    func compareCloudWebsitePolicy() async throws -> WebsitePolicySnapshot {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()

        do {
            let remoteWebsites = try await fetchRemoteWebsites(userId: userId)
            let snapshot = WebsitePolicySnapshot(domains: remoteWebsites.domains)
            cloudWebsitePolicySnapshot = snapshot
            lastCloudPolicyComparedAt = Date()
            cloudPolicyComparisonError = nil
            return snapshot
        } catch {
            cloudPolicyComparisonError = error
            throw error
        }
    }

    /// Replace this device's local website policy with the account's current cloud copy.
    func adoptCloudWebsitePolicy() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()

        do {
            let remoteWebsites = WebsiteSyncMutationPlanner.uniqueByDomain(
                try await fetchRemoteWebsites(userId: userId)
            )

            blockedWebsites = remoteWebsites
            pendingWebsiteSyncDomains.removeAll()
            failedWebsiteSyncDomains.removeAll()
            pendingRemoteDeleteDomains.removeAll()
            savePendingRemoteDeleteDomains()
            saveLocalWebsites()

            let snapshot = WebsitePolicySnapshot(domains: remoteWebsites.domains)
            cloudWebsitePolicySnapshot = snapshot
            lastCloudPolicyComparedAt = Date()
            lastSyncedAt = Date()
            syncError = nil
            cloudPolicyComparisonError = nil

            recordWebsitePolicySnapshot(reason: .cloudAdopted)
            notifyWebsitesChanged()
            await DeviceRegistryManager.shared.updateCurrentDeviceWebsitePolicy(domains: domains)
            try await DeviceRegistryManager.shared.fetchDevices()
            lastPolicyReconciledAt = Date()
        } catch {
            cloudPolicyComparisonError = error
            syncError = error
            throw error
        }
    }

    func recordWebsiteSyncReceipt(
        action: String,
        statusTitle: String,
        statusDetail: String,
        currentDeviceRegistered: Bool,
        recentPairedDevice: Bool,
        matchedPairedPolicy: Bool
    ) {
        let honestTitle = BlockerIdentityHonestyPlanner.leftoverReceiptStatusTitle(
            claimedTitle: statusTitle,
            domains: Array(domains)
        )
        let honestDetail = BlockerIdentityHonestyPlanner.leftoverReceiptStatusDetail(
            claimedDetail: statusDetail,
            domains: Array(domains)
        )
        let receipt = WebsiteSyncReceiptRecord(
            action: action,
            statusTitle: honestTitle,
            statusDetail: honestDetail,
            domains: domains,
            lastSyncedAt: lastSyncedAt,
            realtimeConnected: isConnected,
            pendingSummary: hasPendingWebsiteSync ? websiteSyncIssueSummary : "none",
            failedSummary: hasWebsiteSyncFailure ? websiteSyncIssueSummary : "none",
            currentDeviceRegistered: currentDeviceRegistered,
            recentPairedDevice: recentPairedDevice,
            matchedPairedPolicy: matchedPairedPolicy
        )

        websiteSyncReceiptHistory.insert(receipt, at: 0)
        websiteSyncReceiptHistory = Array(websiteSyncReceiptHistory.prefix(Self.websiteSyncReceiptHistoryLimit))
        saveWebsiteSyncReceiptHistory()
    }

    // MARK: - Local Storage

    /// Cross-account safety: wipe the previous account's cached websites,
    /// pending queues, and sync trails so a different signed-in account
    /// neither inherits, uploads, nor deletes data it doesn't own.
    func clearLocalStateForAccountChange() {
        blockedWebsites = []
        pendingWebsiteSyncDomains = []
        failedWebsiteSyncDomains = []
        pendingRemoteDeleteDomains = []
        previouslySyncedDomains = []
        recordRevisions = [:]
        pendingWebsiteMutations = [:]
        pendingDeletedWebsiteRecords = [:]
        subscribedUserID = nil
        lastSyncedAt = nil
        lastPolicyReconciledAt = nil
        websitePolicySnapshotHistory = []
        websiteSyncReceiptHistory = []
        cloudWebsitePolicySnapshot = nil
        lastCloudPolicyComparedAt = nil
        cloudPolicyComparisonError = nil
        syncError = nil

        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: Self.localStorageKey)
        defaults.removeObject(forKey: Self.pendingRemoteDeleteDomainsKey)
        defaults.removeObject(forKey: Self.previouslySyncedDomainsKey)
        defaults.removeObject(forKey: Self.websitePolicySnapshotHistoryKey)
        defaults.removeObject(forKey: Self.websiteSyncReceiptHistoryKey)
        defaults.removeObject(forKey: Self.pendingWebsiteMutationsKey)
        defaults.removeObject(forKey: Self.pendingDeletedWebsiteRecordsKey)

        notifyWebsitesChanged()
    }

    private func savePendingWebsiteMutations() {
        guard let data = try? JSONEncoder().encode(pendingWebsiteMutations) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingWebsiteMutationsKey)
    }

    private func loadPendingWebsiteMutations() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingWebsiteMutationsKey),
              let mutations = try? JSONDecoder().decode(
                [String: SyncMutationDescriptor].self,
                from: data
              ) else {
            return
        }
        pendingWebsiteMutations = mutations
        pendingWebsiteSyncDomains.formUnion(mutations.keys)
    }

    private func savePendingDeletedWebsiteRecords() {
        guard let data = try? JSONEncoder().encode(
            pendingDeletedWebsiteRecords
        ) else {
            return
        }
        UserDefaults.standard.set(data, forKey: Self.pendingDeletedWebsiteRecordsKey)
    }

    private func loadPendingDeletedWebsiteRecords() {
        guard let data = UserDefaults.standard.data(
            forKey: Self.pendingDeletedWebsiteRecordsKey
        ),
        let records = try? JSONDecoder().decode(
            [String: BlockedWebsite].self,
            from: data
        ) else {
            return
        }
        pendingDeletedWebsiteRecords = records
    }

    private func saveLocalWebsites() {
        guard let data = try? JSONEncoder().encode(blockedWebsites) else { return }
        UserDefaults.standard.set(data, forKey: Self.localStorageKey)
    }

    private func loadLocalWebsites() {
        guard let data = UserDefaults.standard.data(forKey: Self.localStorageKey),
              let websites = try? JSONDecoder().decode([BlockedWebsite].self, from: data) else {
            return
        }
        blockedWebsites = websites
        notifyWebsitesChanged()
    }

    private func savePendingRemoteDeleteDomains() {
        guard let data = try? JSONEncoder().encode(Array(pendingRemoteDeleteDomains).sorted()) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingRemoteDeleteDomainsKey)
    }

    private func loadPendingRemoteDeleteDomains() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingRemoteDeleteDomainsKey),
              let domains = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }

        pendingRemoteDeleteDomains = Set(domains.map(BlockedWebsite.normalizeDomain))
        pendingWebsiteSyncDomains.formUnion(pendingRemoteDeleteDomains)
    }

    private func saveWebsitePolicySnapshotHistory() {
        guard let data = try? JSONEncoder().encode(websitePolicySnapshotHistory) else { return }
        UserDefaults.standard.set(data, forKey: Self.websitePolicySnapshotHistoryKey)
    }

    private func loadWebsitePolicySnapshotHistory() {
        guard let data = UserDefaults.standard.data(forKey: Self.websitePolicySnapshotHistoryKey),
              let snapshots = try? JSONDecoder().decode([WebsitePolicySnapshotRecord].self, from: data) else {
            return
        }

        websitePolicySnapshotHistory = Array(snapshots.prefix(Self.websitePolicySnapshotHistoryLimit))
    }

    private func saveWebsiteSyncReceiptHistory() {
        guard let data = try? JSONEncoder().encode(websiteSyncReceiptHistory) else { return }
        UserDefaults.standard.set(data, forKey: Self.websiteSyncReceiptHistoryKey)
    }

    private func loadWebsiteSyncReceiptHistory() {
        guard let data = UserDefaults.standard.data(forKey: Self.websiteSyncReceiptHistoryKey),
              let receipts = try? JSONDecoder().decode([WebsiteSyncReceiptRecord].self, from: data) else {
            return
        }

        websiteSyncReceiptHistory = Array(receipts.prefix(Self.websiteSyncReceiptHistoryLimit))
    }

    // MARK: - Private Methods

    private func fetchWebsites(userId: UUID) async {
        #if DEBUG
        if isUsingPreviewWebsitesForSyncRecoveryQA {
            isConnected = true
            syncError = nil
            return
        }
        #endif

        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            return
        }

        do {
            do {
                try await processPendingRemoteDeletes(userId: userId)
            } catch {
                syncError = error
            }

            let localSnapshot = blockedWebsites
            let remoteRecords = try await fetchRemoteWebsites(userId: userId)
            rememberSyncedDomains(remoteRecords.map(\.domain))

            var response: [BlockedWebsite] = []
            for website in remoteRecords {
                recordRevisions[website.domain] = website.revision ?? 0

                if website.deletedAt != nil {
                    pendingRemoteDeleteDomains.remove(website.domain)
                    recordSuccessfulWebsiteSync(website.domain)
                    removeLocalWebsite(id: website.id, domain: website.domain)
                    continue
                }

                if let pending = pendingWebsiteMutations[website.domain] {
                    if website.lastMutationID == pending.mutationID {
                        recordSuccessfulWebsiteSync(website.domain)
                        response.append(website)
                    }
                    continue
                }

                guard !pendingRemoteDeleteDomains.contains(website.domain) else {
                    continue
                }
                response.append(website)
            }
            savePendingRemoteDeleteDomains()
            savePendingWebsiteMutations()
            savePendingDeletedWebsiteRecords()

            let localOnlyWebsites = WebsiteSyncMutationPlanner.localOnlyWebsitesForPush(
                localWebsites: localSnapshot,
                remoteWebsites: response,
                currentUserId: userId,
                previouslySyncedDomains: previouslySyncedDomains,
                pendingRemoteDeleteDomains: pendingRemoteDeleteDomains,
                pendingWebsiteSyncDomains: pendingWebsiteSyncDomains
            )

            blockedWebsites = WebsiteSyncMutationPlanner.mergedWebsites(
                localWebsites: localSnapshot,
                remoteWebsites: response,
                currentUserId: userId,
                previouslySyncedDomains: previouslySyncedDomains,
                pendingRemoteDeleteDomains: pendingRemoteDeleteDomains,
                pendingWebsiteSyncDomains: pendingWebsiteSyncDomains
            )
            saveLocalWebsites() // Cache for offline
            recordWebsitePolicySnapshot(reason: .remoteRefresh)
            notifyWebsitesChanged()

            for website in localOnlyWebsites {
                recordPendingWebsiteSync(website.domain)
                do {
                    try await insertWebsiteRemote(website)
                    recordSuccessfulWebsiteSync(website.domain)
                } catch {
                    recordFailedWebsiteSync(website.domain, error: error)
                }
            }

            if failedWebsiteSyncDomains.isEmpty {
                syncError = nil
                lastSyncedAt = Date()
            }
        } catch {
            syncError = error
            // Keep using local websites
        }
    }

    private func handleRealtimeChange(_ change: AnyAction, userId: UUID) async {
        switch change {
        case .insert(let action):
            if let website = try? action.decodeRecord(as: BlockedWebsite.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeWebsite(website, userId: userId)
            }
        case .delete(let action):
            let oldRecord = action.oldRecord
            let id = oldRecord["id"]?.stringValue.flatMap(UUID.init(uuidString:))
            let domain = oldRecord["domain"]?.stringValue
            removeLocalWebsite(id: id, domain: domain)
        case .update(let action):
            if let website = try? action.decodeRecord(as: BlockedWebsite.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeWebsite(website, userId: userId)
            }
        }
    }

    private func reconcileRealtimeWebsite(
        _ website: BlockedWebsite,
        userId: UUID
    ) async {
        let domain = website.domain
        rememberSyncedDomains([domain])
        recordRevisions[domain] = website.revision ?? 0

        if website.deletedAt != nil {
            pendingRemoteDeleteDomains.remove(domain)
            recordSuccessfulWebsiteSync(domain)
            removeLocalWebsite(id: website.id, domain: domain)
            savePendingRemoteDeleteDomains()
            return
        }

        guard let pending = pendingWebsiteMutations[domain] else {
            guard !pendingRemoteDeleteDomains.contains(domain) else { return }
            upsertLocalWebsite(website, preferRemoteRecord: true)
            return
        }

        if website.lastMutationID == pending.mutationID {
            recordSuccessfulWebsiteSync(domain)
            upsertLocalWebsite(website, preferRemoteRecord: true)
            return
        }

        let payload: BlockedWebsite?
        if pending.kind == .delete {
            payload = pendingDeletedWebsiteRecords[domain]
        } else {
            payload = blockedWebsites.first(where: { $0.domain == domain }).map {
                BlockedWebsite(
                    id: $0.id,
                    userId: userId,
                    domain: $0.domain,
                    createdAt: $0.createdAt,
                    revision: $0.revision,
                    modifiedAt: $0.modifiedAt,
                    modifiedByDeviceID: $0.modifiedByDeviceID,
                    lastMutationID: $0.lastMutationID,
                    deletedAt: $0.deletedAt
                )
            }
        }

        guard let payload else { return }
        do {
            try await mutateWebsiteRemote(payload, kind: pending.kind)
            recordSuccessfulWebsiteSync(domain)
        } catch {
            recordFailedWebsiteSync(domain, error: error)
        }
    }

    private func notifyWebsitesChanged() {
        onWebsitesChanged?(domains)

        if canUsePremiumSync {
            let policyDomains = domains
            Task { @MainActor in
                await DeviceRegistryManager.shared.updateCurrentDeviceWebsitePolicy(domains: policyDomains)
            }
        }

        // Platform blockers are session-gated by BlockEnforcementManager.
        // Saved websites sync immediately, but they should not remain blocked
        // outside active Focus, Schedule, Accountability, or Family Lock state.
    }

    private func syncWebsiteToRemote(_ website: BlockedWebsite) {
        #if DEBUG
        if isUsingPreviewWebsitesForSyncRecoveryQA {
            recordSuccessfulWebsiteSync(website.domain)
            syncError = nil
            return
        }
        #endif

        recordPendingWebsiteSync(website.domain)

        Task { [weak self] in
            guard let self else { return }
            guard self.canUsePremiumSync else {
                self.recordSuccessfulWebsiteSync(website.domain)
                return
            }

            do {
                try await self.insertWebsiteRemote(website)
                self.recordSuccessfulWebsiteSync(website.domain)
                self.syncError = nil
            } catch {
                self.recordFailedWebsiteSync(website.domain, error: error)
            }
        }
    }

    private func upsertLocalWebsite(_ website: BlockedWebsite, preferRemoteRecord: Bool) {
        if let index = blockedWebsites.firstIndex(where: { $0.id == website.id }) {
            blockedWebsites[index] = website
        } else if let index = blockedWebsites.firstIndex(where: { $0.domain == website.domain }) {
            if preferRemoteRecord {
                blockedWebsites[index] = website
            }
        } else {
            blockedWebsites.insert(website, at: 0)
        }

        blockedWebsites = WebsiteSyncMutationPlanner.uniqueByDomain(blockedWebsites)
        saveLocalWebsites()
        notifyWebsitesChanged()
    }

    private func removeLocalWebsite(id: UUID?, domain: String?) {
        let normalizedDomain = domain.map(BlockedWebsite.normalizeDomain)
        let previousDomains = domains

        blockedWebsites.removeAll { website in
            if let id, website.id == id {
                return true
            }

            if let normalizedDomain, website.domain == normalizedDomain {
                return true
            }

            return false
        }

        saveLocalWebsites()
        if domains != previousDomains {
            recordWebsitePolicySnapshot(reason: .localChange)
        }
        notifyWebsitesChanged()
    }

    private func fetchRemoteWebsites(userId: UUID) async throws -> [BlockedWebsite] {
        try await supabase.client
            .from("blocked_websites")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    private func insertWebsiteRemote(_ website: BlockedWebsite) async throws {
        try await mutateWebsiteRemote(website, kind: .upsert)
    }

    private func deleteWebsiteRemote(userId: UUID, domain: String) async throws {
        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
        var website = pendingDeletedWebsiteRecords[normalizedDomain]

        if website == nil {
            let matches: [BlockedWebsite] = try await supabase.client
                .from("blocked_websites")
                .select()
                .eq("user_id", value: userId.uuidString)
                .eq("domain", value: normalizedDomain)
                .order("revision", ascending: false)
                .limit(1)
                .execute()
                .value
            website = matches.first
        }

        let payload = website ?? BlockedWebsite(
            userId: userId,
            domain: normalizedDomain
        )
        try await mutateWebsiteRemote(payload, kind: .delete)
    }

    private func mutateWebsiteRemote(
        _ payload: BlockedWebsite,
        kind: SyncMutationKind
    ) async throws {
        let domain = payload.domain
        let existingDescriptor = pendingWebsiteMutations[domain]
        let wasAlreadyPending = existingDescriptor != nil
        var descriptor = existingDescriptor
        if descriptor?.kind != kind {
            descriptor = SyncMutationDescriptor(
                recordID: payload.id,
                mutationID: UUID(),
                baseRevision: recordRevisions[domain] ?? payload.revision ?? 0,
                modifiedByDeviceID: DeviceInfo.currentSyncDeviceUUID,
                kind: kind
            )
        }

        guard var descriptor else { return }
        pendingWebsiteMutations[domain] = descriptor
        savePendingWebsiteMutations()

        for _ in 0..<3 {
            let result: SharedSyncMutationResult<BlockedWebsite> =
                try await SharedRecordMutationClient.mutate(
                    using: supabase,
                    rpc: "mutate_blocked_website",
                    descriptor: descriptor,
                    payload: payload
                )

            guard let authoritative = result.authoritativeRecord else {
                if result.outcome == .staleRevision {
                    throw SharedRecordMutationClientError.unresolvedConflict
                }
                pendingWebsiteMutations.removeValue(forKey: domain)
                savePendingWebsiteMutations()
                return
            }

            recordRevisions[authoritative.domain] = authoritative.revision ?? 0

            switch result.outcome {
            case .applied, .alreadyApplied:
                pendingWebsiteMutations.removeValue(forKey: domain)
                pendingDeletedWebsiteRecords.removeValue(forKey: domain)
                savePendingWebsiteMutations()
                savePendingDeletedWebsiteRecords()
                reconcileAuthoritativeWebsite(authoritative)
                return

            case .staleRevision:
                if StaleRevisionPolicy.shouldAcceptRemote(
                    isLocallyDirty: wasAlreadyPending,
                    remoteIsDeleted: authoritative.deletedAt != nil
                ) {
                    pendingWebsiteMutations.removeValue(forKey: domain)
                    pendingDeletedWebsiteRecords.removeValue(forKey: domain)
                    savePendingWebsiteMutations()
                    savePendingDeletedWebsiteRecords()
                    if authoritative.deletedAt != nil {
                        removeLocalWebsite(
                            id: authoritative.id,
                            domain: authoritative.domain
                        )
                    } else {
                        reconcileAuthoritativeWebsite(authoritative)
                    }
                    return
                }

                descriptor = descriptor.rebased(
                    on: authoritative.revision ?? 0
                )
                pendingWebsiteMutations[domain] = descriptor
                savePendingWebsiteMutations()
            }
        }

        throw SharedRecordMutationClientError.unresolvedConflict
    }

    private func reconcileAuthoritativeWebsite(_ website: BlockedWebsite) {
        if website.deletedAt != nil {
            removeLocalWebsite(id: website.id, domain: website.domain)
        } else {
            upsertLocalWebsite(website, preferRemoteRecord: true)
        }
    }

    private func processPendingRemoteDeletes(userId: UUID) async throws {
        guard !pendingRemoteDeleteDomains.isEmpty else { return }

        var firstSyncError: Error?
        for domain in pendingRemoteDeleteDomains.sorted() {
            recordPendingWebsiteSync(domain)
            do {
                try await deleteWebsiteRemote(userId: userId, domain: domain)
                pendingRemoteDeleteDomains.remove(domain)
                savePendingRemoteDeleteDomains()
                recordSuccessfulWebsiteSync(domain)
            } catch {
                recordFailedWebsiteSync(domain, error: error)
                if firstSyncError == nil {
                    firstSyncError = error
                }
            }
        }

        if let firstSyncError {
            throw firstSyncError
        }
    }

    private func recordPendingWebsiteSync(_ domain: String) {
        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
        pendingWebsiteSyncDomains.insert(normalizedDomain)
        failedWebsiteSyncDomains.remove(normalizedDomain)
    }

    private func recordSuccessfulWebsiteSync(_ domain: String) {
        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
        pendingWebsiteSyncDomains.remove(normalizedDomain)
        failedWebsiteSyncDomains.remove(normalizedDomain)
        pendingWebsiteMutations.removeValue(forKey: normalizedDomain)
        pendingDeletedWebsiteRecords.removeValue(forKey: normalizedDomain)
        savePendingWebsiteMutations()
        savePendingDeletedWebsiteRecords()
        rememberSyncedDomains([normalizedDomain])

        if failedWebsiteSyncDomains.isEmpty {
            syncError = nil
        }

        lastSyncedAt = Date()
        recordWebsitePolicySnapshot(reason: .syncSaved)
    }

    private func rememberSyncedDomains(_ domains: [String]) {
        let normalized = domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty }
        guard !normalized.isEmpty else { return }
        previouslySyncedDomains.formUnion(normalized)
        savePreviouslySyncedDomains()
    }

    private func savePreviouslySyncedDomains() {
        guard let data = try? JSONEncoder().encode(Array(previouslySyncedDomains).sorted()) else { return }
        UserDefaults.standard.set(data, forKey: Self.previouslySyncedDomainsKey)
    }

    private func loadPreviouslySyncedDomains() {
        guard let data = UserDefaults.standard.data(forKey: Self.previouslySyncedDomainsKey),
              let domains = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }
        previouslySyncedDomains = Set(domains.map(BlockedWebsite.normalizeDomain))
    }

    private func recordFailedWebsiteSync(_ domain: String, error: Error) {
        #if DEBUG
        guard !isUsingPreviewWebsitesForSyncRecoveryQA else {
            syncError = nil
            return
        }
        #endif

        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
        pendingWebsiteSyncDomains.insert(normalizedDomain)
        failedWebsiteSyncDomains.insert(normalizedDomain)
        syncError = error
    }

    private func domainSummary(_ domains: Set<String>) -> String {
        let sortedDomains = domains.sorted()

        switch sortedDomains.count {
        case 0:
            return "Website changes"
        case 1:
            return sortedDomains[0]
        case 2:
            return "\(sortedDomains[0]) and \(sortedDomains[1])"
        default:
            return "\(sortedDomains[0]) and \(sortedDomains.count - 1) other domains"
        }
    }

    private func recordWebsitePolicySnapshot(reason: WebsitePolicySnapshotRecord.Reason) {
        let snapshot = WebsitePolicySnapshotRecord(reason: reason, domains: domains)

        if let latest = websitePolicySnapshotHistory.first,
           latest.fingerprint == snapshot.fingerprint,
           latest.reason == snapshot.reason {
            return
        }

        websitePolicySnapshotHistory.insert(snapshot, at: 0)
        websitePolicySnapshotHistory = Array(websitePolicySnapshotHistory.prefix(Self.websitePolicySnapshotHistoryLimit))
        saveWebsitePolicySnapshotHistory()
    }

    private var canUsePremiumSync: Bool {
        supabase.isAuthenticated && premium.canUsePremiumSync
    }

    private var mutationUserId: UUID? {
        supabase.currentUserId ?? PremiumEntitlementCacheStore.load()?.userId
    }

    private func requirePremiumSyncEntitlement() throws {
        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            throw SyncCoordinatorError.premiumRequired
        }
    }
}
