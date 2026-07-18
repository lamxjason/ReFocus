import Foundation
import Supabase
import Combine

/// Syncs focus modes across devices via Supabase Realtime
/// App selections (FamilyActivitySelection) remain device-local
@MainActor
final class FocusModeSyncManager: ObservableObject {
    static let shared = FocusModeSyncManager()

    // MARK: - Published State

    @Published private(set) var isConnected: Bool = false
    @Published private(set) var syncError: Error?
    @Published private(set) var lastSyncedAt: Date?
    @Published private(set) var pendingModeSyncIds: Set<UUID> = []
    @Published private(set) var failedModeSyncIds: Set<UUID> = []
    @Published private(set) var pendingRemoteDeleteModeIds: Set<UUID> = []

    // MARK: - Private

    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private var modeManager: FocusModeManager { FocusModeManager.shared }
    private static let pendingRemoteDeleteModeIdsKey = "pendingRemoteFocusModeDeletes"
    private static let previouslySyncedModeIdsKey = "previouslySyncedFocusModeIds"
    private var previouslySyncedModeIds: Set<UUID> = []

    private init() {
        loadPendingRemoteDeleteModeIds()
        loadPreviouslySyncedModeIds()
    }

    // MARK: - Computed Properties

    var canAttemptPremiumSync: Bool {
        canUsePremiumSync
    }

    var focusModes: [FocusMode] {
        modeManager.modes
    }

    var hasPendingModeSync: Bool {
        !pendingModeSyncIds.isEmpty || !pendingRemoteDeleteModeIds.isEmpty
    }

    var hasModeSyncFailure: Bool {
        !failedModeSyncIds.isEmpty || hasVisibleSyncError
    }

    var modeSyncIssueSummary: String {
        if !failedModeSyncIds.isEmpty {
            return modeSummary(failedModeSyncIds)
        }

        if !pendingRemoteDeleteModeIds.isEmpty {
            return modeSummary(pendingRemoteDeleteModeIds)
        }

        if !pendingModeSyncIds.isEmpty {
            return modeSummary(pendingModeSyncIds)
        }

        return "Routine changes"
    }

    // MARK: - Subscription

    /// Subscribe to mode changes for the current user
    func subscribe() async throws {
        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()

        // First, sync modes from server
        await syncFromServer(userId: userId)

        // Then subscribe to realtime changes
        let channel = supabase.client.realtimeV2.channel("focus-modes-\(userId.uuidString)")

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "focus_modes",
            filter: .eq("user_id", value: userId)
        )

        try await channel.subscribeWithError()

        guard self.subscriptionID == subscriptionID else {
            await channel.unsubscribe()
            return
        }

        realtimeTask = Task { [weak self] in
            for await change in changes {
                await self?.handleRealtimeChange(change)
            }
        }

