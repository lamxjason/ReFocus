import Foundation
import Combine

/// Coordinates all sync managers - subscribes/unsubscribes based on authentication state
@MainActor
final class SyncCoordinator: ObservableObject {
    static let shared = SyncCoordinator()

    // MARK: - Published State

    @Published private(set) var isFullySynced: Bool = false
    @Published private(set) var syncStatus: SyncStatus = .disconnected

    enum SyncStatus: String {
        case disconnected = "Disconnected"
        case connecting = "Connecting..."
        case synced = "Synced"
        case error = "Sync Error"
    }

    // MARK: - Dependencies

    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var syncTask: Task<Void, Never>?

    /// Which account the on-device sync caches belong to. Compared on every
    /// sync entry so one account's data never leaks into another's.
    private static let cacheOwnerKey = "syncCacheOwnerUserId"

    private init() {
        // Paid sync requires both a signed-in account and an active subscription.
        Publishers.CombineLatest(
            supabase.$isAuthenticated.removeDuplicates(),
            premium.$isPremium.removeDuplicates()
        )
            .sink { [weak self] isAuthenticated, isPremium in
                self?.syncTask?.cancel()
                self?.syncTask = Task { @MainActor in
                    if self?.canSyncNow(authenticated: isAuthenticated, premium: isPremium) == true {
                        do {
                            try await self?.subscribeAll()
                        } catch {
                            Log.Sync.error("Paid sync subscription error", error: error)
                            self?.syncStatus = .error
                            self?.isFullySynced = false
                        }
                    } else {
                        await self?.unsubscribeAll(cancelActiveTask: false)
                    }
                }
            }
            .store(in: &cancellables)
    }

    deinit {
        syncTask?.cancel()
        // Note: cancellables are automatically cleaned up when the object is deallocated
    }

    // MARK: - Subscribe All

    /// Subscribe all sync managers to realtime updates
    func subscribeAll() async throws {
        guard supabase.isAuthenticated else {
            syncStatus = .disconnected
            isFullySynced = false
            throw SupabaseError.notAuthenticated
        }
        try requirePremiumSyncEntitlement()
        try reconcileCacheOwnership()

        syncStatus = .connecting
        isFullySynced = false

        do {
            // Subscribe all managers in parallel.
            async let websitesSub: () = WebsiteSyncManager.shared.subscribe()
            async let timerSub: () = TimerSyncManager.shared.subscribe()
            async let modesSub: () = FocusModeSyncManager.shared.subscribe()
            async let schedulesSub: () = ScheduleSyncManager.shared.subscribe()
            async let settingsSub: () = UserSettingsSyncManager.shared.subscribe()
            async let statsSub: () = UserStatsSyncManager.shared.subscribe()
            async let accountabilitySub: () = AccountabilityManager.shared.subscribe()
            async let devicesSub: () = DeviceRegistryManager.shared.subscribe()

            // Wait for all subscriptions and device registration before reporting synced.
            _ = try await (websitesSub, timerSub, modesSub, schedulesSub, settingsSub, statsSub, accountabilitySub, devicesSub)
            try await DeviceRegistryManager.shared.registerCurrentDevice()

            syncStatus = .synced
            isFullySynced = true

            Log.Sync.info("All managers subscribed successfully")
        } catch {
            Log.Sync.error("Subscription error", error: error)
            syncStatus = .error
            isFullySynced = false
            throw error
        }
    }

    /// Unsubscribe all sync managers
    func unsubscribeAll() async {
        await unsubscribeAll(cancelActiveTask: true)
    }

    private func unsubscribeAll(cancelActiveTask: Bool) async {
        if cancelActiveTask {
            syncTask?.cancel()
            syncTask = nil
        }

        await WebsiteSyncManager.shared.unsubscribe()
        await TimerSyncManager.shared.unsubscribe()
        await FocusModeSyncManager.shared.unsubscribe()
        await ScheduleSyncManager.shared.unsubscribe()
        await UserSettingsSyncManager.shared.unsubscribe()
        await UserStatsSyncManager.shared.unsubscribe()
        await AccountabilityManager.shared.unsubscribe()
        await DeviceRegistryManager.shared.unsubscribe()
        if !DeviceRegistryManager.shared.isUsingPreviewDevicesForQA {
            DeviceRegistryManager.shared.clearLocalState()
        }

        syncStatus = .disconnected
        isFullySynced = false

        Log.Sync.info("All managers unsubscribed")
    }

    // MARK: - Manual Sync

