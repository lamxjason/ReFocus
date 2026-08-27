import Foundation
import Supabase
import Combine

/// Syncs user settings (strict mode, preferences) across devices via Supabase Realtime
@MainActor
final class UserSettingsSyncManager: ObservableObject {
    static let shared = UserSettingsSyncManager()

    // MARK: - Published State

    @Published private(set) var settings: UserSettings?
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var syncError: Error?
    @Published private(set) var lastSyncedAt: Date?

    // MARK: - Computed Properties

    var isStrictModeEnabled: Bool {
        settings?.isStrictModeEnabled ?? false
    }

    var minimumCommitmentMinutes: Int {
        settings?.minimumCommitmentMinutes ?? 5
    }

    var exitsUsedThisMonth: Int {
        settings?.exitsUsedThisMonth ?? 0
    }

    var weeklyGoalHours: Double {
        settings?.weeklyGoalHours ?? 10.0
    }

    // MARK: - Private

    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    private var subscribedUserID: UUID?
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private static let localStorageKey = "localUserSettings"
    private static let pendingMutationKey = "pendingUserSettingsMutation"
    private static let authoritativeSnapshotKey = "authoritativeUserSettingsSnapshot"
    private var pendingSettingsMutation: SyncMutationDescriptor?
    private var lastAuthoritativeSnapshot: UserSettingsPreferenceSnapshot?

    private init() {
        loadLocalSettings()
        loadPendingMutation()
        loadAuthoritativeSnapshot()
    }

    // MARK: - Subscription

    /// Subscribe to settings changes for the current user
    func subscribe() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        if isConnected, subscribedUserID == userId {
            await syncFromServer(userId: userId)
            return
        }

        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        let channel = supabase.client.realtimeV2.channel("user-settings-\(userId.uuidString)")

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "user_settings",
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
        subscribedUserID = userId
        isConnected = true

        await syncFromServer(userId: userId)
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