        realtimeChannel = channel
        isConnected = true
    }

    /// Unsubscribe from realtime updates
    func unsubscribe() async {
        subscriptionID = UUID()
        realtimeTask?.cancel()
        realtimeTask = nil
        await realtimeChannel?.unsubscribe()
        realtimeChannel = nil
        isConnected = false
    }

    // MARK: - Sync Operations

    /// Push a new mode to the server
    func pushMode(_ mode: FocusMode) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        recordPendingModeSync(mode.id)
        do {
            try await upsertModeRemote(mode, userId: userId)
            recordSuccessfulModeSync(mode.id)
            lastSyncedAt = Date()
        } catch {
            recordFailedModeSync(mode.id, error: error)
            throw error
        }
    }

    /// Push updated mode to the server
    func updateMode(_ mode: FocusMode) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        recordPendingModeSync(mode.id)
        do {
            try await updateModeRemote(mode, userId: userId)
            recordSuccessfulModeSync(mode.id)
            lastSyncedAt = Date()
        } catch {
            recordFailedModeSync(mode.id, error: error)
            throw error
        }
    }

    /// Delete mode from server
    func deleteMode(_ mode: FocusMode) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        pendingRemoteDeleteModeIds.insert(mode.id)
        savePendingRemoteDeleteModeIds()
        recordPendingModeSync(mode.id)

        do {
            try await deleteModeRemote(id: mode.id, userId: userId)
            pendingRemoteDeleteModeIds.remove(mode.id)
            savePendingRemoteDeleteModeIds()
            recordSuccessfulModeSync(mode.id)
            lastSyncedAt = Date()
        } catch {
            recordFailedModeSync(mode.id, error: error)
            throw error
        }
    }

    /// Pull cloud truth for routines before any local push can resurrect deletes.
    func fetchModes() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        await syncFromServer(userId: userId)
    }

    /// Full sync - push local modes that still belong on the server.
    func pushAllModes() async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        var firstSyncError: Error?
        do {
            try await processPendingRemoteDeletes(userId: userId)
        } catch {
            firstSyncError = error
        }

        let remoteIds: Set<UUID>
        let didFetchRemote: Bool
        do {
            let remoteRecords: [FocusModeRecord] = try await supabase.client
                .from("focus_modes")
                .select()
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value
            remoteIds = Set(remoteRecords.map(\.id))
            rememberSyncedModeIds(remoteIds)
            didFetchRemote = true
        } catch {
            remoteIds = []
            didFetchRemote = false
            if firstSyncError == nil {
                firstSyncError = error
            }
        }

        let localIds = modeManager.modes.map(\.id)
        let localOnlyIds = Set(
            IdentifiableSyncMutationPlanner.localOnlyIdsForPush(
                localIds: localIds,
                remoteIds: didFetchRemote ? remoteIds : previouslySyncedModeIds,
                previouslySyncedIds: previouslySyncedModeIds,
                pendingRemoteDeleteIds: pendingRemoteDeleteModeIds,
                pendingSyncIds: pendingModeSyncIds
            )
        )
        // When cloud truth is unavailable, only retry known pending/failed rows —
        // never treat stale local copies as still present remotely.
        let pushIds: Set<UUID> = didFetchRemote
            ? localOnlyIds.union(remoteIds.intersection(Set(localIds)))
            : localOnlyIds.union(pendingModeSyncIds).union(failedModeSyncIds)

        for mode in modeManager.modes where pushIds.contains(mode.id) {
            recordPendingModeSync(mode.id)
            do {
                try await upsertModeRemote(mode, userId: userId)
                rememberSyncedModeIds([mode.id])
                recordSuccessfulModeSync(mode.id)
            } catch {
                recordFailedModeSync(mode.id, error: error)
                if firstSyncError == nil {
                    firstSyncError = error
                }
            }
        }

        lastSyncedAt = Date()

        if let firstSyncError {
            throw firstSyncError
        }
    }

    /// Retry queued routine mutations that could not reach Supabase earlier.
    func retryPendingModeMutations() async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        var firstSyncError: Error?
        do {
            try await processPendingRemoteDeletes(userId: userId)
        } catch {
            firstSyncError = error
        }

        do {
            try await pushAllModes()
        } catch {
            if firstSyncError == nil {
                firstSyncError = error
            }
        }

        if let firstSyncError {
            throw firstSyncError
        }
    }

    // MARK: - Private Methods

    private func syncFromServer(userId: UUID) async {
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

            let remoteRecords: [FocusModeRecord] = try await supabase.client
                .from("focus_modes")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("created_at", ascending: true)
                .execute()
                .value
            let response = remoteRecords.filter { !pendingRemoteDeleteModeIds.contains($0.id) }

            rememberSyncedModeIds(response.map(\.id))
            await mergeServerModes(response)
            lastSyncedAt = Date()
        } catch {
            syncError = error
            print("FocusModeSyncManager: Failed to sync from server: \(error)")
        }
    }

    private func mergeServerModes(_ serverRecords: [FocusModeRecord]) async {
        let localModes = modeManager.modes
        let serverIds = Set(serverRecords.map(\.id))

        for mode in localModes {
            let keep = IdentifiableSyncMutationPlanner.shouldRetainLocal(
                id: mode.id,
                remoteIds: serverIds,
                previouslySyncedIds: previouslySyncedModeIds,
                pendingRemoteDeleteIds: pendingRemoteDeleteModeIds,
                pendingSyncIds: pendingModeSyncIds
            )
            if !keep {
                modeManager.deleteModeFromSync(id: mode.id)
            }
        }

        let survivingLocal = modeManager.modes

        for record in serverRecords {
            if let localIndex = survivingLocal.firstIndex(where: { $0.id == record.id }) {
                // Update existing mode, but preserve local app selection
                var updatedMode = record.toFocusMode()
                #if os(iOS)
                updatedMode.appSelectionData = survivingLocal[localIndex].appSelectionData
                #endif
                modeManager.upsertModeFromSync(updatedMode)
            } else {
                // New mode from server
                modeManager.upsertModeFromSync(record.toFocusMode())
            }
        }

        let localOnlyIds = IdentifiableSyncMutationPlanner.localOnlyIdsForPush(
            localIds: modeManager.modes.map(\.id),
            remoteIds: serverIds,
            previouslySyncedIds: previouslySyncedModeIds,
            pendingRemoteDeleteIds: pendingRemoteDeleteModeIds,
            pendingSyncIds: pendingModeSyncIds
        )

        for id in localOnlyIds {
            guard let mode = modeManager.modes.first(where: { $0.id == id }) else { continue }
            do {
                try await pushMode(mode)
            } catch {
                Log.Sync.error("Failed to push local-only focus mode", error: error)
            }
        }
    }

    private func handleRealtimeChange(_ change: AnyAction) async {
        switch change {
        case .insert(let action):
            if let record = try? action.decodeRecord(as: FocusModeRecord.self, decoder: JSONDecoder()) {
                guard !pendingRemoteDeleteModeIds.contains(record.id) else { return }

                // Only add if not already present
                rememberSyncedModeIds([record.id])
                if !modeManager.modes.contains(where: { $0.id == record.id }) {
                    modeManager.upsertModeFromSync(record.toFocusMode())
                }
            }

        case .update(let action):
            if let record = try? action.decodeRecord(as: FocusModeRecord.self, decoder: JSONDecoder()) {
                guard !pendingRemoteDeleteModeIds.contains(record.id) else { return }

                rememberSyncedModeIds([record.id])
                if let existingIndex = modeManager.modes.firstIndex(where: { $0.id == record.id }) {
                    var updatedMode = record.toFocusMode()
                    // Preserve local app selection
                    #if os(iOS)
                    updatedMode.appSelectionData = modeManager.modes[existingIndex].appSelectionData
                    #endif
                    modeManager.upsertModeFromSync(updatedMode)
                }
            }

        case .delete(let action):
            let oldRecord = action.oldRecord
            if let idString = oldRecord["id"]?.stringValue,
               let id = UUID(uuidString: idString) {
                if pendingRemoteDeleteModeIds.remove(id) != nil {
                    savePendingRemoteDeleteModeIds()
                    recordSuccessfulModeSync(id)
                }
                rememberSyncedModeIds([id])
                modeManager.deleteModeFromSync(id: id)
            }
        }
    }

    /// Cross-account safety: drop the previous account's sync queues and
    /// locally cached modes so a different signed-in account neither
    /// inherits, uploads, nor deletes data it doesn't own.
    func clearLocalStateForAccountChange() {
        pendingModeSyncIds = []
        failedModeSyncIds = []
        pendingRemoteDeleteModeIds = []
        previouslySyncedModeIds = []
        lastSyncedAt = nil
        syncError = nil
        UserDefaults.standard.removeObject(forKey: Self.pendingRemoteDeleteModeIdsKey)
        UserDefaults.standard.removeObject(forKey: Self.previouslySyncedModeIdsKey)
        FocusModeManager.shared.resetForAccountChange()
    }

    private func rememberSyncedModeIds(_ ids: some Sequence<UUID>) {
        previouslySyncedModeIds.formUnion(ids)
        savePreviouslySyncedModeIds()
    }

    private func savePreviouslySyncedModeIds() {
        let ids = previouslySyncedModeIds.map(\.uuidString).sorted()
        guard let data = try? JSONEncoder().encode(ids) else { return }
        UserDefaults.standard.set(data, forKey: Self.previouslySyncedModeIdsKey)
    }

    private func loadPreviouslySyncedModeIds() {
        guard let data = UserDefaults.standard.data(forKey: Self.previouslySyncedModeIdsKey),
              let idStrings = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }
        previouslySyncedModeIds = Set(idStrings.compactMap(UUID.init(uuidString:)))
    }

    private func savePendingRemoteDeleteModeIds() {
        let ids = pendingRemoteDeleteModeIds.map(\.uuidString).sorted()
        guard let data = try? JSONEncoder().encode(ids) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingRemoteDeleteModeIdsKey)
    }

    private func loadPendingRemoteDeleteModeIds() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingRemoteDeleteModeIdsKey),
              let idStrings = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }

        pendingRemoteDeleteModeIds = Set(idStrings.compactMap(UUID.init(uuidString:)))
        pendingModeSyncIds.formUnion(pendingRemoteDeleteModeIds)
    }

    private func upsertModeRemote(_ mode: FocusMode, userId: UUID) async throws {
        let record = FocusModeRecord(from: mode, userId: userId)

        try await supabase.client.from("focus_modes")
            .upsert(record, onConflict: "id")
            .execute()
    }

    private func updateModeRemote(_ mode: FocusMode, userId: UUID) async throws {
        let record = FocusModeRecord(from: mode, userId: userId)

        try await supabase.client.from("focus_modes")
            .update(record)
            .eq("id", value: mode.id.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()
    }

    private func deleteModeRemote(id: UUID, userId: UUID) async throws {
        try await supabase.client.from("focus_modes")
            .delete()
            .eq("id", value: id.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()
    }

    private func processPendingRemoteDeletes(userId: UUID) async throws {
        guard !pendingRemoteDeleteModeIds.isEmpty else { return }

        var firstSyncError: Error?
        for id in pendingRemoteDeleteModeIds.sorted(by: { $0.uuidString < $1.uuidString }) {
            recordPendingModeSync(id)
            do {
                try await deleteModeRemote(id: id, userId: userId)
                pendingRemoteDeleteModeIds.remove(id)
                savePendingRemoteDeleteModeIds()
                recordSuccessfulModeSync(id)
            } catch {
                recordFailedModeSync(id, error: error)
                if firstSyncError == nil {
                    firstSyncError = error
                }
            }
        }

        if let firstSyncError {
            throw firstSyncError
        }
    }

    private func recordPendingModeSync(_ id: UUID) {
        pendingModeSyncIds.insert(id)
        failedModeSyncIds.remove(id)
    }

    private func recordSuccessfulModeSync(_ id: UUID) {
        pendingModeSyncIds.remove(id)
        failedModeSyncIds.remove(id)
        rememberSyncedModeIds([id])

        if failedModeSyncIds.isEmpty {
            syncError = nil
        }
    }

    private func recordFailedModeSync(_ id: UUID, error: Error) {
        pendingModeSyncIds.remove(id)
        failedModeSyncIds.insert(id)
        syncError = error
    }

    private var hasVisibleSyncError: Bool {
        guard let syncError else { return false }
        return !isPremiumRequiredError(syncError)
    }

    private func isPremiumRequiredError(_ error: Error) -> Bool {
        guard let coordinatorError = error as? SyncCoordinatorError else { return false }

        switch coordinatorError {
        case .premiumRequired:
            return true
        }
    }

    private func modeSummary(_ ids: Set<UUID>) -> String {
        let names = ids.compactMap { id in
            modeManager.modes
                .first { $0.id == id }?
                .name
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
            .filter { !$0.isEmpty }
            .sorted()

        switch ids.count {
        case 0:
            return "Routine changes"
        case 1:
            return names.first ?? "Deleted routine"
        case 2:
            if names.count == 2 {
                return "\(names[0]) and \(names[1])"
            }
            return "2 routines"
        default:
            if let firstName = names.first {
                return "\(firstName) and \(ids.count - 1) other routines"
            }
            return "\(ids.count) routines"
        }
    }

    private var canUsePremiumSync: Bool {
        supabase.isAuthenticated && premium.isPremium
    }

    private func requirePremiumSyncEntitlement() throws {
        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            throw SyncCoordinatorError.premiumRequired
        }
    }
}

// MARK: - Database Record

/// Supabase row representation of FocusMode
struct FocusModeRecord: Codable {
    let id: UUID
    let userId: UUID
    let name: String
    let icon: String
    let color: String
    let durationSeconds: Int
    let isStrictMode: Bool
    let websiteDomains: [String]
    let themeGradientPrimary: String?
    let themeGradientSecondary: String?
    let createdAt: Date
    let lastUsedAt: Date?
    let deviceId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case icon
        case color
        case durationSeconds = "duration_seconds"
        case isStrictMode = "is_strict_mode"
        case websiteDomains = "website_domains"
        case themeGradientPrimary = "theme_gradient_primary"
        case themeGradientSecondary = "theme_gradient_secondary"
        case createdAt = "created_at"
        case lastUsedAt = "last_used_at"
        case deviceId = "device_id"
    }

    init(from mode: FocusMode, userId: UUID) {
        self.id = mode.id
        self.userId = userId
        self.name = mode.name
        self.icon = mode.icon
        self.color = mode.color
        self.durationSeconds = Int(mode.duration)
        self.isStrictMode = mode.isStrictMode
        self.websiteDomains = mode.websiteDomains
        self.themeGradientPrimary = mode.themeGradient?.primaryHex
        self.themeGradientSecondary = mode.themeGradient?.secondaryHex
        self.createdAt = mode.createdAt
        self.lastUsedAt = mode.lastUsedAt
        self.deviceId = DeviceInfo.currentDeviceId
    }

    func toFocusMode() -> FocusMode {
        FocusMode(
            id: id,
            name: name,
            icon: icon,
            color: color,
            themeGradient: themeGradientPrimary.flatMap { ThemeGradient.from(hex: $0) },
            duration: TimeInterval(durationSeconds),
            isStrictMode: isStrictMode,
            websiteDomains: websiteDomains
        )
    }
}
