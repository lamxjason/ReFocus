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
    private var subscribedUserID: UUID?
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private var scheduleManager: ScheduleManager { ScheduleManager.shared }
    private static let pendingRemoteDeleteScheduleIdsKey = "pendingRemoteFocusScheduleDeletes"
    private static let previouslySyncedScheduleIdsKey = "previouslySyncedFocusScheduleIds"
    private static let pendingScheduleMutationsKey = "pendingFocusScheduleMutations"
    private static let pendingDeletedScheduleRecordsKey = "pendingDeletedFocusScheduleRecords"
    private var previouslySyncedScheduleIds: Set<UUID> = []
    private var recordRevisions: [UUID: Int64] = [:]
    private var pendingScheduleMutations: [UUID: SyncMutationDescriptor] = [:]
    private var pendingDeletedScheduleRecords: [UUID: FocusScheduleRecord] = [:]

    private init() {
        loadPendingRemoteDeleteScheduleIds()
        loadPreviouslySyncedScheduleIds()
        loadPendingScheduleMutations()
        loadPendingDeletedScheduleRecords()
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
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        if isConnected, subscribedUserID == userId {
            await syncFromServer(userId: userId)
            return
        }

        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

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

    // MARK: - Sync Operations

    /// Push a new schedule to the server
    func pushSchedule(_ schedule: FocusSchedule) async throws {
        guard canUsePremiumSync, let userId = mutationUserId else { return }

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
        let shouldQueue = PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
            previouslySynced: previouslySyncedScheduleIds.contains(schedule.id),
            canAttemptPremiumSync: canUsePremiumSync
        )
        if shouldQueue {
            recordPendingScheduleSync(schedule.id)
            persistQueuedUpsert(for: schedule.id)
        }

        guard PremiumOfflineMutationPolicy.shouldAttemptNetwork(canUsePremiumSync),
              let userId = mutationUserId else { return }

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
        let shouldQueue = PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
            previouslySynced: previouslySyncedScheduleIds.contains(schedule.id),
            canAttemptPremiumSync: canUsePremiumSync
        )
        guard shouldQueue, let userId = mutationUserId else { return }

        pendingRemoteDeleteScheduleIds.insert(schedule.id)
        pendingDeletedScheduleRecords[schedule.id] = FocusScheduleRecord(
            from: schedule,
            userId: userId
        )
        savePendingRemoteDeleteScheduleIds()
        savePendingDeletedScheduleRecords()
        recordPendingScheduleSync(schedule.id)

        guard PremiumOfflineMutationPolicy.shouldAttemptNetwork(canUsePremiumSync) else { return }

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
        let pushIds = IdentifiableSyncMutationPlanner.idsToPush(
            localIds: localIds,
            remoteIds: didFetchRemote ? remoteIds : previouslySyncedScheduleIds,
            previouslySyncedIds: previouslySyncedScheduleIds,
            pendingRemoteDeleteIds: pendingRemoteDeleteScheduleIds,
            pendingSyncIds: pendingScheduleSyncIds,
            failedSyncIds: failedScheduleSyncIds
        )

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

            rememberSyncedScheduleIds(remoteRecords.map(\.id))
            await mergeServerSchedules(remoteRecords)
            lastSyncedAt = Date()
        } catch {
            syncError = error
            print("ScheduleSyncManager: Failed to sync from server: \(error)")
        }
    }

    private func mergeServerSchedules(_ serverRecords: [FocusScheduleRecord]) async {
        let localSchedules = scheduleManager.schedules
        let activeRecords = serverRecords.filter { $0.deletedAt == nil }
        let serverIds = Set(activeRecords.map(\.id))

        for record in serverRecords {
            recordRevisions[record.id] = record.revision ?? 0

            if record.deletedAt != nil {
                pendingScheduleMutations.removeValue(forKey: record.id)
                pendingDeletedScheduleRecords.removeValue(forKey: record.id)
                pendingRemoteDeleteScheduleIds.remove(record.id)
                recordSuccessfulScheduleSync(record.id)
                reconcileAuthoritativeSchedule(record)
                continue
            }

            if let pending = pendingScheduleMutations[record.id] {
                if record.lastMutationID == pending.mutationID {
                    recordSuccessfulScheduleSync(record.id)
                    reconcileAuthoritativeSchedule(record)
                } else if let local = localSchedules.first(where: { $0.id == record.id }) {
                    do {
                        try await mutateScheduleRemote(
                            FocusScheduleRecord(from: local, userId: record.userId),
                            kind: pending.kind
                        )
                    } catch {
                        recordFailedScheduleSync(record.id, error: error)
                    }
                }
                continue
            }

            guard !pendingRemoteDeleteScheduleIds.contains(record.id) else { continue }
            reconcileAuthoritativeSchedule(record)
        }

        savePendingScheduleMutations()
        savePendingDeletedScheduleRecords()
        savePendingRemoteDeleteScheduleIds()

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
            if let record = try? action.decodeRecord(as: FocusScheduleRecord.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeSchedule(record)
            }

        case .update(let action):
            if let record = try? action.decodeRecord(as: FocusScheduleRecord.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeSchedule(record)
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

    private func reconcileRealtimeSchedule(_ record: FocusScheduleRecord) async {
        rememberSyncedScheduleIds([record.id])
        recordRevisions[record.id] = record.revision ?? 0

        if record.deletedAt != nil {
            pendingScheduleMutations.removeValue(forKey: record.id)
            pendingDeletedScheduleRecords.removeValue(forKey: record.id)
            pendingRemoteDeleteScheduleIds.remove(record.id)
            recordSuccessfulScheduleSync(record.id)
            reconcileAuthoritativeSchedule(record)
            savePendingRemoteDeleteScheduleIds()
            return
        }

        guard let pending = pendingScheduleMutations[record.id] else {
            guard !pendingRemoteDeleteScheduleIds.contains(record.id) else { return }
            reconcileAuthoritativeSchedule(record)
            return
        }

        if record.lastMutationID == pending.mutationID {
            recordSuccessfulScheduleSync(record.id)
            reconcileAuthoritativeSchedule(record)
            return
        }

        let payload: FocusScheduleRecord?
        if pending.kind == .delete {
            payload = pendingDeletedScheduleRecords[record.id]
        } else if let local = scheduleManager.schedules.first(where: { $0.id == record.id }) {
            payload = FocusScheduleRecord(from: local, userId: record.userId)
        } else {
            payload = nil
        }

        guard let payload else { return }
        do {
            try await mutateScheduleRemote(payload, kind: pending.kind)
            recordSuccessfulScheduleSync(record.id)
        } catch {
            recordFailedScheduleSync(record.id, error: error)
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
        recordRevisions = [:]
        pendingScheduleMutations = [:]
        pendingDeletedScheduleRecords = [:]
        subscribedUserID = nil
        lastSyncedAt = nil
        syncError = nil
        UserDefaults.standard.removeObject(forKey: Self.pendingRemoteDeleteScheduleIdsKey)
        UserDefaults.standard.removeObject(forKey: Self.previouslySyncedScheduleIdsKey)
        UserDefaults.standard.removeObject(forKey: Self.pendingScheduleMutationsKey)
        UserDefaults.standard.removeObject(forKey: Self.pendingDeletedScheduleRecordsKey)
        ScheduleManager.shared.resetForAccountChange()
    }

    private func savePendingScheduleMutations() {
        let mutations = pendingScheduleMutations.values.sorted {
            $0.recordID.uuidString < $1.recordID.uuidString
        }
        guard let data = try? JSONEncoder().encode(mutations) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingScheduleMutationsKey)
    }

    private func loadPendingScheduleMutations() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingScheduleMutationsKey),
              let mutations = try? JSONDecoder().decode(
                [SyncMutationDescriptor].self,
                from: data
              ) else {
            return
        }
        pendingScheduleMutations = Dictionary(
            uniqueKeysWithValues: mutations.map { ($0.recordID, $0) }
        )
        pendingScheduleSyncIds.formUnion(pendingScheduleMutations.keys)
    }

    private func savePendingDeletedScheduleRecords() {
        let records = pendingDeletedScheduleRecords.values.sorted {
            $0.id.uuidString < $1.id.uuidString
        }
        guard let data = try? JSONEncoder().encode(records) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingDeletedScheduleRecordsKey)
    }

    private func loadPendingDeletedScheduleRecords() {
        guard let data = UserDefaults.standard.data(
            forKey: Self.pendingDeletedScheduleRecordsKey
        ),
        let records = try? JSONDecoder().decode([FocusScheduleRecord].self, from: data) else {
            return
        }
        pendingDeletedScheduleRecords = Dictionary(
            uniqueKeysWithValues: records.map { ($0.id, $0) }
        )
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
        try await mutateScheduleRemote(record, kind: .upsert)
    }

    private func updateScheduleRemote(_ schedule: FocusSchedule, userId: UUID) async throws {
        let record = FocusScheduleRecord(from: schedule, userId: userId)
        try await mutateScheduleRemote(record, kind: .upsert)
    }

    private func deleteScheduleRemote(id: UUID, userId: UUID) async throws {
        let record = pendingDeletedScheduleRecords[id]
            ?? FocusScheduleRecord(tombstoneID: id, userId: userId)
        try await mutateScheduleRemote(record, kind: .delete)
    }

    private func mutateScheduleRemote(
        _ payload: FocusScheduleRecord,
        kind: SyncMutationKind
    ) async throws {
        let existingDescriptor = pendingScheduleMutations[payload.id]
        let wasAlreadyPending = existingDescriptor != nil
        var descriptor = existingDescriptor
        if descriptor?.kind != kind {
            descriptor = SyncMutationDescriptor(
                recordID: payload.id,
                mutationID: UUID(),
                baseRevision: recordRevisions[payload.id] ?? payload.revision ?? 0,
                modifiedByDeviceID: DeviceInfo.currentSyncDeviceUUID,
                kind: kind
            )
        }

        guard var descriptor else { return }
        pendingScheduleMutations[payload.id] = descriptor
        savePendingScheduleMutations()

        for _ in 0..<3 {
            let result: SharedSyncMutationResult<FocusScheduleRecord> =
                try await SharedRecordMutationClient.mutate(
                    using: supabase,
                    rpc: "mutate_focus_schedule",
                    descriptor: descriptor,
                    payload: payload
                )

            guard let authoritative = result.authoritativeRecord else {
                if result.outcome == .staleRevision {
                    throw SharedRecordMutationClientError.unresolvedConflict
                }
                pendingScheduleMutations.removeValue(forKey: payload.id)
                savePendingScheduleMutations()
                return
            }

            recordRevisions[authoritative.id] = authoritative.revision ?? 0

            switch result.outcome {
            case .applied, .alreadyApplied:
                pendingScheduleMutations.removeValue(forKey: payload.id)
                pendingDeletedScheduleRecords.removeValue(forKey: payload.id)
                savePendingScheduleMutations()
                savePendingDeletedScheduleRecords()
                reconcileAuthoritativeSchedule(
                    authoritative,
                    replacingLocalID: payload.id
                )
                return

            case .staleRevision:
                if StaleRevisionPolicy.shouldAcceptRemote(
                    isLocallyDirty: wasAlreadyPending,
                    remoteIsDeleted: authoritative.deletedAt != nil
                ) {
                    pendingScheduleMutations.removeValue(forKey: payload.id)
                    pendingDeletedScheduleRecords.removeValue(forKey: payload.id)
                    savePendingScheduleMutations()
                    savePendingDeletedScheduleRecords()
                    reconcileAuthoritativeSchedule(
                        authoritative,
                        replacingLocalID: payload.id
                    )
                    return
                }

                descriptor = descriptor.rebased(
                    on: authoritative.revision ?? 0
                )
                pendingScheduleMutations[payload.id] = descriptor
                savePendingScheduleMutations()
            }
        }

        throw SharedRecordMutationClientError.unresolvedConflict
    }

    private func reconcileAuthoritativeSchedule(
        _ record: FocusScheduleRecord,
        replacingLocalID localID: UUID? = nil
    ) {
        if record.deletedAt != nil {
            if let localID {
                scheduleManager.deleteScheduleFromSync(id: localID)
            }
            scheduleManager.deleteScheduleFromSync(id: record.id)
            return
        }

        var schedule = record.toFocusSchedule()
        if let local = scheduleManager.schedules.first(where: {
            $0.id == record.id || $0.id == localID
        }) {
            schedule.appSelectionData = local.appSelectionData
            schedule.macBlockedBundleIds = local.macBlockedBundleIds
        }

        if let localID, localID != record.id {
            scheduleManager.deleteScheduleFromSync(id: localID)
        }
        scheduleManager.upsertScheduleFromSync(schedule)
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

    private func persistQueuedUpsert(for id: UUID) {
        if pendingScheduleMutations[id] == nil {
            pendingScheduleMutations[id] = SyncMutationDescriptor(
                recordID: id,
                mutationID: UUID(),
                baseRevision: recordRevisions[id] ?? 0,
                modifiedByDeviceID: DeviceInfo.currentSyncDeviceUUID,
                kind: .upsert
            )
        }
        savePendingScheduleMutations()
    }

    private func recordSuccessfulScheduleSync(_ id: UUID) {
        pendingScheduleSyncIds.remove(id)
        failedScheduleSyncIds.remove(id)
        pendingScheduleMutations.removeValue(forKey: id)
        pendingDeletedScheduleRecords.removeValue(forKey: id)
        savePendingScheduleMutations()
        savePendingDeletedScheduleRecords()
        rememberSyncedScheduleIds([id])

        if failedScheduleSyncIds.isEmpty {
            syncError = nil
        }
    }

    private func recordFailedScheduleSync(_ id: UUID, error: Error) {
        pendingScheduleSyncIds.insert(id)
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

// MARK: - Database Record

/// Supabase row representation of FocusSchedule
struct FocusScheduleRecord: Codable, Sendable {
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
    let revision: Int64?
    let modifiedAt: Date?
    let modifiedByDeviceID: UUID?
    let lastMutationID: UUID?
    let deletedAt: Date?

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
        case revision
        case modifiedAt = "modified_at"
        case modifiedByDeviceID = "modified_by_device_id"
        case lastMutationID = "last_mutation_id"
        case deletedAt = "deleted_at"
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
        self.websiteDomains = schedule.compiledWebsiteDomains
        self.themeGradientPrimary = schedule.themeGradient.primaryHex
        self.themeGradientSecondary = schedule.themeGradient.secondaryHex
        self.createdAt = Date()
        self.deviceId = DeviceInfo.currentDeviceId
        self.revision = nil
        self.modifiedAt = nil
        self.modifiedByDeviceID = nil
        self.lastMutationID = nil
        self.deletedAt = nil
    }

    init(tombstoneID: UUID, userId: UUID) {
        self.id = tombstoneID
        self.userId = userId
        self.name = "Deleted schedule \(tombstoneID.uuidString.prefix(8))"
        self.startHour = 9
        self.startMinute = 0
        self.endHour = 10
        self.endMinute = 0
        self.days = []
        self.isEnabled = false
        self.isStrictMode = false
        self.focusModeId = nil
        self.websiteDomains = []
        self.themeGradientPrimary = nil
        self.themeGradientSecondary = nil
        self.createdAt = Date()
        self.deviceId = DeviceInfo.currentDeviceId
        self.revision = nil
        self.modifiedAt = nil
        self.modifiedByDeviceID = nil
        self.lastMutationID = nil
        self.deletedAt = nil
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
