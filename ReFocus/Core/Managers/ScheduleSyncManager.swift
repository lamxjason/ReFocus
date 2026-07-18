import Foundation
import Supabase
import Combine

/// Syncs focus schedules across devices via Supabase Realtime
/// App selections remain device-local (FamilyActivitySelection is device-specific)
@MainActor
final class ScheduleSyncManager: ObservableObject {
    static let shared = ScheduleSyncManager()

    // MARK: - Published State

    @Published private(set) var isConnected: Bool = false
    @Published private(set) var syncError: Error?
    @Published private(set) var lastSyncedAt: Date?
    @Published private(set) var pendingScheduleSyncIds: Set<UUID> = []
    @Published private(set) var failedScheduleSyncIds: Set<UUID> = []
    @Published private(set) var pendingRemoteDeleteScheduleIds: Set<UUID> = []

    // MARK: - Private

    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private var scheduleManager: ScheduleManager { ScheduleManager.shared }
    private static let pendingRemoteDeleteScheduleIdsKey = "pendingRemoteFocusScheduleDeletes"
    private static let previouslySyncedScheduleIdsKey = "previouslySyncedFocusScheduleIds"
    private var previouslySyncedScheduleIds: Set<UUID> = []

    private init() {
        loadPendingRemoteDeleteScheduleIds()
        loadPreviouslySyncedScheduleIds()
    }

    // MARK: - Computed Properties

    var canAttemptPremiumSync: Bool {
        canUsePremiumSync
    }

    var schedules: [FocusSchedule] {
        scheduleManager.schedules
    }

    var hasPendingScheduleSync: Bool {
        !pendingScheduleSyncIds.isEmpty || !pendingRemoteDeleteScheduleIds.isEmpty
    }

    var hasScheduleSyncFailure: Bool {
        !failedScheduleSyncIds.isEmpty || hasVisibleSyncError
    }

    var scheduleSyncIssueSummary: String {
        if !failedScheduleSyncIds.isEmpty {
            return scheduleSummary(failedScheduleSyncIds)
        }

        if !pendingRemoteDeleteScheduleIds.isEmpty {
            return scheduleSummary(pendingRemoteDeleteScheduleIds)
        }

        if !pendingScheduleSyncIds.isEmpty {
            return scheduleSummary(pendingScheduleSyncIds)
        }

        return "Schedule changes"
    }

    // MARK: - Subscription

    /// Subscribe to schedule changes for the current user
    func subscribe() async throws {
        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()

        // First, sync schedules from server
        await syncFromServer(userId: userId)

        // Then subscribe to realtime changes
        let channel = supabase.client.realtimeV2.channel("focus-schedules-\(userId.uuidString)")

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "focus_schedules",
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

    /// Push a new schedule to the server
    func pushSchedule(_ schedule: FocusSchedule) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        recordPendingScheduleSync(schedule.id)
        do {
            try await upsertScheduleRemote(schedule, userId: userId)
            recordSuccessfulScheduleSync(schedule.id)
            lastSyncedAt = Date()
        } catch {
            recordFailedScheduleSync(schedule.id, error: error)
            throw error
        }
    }

