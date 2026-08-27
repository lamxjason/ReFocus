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
    private var subscribedUserID: UUID?
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private var modeManager: FocusModeManager { FocusModeManager.shared }
    private static let pendingRemoteDeleteModeIdsKey = "pendingRemoteFocusModeDeletes"
    private static let previouslySyncedModeIdsKey = "previouslySyncedFocusModeIds"
    private static let pendingModeMutationsKey = "pendingFocusModeMutations"
    private static let pendingDeletedModeRecordsKey = "pendingDeletedFocusModeRecords"
    private var previouslySyncedModeIds: Set<UUID> = []
    private var recordRevisions: [UUID: Int64] = [:]
    private var pendingModeMutations: [UUID: SyncMutationDescriptor] = [:]
    private var pendingDeletedModeRecords: [UUID: FocusModeRecord] = [:]

    private init() {
        loadPendingRemoteDeleteModeIds()
        loadPreviouslySyncedModeIds()
        loadPendingModeMutations()
        loadPendingDeletedModeRecords()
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
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        if isConnected, subscribedUserID == userId {
            await syncFromServer(userId: userId)
            return
        }

        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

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

    /// Push a new mode to the server
    func pushMode(_ mode: FocusMode) async throws {
        guard canUsePremiumSync, let userId = mutationUserId else { return }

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
        let shouldQueue = PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
            previouslySynced: previouslySyncedModeIds.contains(mode.id),
            canAttemptPremiumSync: canUsePremiumSync
        )
        if shouldQueue {
            recordPendingModeSync(mode.id)
            persistQueuedUpsert(for: mode.id)
        }

        guard PremiumOfflineMutationPolicy.shouldAttemptNetwork(canUsePremiumSync),
              let userId = mutationUserId else { return }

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
        let shouldQueue = PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
            previouslySynced: previouslySyncedModeIds.contains(mode.id),
            canAttemptPremiumSync: canUsePremiumSync
        )
        guard shouldQueue, let userId = mutationUserId else { return }

        pendingRemoteDeleteModeIds.insert(mode.id)
        pendingDeletedModeRecords[mode.id] = FocusModeRecord(from: mode, userId: userId)
        savePendingRemoteDeleteModeIds()
        savePendingDeletedModeRecords()
        recordPendingModeSync(mode.id)

        guard PremiumOfflineMutationPolicy.shouldAttemptNetwork(canUsePremiumSync) else { return }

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
        let pushIds = IdentifiableSyncMutationPlanner.idsToPush(
            localIds: localIds,
            remoteIds: didFetchRemote ? remoteIds : previouslySyncedModeIds,
            previouslySyncedIds: previouslySyncedModeIds,
            pendingRemoteDeleteIds: pendingRemoteDeleteModeIds,
            pendingSyncIds: pendingModeSyncIds,
            failedSyncIds: failedModeSyncIds
        )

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

            rememberSyncedModeIds(remoteRecords.map(\.id))
            await mergeServerModes(remoteRecords)
            lastSyncedAt = Date()
        } catch {
            syncError = error
            print("FocusModeSyncManager: Failed to sync from server: \(error)")
        }
    }

    private func mergeServerModes(_ serverRecords: [FocusModeRecord]) async {
        let localModes = modeManager.modes
        let activeRecords = serverRecords.filter { $0.deletedAt == nil }
        let serverIds = Set(activeRecords.map(\.id))

        for record in serverRecords {
            recordRevisions[record.id] = record.revision ?? 0

            if record.deletedAt != nil {
                pendingModeMutations.removeValue(forKey: record.id)
                pendingDeletedModeRecords.removeValue(forKey: record.id)
                pendingRemoteDeleteModeIds.remove(record.id)
                recordSuccessfulModeSync(record.id)
                reconcileAuthoritativeMode(record)
                continue
            }

            if let pending = pendingModeMutations[record.id] {
                if record.lastMutationID == pending.mutationID {
                    recordSuccessfulModeSync(record.id)
                    reconcileAuthoritativeMode(record)
                } else if let local = localModes.first(where: { $0.id == record.id }) {
                    do {
                        try await mutateModeRemote(
                            FocusModeRecord(from: local, userId: record.userId),
                            kind: pending.kind
                        )
                    } catch {
                        recordFailedModeSync(record.id, error: error)
                    }
                }
                continue
            }

            guard !pendingRemoteDeleteModeIds.contains(record.id) else { continue }
            reconcileAuthoritativeMode(record)
        }

        savePendingModeMutations()
        savePendingDeletedModeRecords()
        savePendingRemoteDeleteModeIds()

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
            if let record = try? action.decodeRecord(as: FocusModeRecord.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeMode(record)
            }

        case .update(let action):
            if let record = try? action.decodeRecord(as: FocusModeRecord.self, decoder: RealtimeJSONDecoder.decoder) {
                await reconcileRealtimeMode(record)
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

    private func reconcileRealtimeMode(_ record: FocusModeRecord) async {
        rememberSyncedModeIds([record.id])
        recordRevisions[record.id] = record.revision ?? 0

        if record.deletedAt != nil {
            pendingModeMutations.removeValue(forKey: record.id)
            pendingDeletedModeRecords.removeValue(forKey: record.id)
            pendingRemoteDeleteModeIds.remove(record.id)
            recordSuccessfulModeSync(record.id)
            reconcileAuthoritativeMode(record)
            savePendingRemoteDeleteModeIds()
            savePendingDeletedModeRecords()
            return
        }

        guard let pending = pendingModeMutations[record.id] else {
            guard !pendingRemoteDeleteModeIds.contains(record.id) else { return }
            reconcileAuthoritativeMode(record)
            return
        }

        if record.lastMutationID == pending.mutationID {
            recordSuccessfulModeSync(record.id)
            reconcileAuthoritativeMode(record)
            return
        }

        let payload: FocusModeRecord?
        if pending.kind == .delete {
            payload = pendingDeletedModeRecords[record.id]
        } else if let local = modeManager.modes.first(where: { $0.id == record.id }) {
            payload = FocusModeRecord(from: local, userId: record.userId)
        } else {
            payload = nil
        }

        guard let payload else { return }
        do {
            try await mutateModeRemote(payload, kind: pending.kind)
            recordSuccessfulModeSync(record.id)
        } catch {
            recordFailedModeSync(record.id, error: error)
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
        recordRevisions = [:]
        pendingModeMutations = [:]
        pendingDeletedModeRecords = [:]
        subscribedUserID = nil
        lastSyncedAt = nil
        syncError = nil
        UserDefaults.standard.removeObject(forKey: Self.pendingRemoteDeleteModeIdsKey)
        UserDefaults.standard.removeObject(forKey: Self.previouslySyncedModeIdsKey)
        UserDefaults.standard.removeObject(forKey: Self.pendingModeMutationsKey)
        UserDefaults.standard.removeObject(forKey: Self.pendingDeletedModeRecordsKey)
        FocusModeManager.shared.resetForAccountChange()
    }

    private func savePendingModeMutations() {
        let mutations = pendingModeMutations.values.sorted {
            $0.recordID.uuidString < $1.recordID.uuidString
        }
        guard let data = try? JSONEncoder().encode(mutations) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingModeMutationsKey)
    }

    private func loadPendingModeMutations() {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingModeMutationsKey),
              let mutations = try? JSONDecoder().decode(
                [SyncMutationDescriptor].self,
                from: data
              ) else {
            return
        }
        pendingModeMutations = Dictionary(
            uniqueKeysWithValues: mutations.map { ($0.recordID, $0) }
        )
        pendingModeSyncIds.formUnion(pendingModeMutations.keys)
    }

    private func savePendingDeletedModeRecords() {
        let records = pendingDeletedModeRecords.values.sorted {
            $0.id.uuidString < $1.id.uuidString
        }
        guard let data = try? JSONEncoder().encode(records) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingDeletedModeRecordsKey)
    }

    private func loadPendingDeletedModeRecords() {
        guard let data = UserDefaults.standard.data(
            forKey: Self.pendingDeletedModeRecordsKey
        ),
        let records = try? JSONDecoder().decode([FocusModeRecord].self, from: data) else {
            return
        }
        pendingDeletedModeRecords = Dictionary(
            uniqueKeysWithValues: records.map { ($0.id, $0) }
        )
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
        try await mutateModeRemote(record, kind: .upsert)
    }

    private func updateModeRemote(_ mode: FocusMode, userId: UUID) async throws {
        let record = FocusModeRecord(from: mode, userId: userId)
        try await mutateModeRemote(record, kind: .upsert)
    }

    private func deleteModeRemote(id: UUID, userId: UUID) async throws {
        let record = pendingDeletedModeRecords[id]
            ?? FocusModeRecord(tombstoneID: id, userId: userId)
        try await mutateModeRemote(record, kind: .delete)
    }

    private func mutateModeRemote(
        _ payload: FocusModeRecord,
        kind: SyncMutationKind
    ) async throws {
        let existingDescriptor = pendingModeMutations[payload.id]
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
        pendingModeMutations[payload.id] = descriptor
        savePendingModeMutations()

        for _ in 0..<3 {
            let result: SharedSyncMutationResult<FocusModeRecord> =
                try await SharedRecordMutationClient.mutate(
                    using: supabase,
                    rpc: "mutate_focus_mode",
                    descriptor: descriptor,
                    payload: payload
                )

            guard let authoritative = result.authoritativeRecord else {
                if result.outcome == .staleRevision {
                    throw SharedRecordMutationClientError.unresolvedConflict
                }
                pendingModeMutations.removeValue(forKey: payload.id)
                savePendingModeMutations()
                return
            }

            recordRevisions[authoritative.id] = authoritative.revision ?? 0

            switch result.outcome {
            case .applied, .alreadyApplied:
                pendingModeMutations.removeValue(forKey: payload.id)
                pendingDeletedModeRecords.removeValue(forKey: payload.id)
                savePendingModeMutations()
                savePendingDeletedModeRecords()
                reconcileAuthoritativeMode(
                    authoritative,
                    replacingLocalID: payload.id
                )
                return

            case .staleRevision:
                if StaleRevisionPolicy.shouldAcceptRemote(
                    isLocallyDirty: wasAlreadyPending,
                    remoteIsDeleted: authoritative.deletedAt != nil
                ) {
                    pendingModeMutations.removeValue(forKey: payload.id)
                    pendingDeletedModeRecords.removeValue(forKey: payload.id)
                    savePendingModeMutations()
                    savePendingDeletedModeRecords()
                    reconcileAuthoritativeMode(
                        authoritative,
                        replacingLocalID: payload.id
                    )
                    return
                }

                descriptor = descriptor.rebased(
                    on: authoritative.revision ?? 0
                )
                pendingModeMutations[payload.id] = descriptor
                savePendingModeMutations()
            }
        }

        throw SharedRecordMutationClientError.unresolvedConflict
    }

    private func reconcileAuthoritativeMode(
        _ record: FocusModeRecord,
        replacingLocalID localID: UUID? = nil
    ) {
        if record.deletedAt != nil {
            if let localID {
                modeManager.deleteModeFromSync(id: localID)
            }
            modeManager.deleteModeFromSync(id: record.id)
            return
        }

        var mode = record.toFocusMode()
        if let local = modeManager.modes.first(where: {
            $0.id == record.id || $0.id == localID
        }) {
            #if os(iOS)
            mode.appSelectionData = local.appSelectionData
            #endif
        }

        if let localID, localID != record.id {
            modeManager.deleteModeFromSync(id: localID)
        }
        modeManager.upsertModeFromSync(mode)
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

    private func persistQueuedUpsert(for id: UUID) {
        if pendingModeMutations[id] == nil {
            pendingModeMutations[id] = SyncMutationDescriptor(
                recordID: id,
                mutationID: UUID(),
                baseRevision: recordRevisions[id] ?? 0,
                modifiedByDeviceID: DeviceInfo.currentSyncDeviceUUID,
                kind: .upsert
            )
        }
        savePendingModeMutations()
    }

    private func recordSuccessfulModeSync(_ id: UUID) {
        pendingModeSyncIds.remove(id)
        failedModeSyncIds.remove(id)
        pendingModeMutations.removeValue(forKey: id)
        pendingDeletedModeRecords.removeValue(forKey: id)
        savePendingModeMutations()
        savePendingDeletedModeRecords()
        rememberSyncedModeIds([id])

        if failedModeSyncIds.isEmpty {
            syncError = nil
        }
    }

    private func recordFailedModeSync(_ id: UUID, error: Error) {
        pendingModeSyncIds.insert(id)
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

/// Supabase row representation of FocusMode
struct FocusModeRecord: Codable, Sendable {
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
    let revision: Int64?
    let modifiedAt: Date?
    let modifiedByDeviceID: UUID?
    let lastMutationID: UUID?
    let deletedAt: Date?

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
        case revision
        case modifiedAt = "modified_at"
        case modifiedByDeviceID = "modified_by_device_id"
        case lastMutationID = "last_mutation_id"
        case deletedAt = "deleted_at"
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
        self.revision = nil
        self.modifiedAt = nil
        self.modifiedByDeviceID = nil
        self.lastMutationID = nil
        self.deletedAt = nil
    }

    init(tombstoneID: UUID, userId: UUID) {
        self.id = tombstoneID
        self.userId = userId
        self.name = "Deleted routine \(tombstoneID.uuidString.prefix(8))"
        self.icon = "timer"
        self.color = "F7F8FA"
        self.durationSeconds = 1500
        self.isStrictMode = false
        self.websiteDomains = []
        self.themeGradientPrimary = nil
        self.themeGradientSecondary = nil
        self.createdAt = Date()
        self.lastUsedAt = nil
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