    /// Pull the latest settings row (reconnect / manual refresh).
    func fetchSettings() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        await syncFromServer(userId: userId)
    }

    /// Cross-account safety: drop the previous account's cached settings so
    /// a different signed-in account neither sees nor writes against them.
    func clearLocalStateForAccountChange() {
        settings = nil
        pendingSettingsMutation = nil
        lastAuthoritativeSnapshot = nil
        subscribedUserID = nil
        lastSyncedAt = nil
        syncError = nil
        UserDefaults.standard.removeObject(forKey: Self.localStorageKey)
        UserDefaults.standard.removeObject(forKey: Self.pendingMutationKey)
        UserDefaults.standard.removeObject(forKey: Self.authoritativeSnapshotKey)
    }

    // MARK: - Private Methods

    private func createInitialSettings(strictModeEnabled: Bool = false) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        let newSettings = UserSettings(
            id: UUID(),
            userId: userId,
            isStrictModeEnabled: strictModeEnabled,
            minimumCommitmentMinutes: 5,
            exitsUsedThisMonth: 0,
            monthStartDate: Calendar.current.startOfMonth(for: Date()) ?? Date(),
            weeklyGoalHours: 10.0,
            createdAt: Date(),
            updatedAt: Date()
        )

        // Optimistic local state remains usable offline; the stable mutation
        // descriptor below is replayed until the server acknowledges it.
        settings = newSettings
        saveLocalSettings()
        try await mutateSettingsRemote(newSettings)
        lastSyncedAt = Date()
    }

    private func pushSettings(_ updatedSettings: UserSettings) async throws {
        try requirePremiumSyncEntitlement()
        var settingsToSave = updatedSettings
        settingsToSave.updatedAt = Date()

        settings = settingsToSave
        saveLocalSettings()
        try await mutateSettingsRemote(settingsToSave)
        lastSyncedAt = Date()
    }

    private func mutateSettingsRemote(_ payload: UserSettings) async throws {
        var descriptor = pendingSettingsMutation
        if descriptor?.recordID != payload.id || descriptor?.kind != .upsert {
            descriptor = SyncMutationDescriptor(
                recordID: payload.id,
                mutationID: UUID(),
                baseRevision: payload.revision ?? settings?.revision ?? 0,
                modifiedByDeviceID: DeviceInfo.currentSyncDeviceUUID,
                kind: .upsert
            )
        }

        guard var descriptor else { return }
        pendingSettingsMutation = descriptor
        savePendingMutation()

        for _ in 0..<3 {
            let result: SharedSyncMutationResult<UserSettings> =
                try await SharedRecordMutationClient.mutate(
                    using: supabase,
                    rpc: "mutate_user_settings",
                    descriptor: descriptor,
                    payload: UserSettingsMutationPayloadPlanner.patch(
                        from: lastAuthoritativeSnapshot,
                        to: payload.preferenceSnapshot
                    )
                )

            guard let authoritative = result.authoritativeRecord else {
                if result.outcome == .staleRevision {
                    throw SharedRecordMutationClientError.unresolvedConflict
                }
                pendingSettingsMutation = nil
                savePendingMutation()
                return
            }

            switch result.outcome {
            case .applied, .alreadyApplied:
                pendingSettingsMutation = nil
                savePendingMutation()
                if authoritative.deletedAt == nil {
                    adoptAuthoritative(authoritative)
                } else {
                    settings = nil
                    lastAuthoritativeSnapshot = nil
                    saveAuthoritativeSnapshot()
                    saveLocalSettings()
                }
                syncError = nil
                lastSyncedAt = Date()
                return

            case .staleRevision:
                guard authoritative.deletedAt == nil else {
                    pendingSettingsMutation = nil
                    savePendingMutation()
                    settings = nil
                    saveLocalSettings()
                    return
                }

                descriptor = descriptor.rebased(
                    on: authoritative.revision ?? 0
                )
                pendingSettingsMutation = descriptor
                savePendingMutation()
            }
        }

        throw SharedRecordMutationClientError.unresolvedConflict
    }

    private func syncFromServer(userId: UUID) async {
        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            return
        }

        do {
            let response: [UserSettings] = try await supabase.client
                .from("user_settings")
                .select()
                .eq("user_id", value: userId.uuidString)
                .limit(1)
                .execute()
                .value

            if let serverSettings = response.first {
                if serverSettings.deletedAt != nil {
                    pendingSettingsMutation = nil
                    settings = nil
                    lastAuthoritativeSnapshot = nil
                    savePendingMutation()
                    saveAuthoritativeSnapshot()
                    saveLocalSettings()
                } else if let pendingSettingsMutation {
                    if serverSettings.lastMutationID == pendingSettingsMutation.mutationID {
                        self.pendingSettingsMutation = nil
                        adoptAuthoritative(serverSettings)
                        savePendingMutation()
                    } else if let localSettings = settings {
                        try await mutateSettingsRemote(localSettings)
                    }
                } else {
                    adoptAuthoritative(serverSettings)
                }
            } else {
                if let localSettings = settings {
                    try await mutateSettingsRemote(localSettings)
                } else {
                    // Create default settings if none exist on server.
                    try await createInitialSettings()
                }
            }

            lastSyncedAt = Date()
        } catch {
            syncError = error
            print("UserSettingsSyncManager: Failed to sync from server: \(error)")
            // Keep using local settings
        }
    }

    private func handleRealtimeChange(_ change: AnyAction) async {
        switch change {
        case .insert(let action):
            if let newSettings = try? action.decodeRecord(as: UserSettings.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeSettings(newSettings)
            }

        case .update(let action):
            if let newSettings = try? action.decodeRecord(as: UserSettings.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeSettings(newSettings)
            }

        case .delete:
            pendingSettingsMutation = nil
            settings = nil
            lastAuthoritativeSnapshot = nil
            savePendingMutation()
            saveAuthoritativeSnapshot()
            saveLocalSettings()
        }
    }

    private func reconcileRealtimeSettings(_ remote: UserSettings) async {
        if remote.deletedAt != nil {
            pendingSettingsMutation = nil
            settings = nil
            lastAuthoritativeSnapshot = nil
            savePendingMutation()
            saveAuthoritativeSnapshot()
            saveLocalSettings()
            return
        }

        guard let pending = pendingSettingsMutation else {
            adoptAuthoritative(remote)
            lastSyncedAt = Date()
            syncError = nil
            return
        }

        if remote.lastMutationID == pending.mutationID {
            pendingSettingsMutation = nil
            adoptAuthoritative(remote)
            savePendingMutation()
            lastSyncedAt = Date()
            syncError = nil
            return
        }

        guard let localSettings = settings else { return }
        do {
            try await mutateSettingsRemote(localSettings)
        } catch {
            syncError = error
        }
    }

    // MARK: - Local Storage

    private func saveLocalSettings() {
        guard let settings else {
            UserDefaults.standard.removeObject(forKey: Self.localStorageKey)
            return
        }
        guard let data = try? JSONEncoder().encode(settings) else { return }
        UserDefaults.standard.set(data, forKey: Self.localStorageKey)
    }

    private func loadLocalSettings() {
        guard let data = UserDefaults.standard.data(forKey: Self.localStorageKey),
              let localSettings = try? JSONDecoder().decode(UserSettings.self, from: data) else {
            return
        }
        settings = localSettings
    }

    private func savePendingMutation() {
        if let pendingSettingsMutation,
           let data = try? JSONEncoder().encode(pendingSettingsMutation) {
            UserDefaults.standard.set(data, forKey: Self.pendingMutationKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.pendingMutationKey)
        }
    }

    private func saveAuthoritativeSnapshot() {
        if let lastAuthoritativeSnapshot,
           let data = try? JSONEncoder().encode(lastAuthoritativeSnapshot) {
            UserDefaults.standard.set(data, forKey: Self.authoritativeSnapshotKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.authoritativeSnapshotKey)
        }
    }

    private func loadAuthoritativeSnapshot() {
        guard let data = UserDefaults.standard.data(forKey: Self.authoritativeSnapshotKey),
              let snapshot = try? JSONDecoder().decode(
                UserSettingsPreferenceSnapshot.self,
                from: data
              ) else {
            return
        }
        lastAuthoritativeSnapshot = snapshot
    }

    private func loadPendingMutation() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingMutationKey),
              let mutation = try? JSONDecoder().decode(
                SyncMutationDescriptor.self,
                from: data
              ) else {
            return
        }
        pendingSettingsMutation = mutation
    }

    private var canUsePremiumSync: Bool {
        supabase.isAuthenticated && premium.canUsePremiumSync
    }

    private func adoptAuthoritative(_ remote: UserSettings) {
        settings = remote
        lastAuthoritativeSnapshot = remote.preferenceSnapshot
        saveAuthoritativeSnapshot()
        saveLocalSettings()
    }

    private func requirePremiumSyncEntitlement() throws {
        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            throw SyncCoordinatorError.premiumRequired
        }
    }
}