    /// Push updated schedule to the server
    func updateSchedule(_ schedule: FocusSchedule) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        recordPendingScheduleSync(schedule.id)
        do {
            try await updateScheduleRemote(schedule, userId: userId)
            recordSuccessfulScheduleSync(schedule.id)
            lastSyncedAt = Date()
        } catch {
            recordFailedScheduleSync(schedule.id, error: error)
            throw error
        }
    }

    /// Delete schedule from server
    func deleteSchedule(_ schedule: FocusSchedule) async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        pendingRemoteDeleteScheduleIds.insert(schedule.id)
        savePendingRemoteDeleteScheduleIds()
        recordPendingScheduleSync(schedule.id)

        do {
            try await deleteScheduleRemote(id: schedule.id, userId: userId)
            pendingRemoteDeleteScheduleIds.remove(schedule.id)
            savePendingRemoteDeleteScheduleIds()
            recordSuccessfulScheduleSync(schedule.id)
            lastSyncedAt = Date()
        } catch {
            recordFailedScheduleSync(schedule.id, error: error)
            throw error
        }
    }

    /// Pull cloud truth for schedules before any local push can resurrect deletes.
    func fetchSchedules() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        await syncFromServer(userId: userId)
    }

    /// Full sync - push local schedules that still belong on the server.
    func pushAllSchedules() async throws {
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
            let remoteRecords: [FocusScheduleRecord] = try await supabase.client
                .from("focus_schedules")
                .select()
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value
            remoteIds = Set(remoteRecords.map(\.id))
            rememberSyncedScheduleIds(remoteIds)
            didFetchRemote = true
        } catch {
            remoteIds = []
            didFetchRemote = false
            if firstSyncError == nil {
                firstSyncError = error
            }
        }

        let localIds = scheduleManager.schedules.map(\.id)
        let localOnlyIds = Set(
            IdentifiableSyncMutationPlanner.localOnlyIdsForPush(
                localIds: localIds,
                remoteIds: didFetchRemote ? remoteIds : previouslySyncedScheduleIds,
                previouslySyncedIds: previouslySyncedScheduleIds,
                pendingRemoteDeleteIds: pendingRemoteDeleteScheduleIds,
                pendingSyncIds: pendingScheduleSyncIds
            )
        )
        let pushIds: Set<UUID> = didFetchRemote
            ? localOnlyIds.union(remoteIds.intersection(Set(localIds)))
            : localOnlyIds.union(pendingScheduleSyncIds).union(failedScheduleSyncIds)

        for schedule in scheduleManager.schedules where pushIds.contains(schedule.id) {
            recordPendingScheduleSync(schedule.id)
            do {
                try await upsertScheduleRemote(schedule, userId: userId)
                rememberSyncedScheduleIds([schedule.id])
                recordSuccessfulScheduleSync(schedule.id)
            } catch {
                recordFailedScheduleSync(schedule.id, error: error)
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

    /// Retry queued schedule mutations that could not reach Supabase earlier.
    func retryPendingScheduleMutations() async throws {
        try requirePremiumSyncEntitlement()
        guard let userId = supabase.currentUserId else { return }

        var firstSyncError: Error?
        do {
            try await processPendingRemoteDeletes(userId: userId)
        } catch {
            firstSyncError = error
        }

        do {
            try await pushAllSchedules()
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

            let remoteRecords: [FocusScheduleRecord] = try await supabase.client
                .from("focus_schedules")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("created_at", ascending: true)
                .execute()
                .value
            let response = remoteRecords.filter { !pendingRemoteDeleteScheduleIds.contains($0.id) }

            rememberSyncedScheduleIds(response.map(\.id))
            await mergeServerSchedules(response)
            lastSyncedAt = Date()
        } catch {
            syncError = error
            print("ScheduleSyncManager: Failed to sync from server: \(error)")
        }
    }

    private func mergeServerSchedules(_ serverRecords: [FocusScheduleRecord]) async {
        let localSchedules = scheduleManager.schedules
        let serverIds = Set(serverRecords.map(\.id))

        for schedule in localSchedules {
            let keep = IdentifiableSyncMutationPlanner.shouldRetainLocal(
                id: schedule.id,
                remoteIds: serverIds,
                previouslySyncedIds: previouslySyncedScheduleIds,
                pendingRemoteDeleteIds: pendingRemoteDeleteScheduleIds,
                pendingSyncIds: pendingScheduleSyncIds
            )
            if !keep {
                scheduleManager.deleteScheduleFromSync(id: schedule.id)
            }
        }

        let survivingLocal = scheduleManager.schedules

        for record in serverRecords {
            if let localIndex = survivingLocal.firstIndex(where: { $0.id == record.id }) {
                // Update existing schedule, but preserve local app selection
                var updatedSchedule = record.toFocusSchedule()
                updatedSchedule.appSelectionData = survivingLocal[localIndex].appSelectionData
                scheduleManager.upsertScheduleFromSync(updatedSchedule)
            } else {
                // New schedule from server
                scheduleManager.upsertScheduleFromSync(record.toFocusSchedule())
            }
        }

        let localOnlyIds = IdentifiableSyncMutationPlanner.localOnlyIdsForPush(
            localIds: scheduleManager.schedules.map(\.id),
            remoteIds: serverIds,
            previouslySyncedIds: previouslySyncedScheduleIds,
            pendingRemoteDeleteIds: pendingRemoteDeleteScheduleIds,
            pendingSyncIds: pendingScheduleSyncIds
        )

        for id in localOnlyIds {
            guard let schedule = scheduleManager.schedules.first(where: { $0.id == id }) else { continue }
            do {
                try await pushSchedule(schedule)
            } catch {
                Log.Sync.error("Failed to push local-only schedule", error: error)
            }
        }
    }

    private func handleRealtimeChange(_ change: AnyAction) async {
        switch change {
        case .insert(let action):
            if let record = try? action.decodeRecord(as: FocusScheduleRecord.self, decoder: JSONDecoder()) {
                guard !pendingRemoteDeleteScheduleIds.contains(record.id) else { return }

                rememberSyncedScheduleIds([record.id])
                // Only add if not already present
                if !scheduleManager.schedules.contains(where: { $0.id == record.id }) {
                    scheduleManager.upsertScheduleFromSync(record.toFocusSchedule())
                }
            }

        case .update(let action):
            if let record = try? action.decodeRecord(as: FocusScheduleRecord.self, decoder: JSONDecoder()) {
                guard !pendingRemoteDeleteScheduleIds.contains(record.id) else { return }

                rememberSyncedScheduleIds([record.id])
                if let existingIndex = scheduleManager.schedules.firstIndex(where: { $0.id == record.id }) {
                    var updatedSchedule = record.toFocusSchedule()
                    // Preserve local app selection
                    updatedSchedule.appSelectionData = scheduleManager.schedules[existingIndex].appSelectionData
                    scheduleManager.upsertScheduleFromSync(updatedSchedule)
                }
            }

        case .delete(let action):
            let oldRecord = action.oldRecord
            if let idString = oldRecord["id"]?.stringValue,
               let id = UUID(uuidString: idString) {
                if pendingRemoteDeleteScheduleIds.remove(id) != nil {
                    savePendingRemoteDeleteScheduleIds()
                    recordSuccessfulScheduleSync(id)
                }
                rememberSyncedScheduleIds([id])
                scheduleManager.deleteScheduleFromSync(id: id)
            }
        }
    }

    /// Cross-account safety: drop the previous account's sync queues and
    /// locally cached schedules so a different signed-in account neither
    /// inherits, uploads, nor deletes data it doesn't own.
    func clearLocalStateForAccountChange() {
        pendingScheduleSyncIds = []
        failedScheduleSyncIds = []
        pendingRemoteDeleteScheduleIds = []
        previouslySyncedScheduleIds = []
        lastSyncedAt = nil
        syncError = nil
        UserDefaults.standard.removeObject(forKey: Self.pendingRemoteDeleteScheduleIdsKey)
        UserDefaults.standard.removeObject(forKey: Self.previouslySyncedScheduleIdsKey)
        ScheduleManager.shared.resetForAccountChange()
    }

    private func rememberSyncedScheduleIds(_ ids: some Sequence<UUID>) {
        previouslySyncedScheduleIds.formUnion(ids)
        savePreviouslySyncedScheduleIds()
    }

    private func savePreviouslySyncedScheduleIds() {
        let ids = previouslySyncedScheduleIds.map(\.uuidString).sorted()
        guard let data = try? JSONEncoder().encode(ids) else { return }
        UserDefaults.standard.set(data, forKey: Self.previouslySyncedScheduleIdsKey)
    }

    private func loadPreviouslySyncedScheduleIds() {
        guard let data = UserDefaults.standard.data(forKey: Self.previouslySyncedScheduleIdsKey),
              let idStrings = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }
        previouslySyncedScheduleIds = Set(idStrings.compactMap(UUID.init(uuidString:)))
    }

    private func savePendingRemoteDeleteScheduleIds() {
        let ids = pendingRemoteDeleteScheduleIds.map(\.uuidString).sorted()
        guard let data = try? JSONEncoder().encode(ids) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingRemoteDeleteScheduleIdsKey)
    }

    private func loadPendingRemoteDeleteScheduleIds() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingRemoteDeleteScheduleIdsKey),
              let idStrings = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }

        pendingRemoteDeleteScheduleIds = Set(idStrings.compactMap(UUID.init(uuidString:)))
        pendingScheduleSyncIds.formUnion(pendingRemoteDeleteScheduleIds)
    }

    private func upsertScheduleRemote(_ schedule: FocusSchedule, userId: UUID) async throws {
        let record = FocusScheduleRecord(from: schedule, userId: userId)

        try await supabase.client.from("focus_schedules")
            .upsert(record, onConflict: "id")
            .execute()
    }

    private func updateScheduleRemote(_ schedule: FocusSchedule, userId: UUID) async throws {
        let record = FocusScheduleRecord(from: schedule, userId: userId)

        try await supabase.client.from("focus_schedules")
            .update(record)
            .eq("id", value: schedule.id.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()
    }

    private func deleteScheduleRemote(id: UUID, userId: UUID) async throws {
        try await supabase.client.from("focus_schedules")
            .delete()
            .eq("id", value: id.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()
    }

    private func processPendingRemoteDeletes(userId: UUID) async throws {
        guard !pendingRemoteDeleteScheduleIds.isEmpty else { return }

        var firstSyncError: Error?
        for id in pendingRemoteDeleteScheduleIds.sorted(by: { $0.uuidString < $1.uuidString }) {
            recordPendingScheduleSync(id)
            do {
                try await deleteScheduleRemote(id: id, userId: userId)
                pendingRemoteDeleteScheduleIds.remove(id)
                savePendingRemoteDeleteScheduleIds()
                recordSuccessfulScheduleSync(id)
            } catch {
                recordFailedScheduleSync(id, error: error)
                if firstSyncError == nil {
                    firstSyncError = error
                }
            }
        }

        if let firstSyncError {
            throw firstSyncError
        }
    }

    private func recordPendingScheduleSync(_ id: UUID) {
        pendingScheduleSyncIds.insert(id)
        failedScheduleSyncIds.remove(id)
    }

    private func recordSuccessfulScheduleSync(_ id: UUID) {
        pendingScheduleSyncIds.remove(id)
        failedScheduleSyncIds.remove(id)
        rememberSyncedScheduleIds([id])

        if failedScheduleSyncIds.isEmpty {
            syncError = nil
        }
    }

    private func recordFailedScheduleSync(_ id: UUID, error: Error) {
        pendingScheduleSyncIds.remove(id)
        failedScheduleSyncIds.insert(id)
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

    private func scheduleSummary(_ ids: Set<UUID>) -> String {
        let names = ids.compactMap { id in
            scheduleManager.schedules
                .first { $0.id == id }?
                .name
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
            .filter { !$0.isEmpty }
            .sorted()

        switch ids.count {
        case 0:
            return "Schedule changes"
        case 1:
            return names.first ?? "Deleted schedule"
        case 2:
            if names.count == 2 {
                return "\(names[0]) and \(names[1])"
            }
            return "2 schedules"
        default:
            if let firstName = names.first {
                return "\(firstName) and \(ids.count - 1) other schedules"
            }
            return "\(ids.count) schedules"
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

/// Supabase row representation of FocusSchedule
struct FocusScheduleRecord: Codable {
    let id: UUID
    let userId: UUID
    let name: String
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int
    let days: [Int] // Weekday raw values
    let isEnabled: Bool
    let isStrictMode: Bool
    let focusModeId: UUID?
    let websiteDomains: [String]
    let themeGradientPrimary: String?
    let themeGradientSecondary: String?
    let createdAt: Date
    let deviceId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case startHour = "start_hour"
        case startMinute = "start_minute"
        case endHour = "end_hour"
        case endMinute = "end_minute"
        case days
        case isEnabled = "is_enabled"
        case isStrictMode = "is_strict_mode"
        case focusModeId = "focus_mode_id"
        case websiteDomains = "website_domains"
        case themeGradientPrimary = "theme_gradient_primary"
        case themeGradientSecondary = "theme_gradient_secondary"
        case createdAt = "created_at"
        case deviceId = "device_id"
    }

    init(from schedule: FocusSchedule, userId: UUID) {
        self.id = schedule.id
        self.userId = userId
        self.name = schedule.name
        self.startHour = schedule.startTime.hour
        self.startMinute = schedule.startTime.minute
        self.endHour = schedule.endTime.hour
        self.endMinute = schedule.endTime.minute
        self.days = schedule.days.map { $0.rawValue }
        self.isEnabled = schedule.isEnabled
        self.isStrictMode = schedule.isStrictMode
        self.focusModeId = schedule.focusModeId
        self.websiteDomains = schedule.websiteDomains
        self.themeGradientPrimary = schedule.themeGradient.primaryHex
        self.themeGradientSecondary = schedule.themeGradient.secondaryHex
        self.createdAt = Date()
        self.deviceId = DeviceInfo.currentDeviceId
    }

    func toFocusSchedule() -> FocusSchedule {
        let weekdays = Set(days.compactMap { Weekday(rawValue: $0) })
        let gradient = themeGradientPrimary.flatMap { ThemeGradient.from(hex: $0) } ?? .violet

        return FocusSchedule(
            id: id,
            name: name,
            startTime: TimeComponents(hour: startHour, minute: startMinute),
            endTime: TimeComponents(hour: endHour, minute: endMinute),
            days: weekdays,
            isEnabled: isEnabled,
            isStrictMode: isStrictMode,
            focusModeId: focusModeId,
            themeGradient: gradient,
            appSelectionData: nil, // Device-specific, not synced
            websiteDomains: websiteDomains
        )
    }
}