    /// Prepare this signed-in device for paid cross-device sync.
    /// This is the recovery path used after sign-in, premium activation, and manual retry.
    @discardableResult
    func bootstrapDeviceSync() async throws -> Bool {
        guard supabase.isAuthenticated else {
            syncStatus = .disconnected
            isFullySynced = false
            throw SupabaseError.notAuthenticated
        }
        try requirePremiumSyncEntitlement()

        syncTask?.cancel()
        syncTask = nil
        syncStatus = .connecting
        isFullySynced = false

        do {
            // Must run BEFORE pushAllLocalData: a previous account's cached
            // data must never be uploaded into this account.
            try reconcileCacheOwnership()
            // Pull remote truth first so local caches cannot resurrect
            // deletes, then push only true local-only rows.
            try await WebsiteSyncManager.shared.fetchWebsites()
            try await FocusModeSyncManager.shared.fetchModes()
            try await ScheduleSyncManager.shared.fetchSchedules()
            try await pushAllLocalData()
            try await subscribeAll()
            return true
        } catch {
            Log.Sync.error("Device sync bootstrap error", error: error)
            syncStatus = .error
            isFullySynced = false
            throw error
        }
    }

    /// Force refresh all synced data
    func refreshAll() async {
        guard supabase.isAuthenticated, premium.isPremium else { return }

        // Refresh stats (calculated server-side)
        await UserStatsSyncManager.shared.refresh()
        try? await DeviceRegistryManager.shared.registerCurrentDevice()
        // Replay offline mutations and pull latest cloud truth.
        try? await WebsiteSyncManager.shared.retryPendingWebsiteMutations()
        try? await WebsiteSyncManager.shared.fetchWebsites()
        try? await FocusModeSyncManager.shared.retryPendingModeMutations()
        try? await FocusModeSyncManager.shared.fetchModes()
        try? await ScheduleSyncManager.shared.retryPendingScheduleMutations()
        try? await ScheduleSyncManager.shared.fetchSchedules()
        try? await TimerSyncManager.shared.fetchCurrentState()
        try? await UserSettingsSyncManager.shared.fetchSettings()
        await FocusSessionSyncManager.shared.fetchAllSessions()
    }

    /// Push all local data to server (for initial sync)
    func pushAllLocalData() async throws {
        guard supabase.isAuthenticated else { return }
        try requirePremiumSyncEntitlement()

        try await WebsiteSyncManager.shared.pushAllLocalWebsites()
        try await FocusModeSyncManager.shared.pushAllModes()
        try await ScheduleSyncManager.shared.pushAllSchedules()
        try await DeviceRegistryManager.shared.registerCurrentDevice()

        Log.Sync.info("Pushed all local data to server")
    }

    // MARK: - Cross-Account Safety

    /// If a different account signs in on this device, wipe every sync
    /// manager's local caches and pending queues first. Otherwise the new
    /// account inherits (and uploads) the previous account's data, and the
    /// previous account's queued deletes fire against the new account's rows.
    /// Sign-out alone deliberately clears nothing — local blocking keeps
    /// working for a signed-out user, and the same account signing back in
    /// keeps its cache.
    private func reconcileCacheOwnership() throws {
        let userId = try supabase.requireUserId()
        let defaults = UserDefaults.standard
        let previousOwner = defaults.string(forKey: Self.cacheOwnerKey)

        if let previousOwner, previousOwner != userId.uuidString {
            WebsiteSyncManager.shared.clearLocalStateForAccountChange()
            FocusModeSyncManager.shared.clearLocalStateForAccountChange()
            ScheduleSyncManager.shared.clearLocalStateForAccountChange()
            TimerSyncManager.shared.clearLocalStateForAccountChange()
            UserSettingsSyncManager.shared.clearLocalStateForAccountChange()
            UserStatsSyncManager.shared.clearLocalStateForAccountChange()
            FocusSessionSyncManager.shared.clearLocalStateForAccountChange()
            HardModeManager.shared.clearLocalStateForAccountChange()
            RegretPreventionManager.shared.clearLocalStateForAccountChange()
            if !DeviceRegistryManager.shared.isUsingPreviewDevicesForQA {
                DeviceRegistryManager.shared.clearLocalState()
            }
            Log.Sync.info("Cleared previous account's local sync caches before syncing new account")
        }

        defaults.set(userId.uuidString, forKey: Self.cacheOwnerKey)
    }

    private func canSyncNow(authenticated isAuthenticated: Bool, premium isPremium: Bool) -> Bool {
        isAuthenticated && isPremium
    }

    private func requirePremiumSyncEntitlement() throws {
        guard premium.isPremium else {
            syncStatus = .disconnected
            isFullySynced = false
            throw SyncCoordinatorError.premiumRequired
        }
    }
}

enum SyncCoordinatorError: LocalizedError {
    case premiumRequired

    var errorDescription: String? {
        switch self {
        case .premiumRequired:
            return "An active yearly plan is required to sync across devices."
        }
    }
}