// MARK: - User Settings Model

struct UserSettings: Codable, Identifiable, Sendable {
    var id: UUID
    var userId: UUID
    var isStrictModeEnabled: Bool
    var minimumCommitmentMinutes: Int
    var exitsUsedThisMonth: Int
    var monthStartDate: Date
    var weeklyGoalHours: Double
    var createdAt: Date
    var updatedAt: Date
    var revision: Int64? = nil
    var modifiedAt: Date? = nil
    var modifiedByDeviceID: UUID? = nil
    var lastMutationID: UUID? = nil
    var deletedAt: Date? = nil

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case isStrictModeEnabled = "is_strict_mode_enabled"
        case minimumCommitmentMinutes = "minimum_commitment_minutes"
        case exitsUsedThisMonth = "exits_used_this_month"
        case monthStartDate = "month_start_date"
        case weeklyGoalHours = "weekly_goal_hours"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case revision
        case modifiedAt = "modified_at"
        case modifiedByDeviceID = "modified_by_device_id"
        case lastMutationID = "last_mutation_id"
        case deletedAt = "deleted_at"
    }

    var preferenceSnapshot: UserSettingsPreferenceSnapshot {
        UserSettingsPreferenceSnapshot(
            isStrictModeEnabled: isStrictModeEnabled,
            minimumCommitmentMinutes: minimumCommitmentMinutes,
            exitsUsedThisMonth: exitsUsedThisMonth,
            monthStartDate: monthStartDate,
            weeklyGoalHours: weeklyGoalHours
        )
    }

    var syncVersion: SyncRecordVersion? {
        guard let revision,
              let modifiedAt,
              let modifiedByDeviceID else {
            return nil
        }
        return SyncRecordVersion(
            revision: revision,
            modifiedAt: modifiedAt,
            modifiedByDeviceID: modifiedByDeviceID,
            deletedAt: deletedAt
        )
    }
}

// MARK: - Calendar Extension

extension Calendar {
    func startOfMonth(for date: Date) -> Date? {
        let components = dateComponents([.year, .month], from: date)
        return self.date(from: components)
    }
}
