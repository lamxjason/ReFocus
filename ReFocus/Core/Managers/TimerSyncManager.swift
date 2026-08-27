import Foundation
import Supabase
import Combine
#if os(iOS)
import FamilyControls
#endif

/// Manages real-time timer synchronization via Supabase Realtime
@MainActor
final class TimerSyncManager: ObservableObject {
    static let shared = TimerSyncManager()

    // MARK: - Published State

    @Published private(set) var timerState: SharedTimerState?
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var syncError: Error?
    @Published private(set) var lastFinalizedSession: FocusSession?
    @Published private(set) var lastAdoptedStartMessage: String?

    // MARK: - Local Timer for UI Updates

    @Published private(set) var displayRemainingTime: TimeInterval = 0
    private var localTimerTask: Task<Void, Never>?
    private var lastPublishedDisplaySeconds: Int?
    private var activeTimerOrigin: TimerOrigin = .local

    // MARK: - Callbacks for Enforcement

    var onTimerActivated: ((SharedTimerState) async -> Void)?
    var onTimerDeactivated: (() async -> LocalEnforcementSnapshot?)?
    var onTimerUpdated: ((SharedTimerState) async -> Void)?

    // MARK: - Current Session Info (for Live Activity)

    private var currentModeName: String = "Focus"
    private var currentModeIcon: String = "timer"

    /// True when the active session was started with Session Lock.
    var isCurrentSessionStrict: Bool {
        guard let state = timerState, state.isActive else { return false }
        return isHardModeSession(state)
    }

    /// True when the active timer is owned entirely by this device.
    var isCurrentSessionLocal: Bool {
        timerState?.isActive == true && activeTimerOrigin == .local
    }

    // MARK: - Private

    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private let remoteClient: any FocusSessionRemoteClient
    private let liveActivityManager = LiveActivityManager.shared
    private var finalizedSessionIds: Set<UUID> = []
    private var hasReconciledLocalSessionThisLaunch = false
    private static let pendingRemoteStopKey = "pendingRemoteTimerStop"

    private struct PendingRemoteTimerStop: Codable {
        let userId: String
        /// Session that was stopped offline. Nil only for legacy queued stops.
        let sessionId: String?
        let commandId: UUID
        let expectedVersion: Int64?
        let kind: FocusSessionCommand.Kind
        let completionReason: FocusSessionEndReason
        let queuedAt: Date

        enum CodingKeys: String, CodingKey {
            case userId
            case sessionId
            case commandId
            case expectedVersion
            case kind
            case completionReason
            // Read-only compatibility with queues written before explicit
            // end reasons replaced the completed boolean.
            case completed
            case queuedAt
        }

        init(
            userId: String,
            sessionId: String?,
            commandId: UUID,
            expectedVersion: Int64?,
            kind: FocusSessionCommand.Kind,
            completionReason: FocusSessionEndReason,
            queuedAt: Date
        ) {
            self.userId = userId
            self.sessionId = sessionId
            self.commandId = commandId
            self.expectedVersion = expectedVersion
            self.kind = kind
            self.completionReason = completionReason
            self.queuedAt = queuedAt
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            userId = try container.decode(String.self, forKey: .userId)
            sessionId = try container.decodeIfPresent(String.self, forKey: .sessionId)
            let legacyCompleted = try container.decodeIfPresent(Bool.self, forKey: .completed) ?? false
            queuedAt = try container.decode(Date.self, forKey: .queuedAt)
            commandId = try container.decodeIfPresent(UUID.self, forKey: .commandId) ?? UUID()
            expectedVersion = try container.decodeIfPresent(Int64.self, forKey: .expectedVersion)
            kind = try container.decodeIfPresent(FocusSessionCommand.Kind.self, forKey: .kind)
                ?? (legacyCompleted ? .reconcileExpiry : .stop)
            completionReason = try container.decodeIfPresent(
                FocusSessionEndReason.self,
                forKey: .completionReason
            ) ?? (legacyCompleted ? .expired : .userEnded)
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(userId, forKey: .userId)
            try container.encodeIfPresent(sessionId, forKey: .sessionId)
            try container.encode(commandId, forKey: .commandId)
            try container.encodeIfPresent(expectedVersion, forKey: .expectedVersion)
            try container.encode(kind, forKey: .kind)
            try container.encode(completionReason, forKey: .completionReason)
            try container.encode(queuedAt, forKey: .queuedAt)
        }

        var command: FocusSessionCommand {
            FocusSessionCommand(
                commandId: commandId,
                kind: kind,
                expectedSessionId: sessionId.flatMap(UUID.init(uuidString:)),
                expectedVersion: expectedVersion,
                completionReason: completionReason
            )
        }
    }

    private init(
        remoteClient: any FocusSessionRemoteClient = SupabaseFocusSessionRemoteClient()
    ) {
        self.remoteClient = remoteClient
    }

    private enum TimerOrigin {
        case local
        case synced
    }

    // MARK: - Subscription

    /// Subscribe to timer state changes for the current user
    func subscribe() async throws {
        try await subscribe(requiresPaidAccess: true)
    }

    /// Keep only the authoritative timer channel after Premium lapses.
    ///
    /// The database exposes no saved sync data here: RLS and
    /// `get_or_create_timer_state` return only an active/recent cleanup row.
    /// This channel exists solely so a remote stop can still clear blockers.
    func subscribeForActiveSessionCleanup() async throws {
        try await subscribe(requiresPaidAccess: false)
    }

    private func subscribe(requiresPaidAccess: Bool) async throws {
        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        if requiresPaidAccess {
            try requirePremiumSyncEntitlement()
        } else {
            guard supabase.isAuthenticated else {
                throw SupabaseError.notAuthenticated
            }
        }
        let userId = try supabase.requireUserId()

        let channel = supabase.client.realtimeV2.channel("timer-\(userId.uuidString)")

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "timer_states",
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

        await fetchCurrentState(
            userId: userId,
            allowsActiveSessionCleanup: !requiresPaidAccess
        )
    }

    /// Unsubscribe from realtime updates
    func unsubscribe() async {
        subscriptionID = UUID()
        realtimeTask?.cancel()
        realtimeTask = nil
        await realtimeChannel?.unsubscribe()
        realtimeChannel = nil
        isConnected = false
        if timerState?.isActive == true {
            // Transport loss, sign-out, or entitlement lapse must not freeze
            // an already-running local countdown or leave its expiry stranded.
            startDisplayTimer()
        } else {
            stopDisplayTimer()
        }
    }

    /// Pull the latest timer row (reconnect / manual refresh).
    /// Replays a queued offline stop when the cloud row is still active.
    func fetchCurrentState() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        await fetchCurrentState(
            userId: userId,
            allowsActiveSessionCleanup: false
        )
    }

    /// Cross-account safety: drop the previous account's timer state so a
    /// different signed-in account neither sees nor writes against it.
    func clearLocalStateForAccountChange() {
        stopDisplayTimer()
        timerState = nil
        lastFinalizedSession = nil
        displayRemainingTime = 0
        syncError = nil
        clearPendingRemoteStop()
    }

    /// Drops a consumed completion so a remounted Focus view cannot replay the sheet.
    func acknowledgeFinalizedSession(_ sessionId: UUID) {
        guard lastFinalizedSession?.id == sessionId else { return }
        lastFinalizedSession = nil
    }

    // MARK: - Timer Control

    /// Start a new timer (syncs to all devices)
    func startTimer(
        duration: TimeInterval,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = [],
        isStrict: Bool = false
    ) async throws {
        let existingId = timerState?.activeSessionId ?? timerState?.id
        let decision = FocusRemoteStartPlanner.decide(
            localIsActive: timerState?.isActive == true,
            localSessionId: existingId,
            isStrictLocked: isActiveSessionStrictLocked
        )
        if !decision.shouldCallRemote {
            lastAdoptedStartMessage = decision.message
            return
        }
        lastAdoptedStartMessage = nil
        try requirePremiumSyncEntitlement()
        let deviceId = DeviceInfo.currentDeviceId

        if let name = modeName {
            currentModeName = name
        }
        if let icon = modeIcon {
            currentModeIcon = icon
        }
        let request = StartFocusSessionRequest(
            commandId: UUID(),
            sessionId: UUID(),
            durationSeconds: max(1, Int(duration)),
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains,
            protectionLevel: isStrict ? .strict : .soft,
            minimumExitAt: minimumExitAt(for: duration, isStrict: isStrict),
            originDeviceId: deviceId
        )
        let result = try await remoteClient.start(request)
        syncError = nil
        await handleStateUpdate(result.state)
    }

    /// Start a new timer with duration in minutes (syncs to all devices)
    func startTimer(
        durationMinutes: Int,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = [],
        isStrict: Bool = false
    ) async throws {
        try await startTimer(
            duration: TimeInterval(durationMinutes * 60),
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains,
            isStrict: isStrict
        )
    }

    /// Start a timer with a focus mode (syncs to all devices)
    func startTimer(with mode: FocusMode) async throws {
        try await startTimer(
            duration: mode.duration,
            modeId: mode.id,
            modeName: mode.name,
            modeIcon: mode.icon,
            activeWebsiteDomains: mode.websiteDomains
        )
    }

    /// Start a local-only timer without writing to Supabase.
    /// Owns countdown + `timerState` so Focus UI can leave the hierarchy
    /// (tab / sidebar switch) without killing the session.
    func startLocalTimer(
        duration: TimeInterval,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = [],
        isStrict: Bool = false,
        sessionId: UUID? = nil,
        startTime: Date? = nil,
        endTime: Date? = nil
    ) async {
        if FocusStartAdoption.shouldAdoptExisting(isActive: timerState?.isActive == true) {
            return
        }
        let userId = supabase.currentUserId ?? UUID()
        let deviceId = DeviceInfo.currentDeviceId

        if let name = modeName {
            currentModeName = name
        }
        if let icon = modeIcon {
            currentModeIcon = icon
        }
        let authoritativeStartTime = startTime ?? Date()
        let authoritativeDuration: TimeInterval
        if let startTime, let endTime {
            authoritativeDuration = max(1, endTime.timeIntervalSince(startTime))
        } else {
            authoritativeDuration = max(1, duration)
        }
        var newState = SharedTimerState.inactive(userId: userId, deviceId: deviceId)
        newState.activate(
            duration: duration,
            deviceId: deviceId,
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains,
            protectionLevel: isStrict ? .strict : .soft,
            minimumExitAt: minimumExitAt(
                for: authoritativeDuration,
                isStrict: isStrict,
                startingAt: authoritativeStartTime
            )
        )

        if let sessionId {
            newState.activeSessionId = sessionId
        }
        if let startTime, let endTime {
            newState.startTime = startTime
            newState.endTime = endTime
            newState.plannedDurationSeconds = Int(endTime.timeIntervalSince(startTime))
        }

        timerState = newState
        activeTimerOrigin = .local
        startDisplayTimer()
        persistLocalSessionRecord(from: newState)

        await onTimerActivated?(newState)
        WidgetDataManager.shared.updateSessionState(isActive: true, endTime: newState.endTime)
        registerTimerSessionBoundaryIfNeeded(for: newState)

        if let endTime = newState.endTime {
            let planned = TimeInterval(newState.plannedDurationSeconds ?? Int(duration))
            liveActivityManager.startLiveActivity(
                sessionId: newState.activeSessionId ?? newState.id,
                durationMinutes: max(1, Int(planned / 60)),
                modeName: currentModeName,
                modeIcon: currentModeIcon,
                endTime: endTime
            )
        }
        await reconcilePendingEmergencyExit(with: newState)
    }

    /// Start a local-only timer with duration in minutes.
    func startLocalTimer(
        durationMinutes: Int,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = [],
        isStrict: Bool = false
    ) async {
        await startLocalTimer(
            duration: TimeInterval(durationMinutes * 60),
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains,
            isStrict: isStrict
        )
    }

    /// Resume a force-quit local session from the persisted record.
    func resumeLocalTimer(from record: LocalSessionRecord) async {
        guard !record.hasEnded else { return }
        let remaining = max(1, record.endTime.timeIntervalSinceNow)
        await startLocalTimer(
            duration: remaining,
            modeName: record.modeName,
            activeWebsiteDomains: record.blockedWebsites,
            isStrict: record.isStrict,
            sessionId: record.id,
            startTime: record.startTime,
            endTime: record.endTime
        )
    }

    /// Stop the current timer (syncs to all devices).
    ///
    /// Deliberately NO entitlement check: starting a synced session requires
    /// the yearly plan, but ENDING one must never be gated — a subscription
    /// lapse or sign-out mid-session would otherwise leave the user blocked
    /// with no way out (same never-trap principle as the strict-mode exits).
    func stopTimer(reason: FocusSessionEndReason) async throws {
        if activeTimerOrigin == .local {
            await stopLocalTimer(reason: reason)
            return
        }

        guard let state = timerState, state.isActive else { return }
        guard let expectedSessionId = TimerWritePlanner.expectedSessionId(forActiveState: state) else {
            return
        }
        let deviceId = DeviceInfo.currentDeviceId
        let commandId = UUID()
        let commandKind: FocusSessionCommand.Kind = reason.recordsCompletedFocus
            ? .reconcileExpiry
            : .stop

        do {
            let result: FocusSessionCommandResult
            if reason.recordsCompletedFocus {
                result = try await remoteClient.reconcileExpiry(
                    commandId: commandId,
                    deviceId: deviceId
                )
            } else {
                result = try await remoteClient.stop(
                    StopFocusSessionRequest(
                        commandId: commandId,
                        expectedSessionId: expectedSessionId,
                        expectedVersion: state.stateVersion,
                        completionReason: reason,
                        deviceId: deviceId
                    )
                )
            }

            clearPendingRemoteStop()
            syncError = nil
            await handleStateUpdate(result.state)
        } catch {
            queuePendingRemoteStop(
                userId: state.userId,
                sessionId: expectedSessionId,
                commandId: commandId,
                expectedVersion: state.stateVersion,
                kind: commandKind,
                completionReason: reason
            )
            throw error
        }
    }

    /// Stop the current local-only timer without writing to Supabase.
    func stopLocalTimer(reason: FocusSessionEndReason) async {
        guard var state = timerState, state.isActive else { return }

        let activeState = state
        let shouldFinalizeLocally = activeTimerOrigin == .local
        let deviceId = DeviceInfo.currentDeviceId
        state.deactivate(deviceId: deviceId)

        // If the user is paid+signed-in, remember to deactivate the cloud row later.
        if canUsePremiumSync && loadPendingRemoteStop() == nil {
            queuePendingRemoteStop(
                userId: state.userId,
                sessionId: activeState.activeSessionId ?? activeState.id,
                commandId: UUID(),
                expectedVersion: activeState.stateVersion,
                kind: reason.recordsCompletedFocus ? .reconcileExpiry : .stop,
                completionReason: reason
            )
        }

        timerState = state
        activeTimerOrigin = .local
        stopDisplayTimer()

        let deactivation = await onTimerDeactivated?()
        premium.completeEmergencyExitRedemption(
            endedSessionId: activeState.activeSessionId ?? activeState.id,
            hasActiveSession: false,
            enforcementConfirmedInactive: deactivation?.isFullyInactive == true
        )
        WidgetDataManager.shared.updateSessionState(isActive: false, endTime: nil)
        await liveActivityManager.endLiveActivity(completed: reason.recordsCompletedFocus)
        if shouldFinalizeLocally,
           OnboardingProofStartPlanner.shouldFinalizeFailedCheck(reasonRaw: reason.rawValue) {
            await finalizeLocalSessionIfNeeded(from: activeState, reason: reason)
        }
        LocalSessionRecord.clear()
        #if os(iOS)
        DeviceActivityScheduler.shared.unregisterTimerSessionBoundaries()
        #endif
    }

    private func registerTimerSessionBoundaryIfNeeded(for state: SharedTimerState) {
        #if os(iOS)
        guard let end = state.endTime else { return }
        DeviceActivityScheduler.shared.registerTimerSessionBoundary(
            sessionId: state.activeSessionId ?? state.id,
            endTime: end
        )
        #endif
    }

    func persistLocalSessionRecord(from state: SharedTimerState? = nil) {
        let state = state ?? timerState
        guard let state, state.isActive, let start = state.startTime, let end = state.endTime else {
            return
        }

        #if os(iOS)
        let appCount = BlockEnforcementManager.shared.localAppSelection.appCount
        #elseif os(macOS)
        let appCount = MacAppBlocker.shared.blockedBundleIds.count
        #else
        let appCount = 0
        #endif

        let domains = state.activeWebsiteDomains
        let sessionId = state.activeSessionId ?? state.id
        LocalSessionRecord(
            id: sessionId,
            startTime: start,
            endTime: end,
            plannedDurationSeconds: state.plannedDurationSeconds ?? Int(end.timeIntervalSince(start)),
            isStrict: isHardModeSession(state),
            modeName: state.modeName,
            blockedWebsiteCount: domains.count,
            blockedAppCount: appCount,
            blockedWebsites: domains,
            enforcementOverallState: recordedEnforcementState(for: sessionId)
        ).save()
    }

    /// Relaunch reconciliation for device-local sessions. A force-quit left
    /// shields/filter applied with no owner. Resume if the record is still
    /// running; otherwise credit the finished session and sweep.
    func reconcileLocalSessionAfterRelaunch() {
        guard !hasReconciledLocalSessionThisLaunch else { return }
        hasReconciledLocalSessionThisLaunch = true
        guard !(timerState?.isActive ?? false) else { return }

        guard let record = LocalSessionRecord.load() else {
            BlockEnforcementManager.shared.clearStaleEnforcementAfterRelaunch()
            return
        }

        if record.hasEnded {
            let session = FocusSession(
                id: record.id,
                userId: supabase.currentUserId ?? UUID(),
                deviceId: DeviceInfo.currentDeviceId,
                startTime: record.startTime,
                endTime: record.endTime,
                plannedDurationSeconds: record.plannedDurationSeconds,
                actualDurationSeconds: record.plannedDurationSeconds,
                wasCompleted: true,
                blockedWebsiteCount: record.blockedWebsiteCount,
                blockedAppCount: record.blockedAppCount,
                blockedWebsites: record.blockedWebsites,
                modeName: record.modeName,
                isHardMode: record.isStrict,
                enforcementOverallState: record.enforcementOverallState
                    ?? recordedEnforcementState(for: record.id)
            )
            StatsManager.shared.recordSession(session)
            LocalSessionRecord.clear()
            BlockEnforcementManager.shared.clearStaleEnforcementAfterRelaunch()
            return
        }

        Task {
            await resumeLocalTimer(from: record)
        }
    }

    /// Extend the current timer by additional seconds
    func extendTimer(by seconds: TimeInterval) async throws {
        if activeTimerOrigin == .local {
            await extendLocalTimer(by: seconds)
            return
        }

        try requirePremiumSyncEntitlement()
        guard let state = timerState, state.isActive else { return }
        guard let expectedSessionId = TimerWritePlanner.expectedSessionId(forActiveState: state) else {
            return
        }

        let deviceId = DeviceInfo.currentDeviceId
        let result = try await remoteClient.extend(
            ExtendFocusSessionRequest(
                commandId: UUID(),
                expectedSessionId: expectedSessionId,
                expectedVersion: state.stateVersion,
                extensionSeconds: max(1, Int(seconds)),
                deviceId: deviceId
            )
        )
        syncError = nil
        await handleStateUpdate(result.state)
    }

    /// Extend the current local-only timer without writing to Supabase.
    func extendLocalTimer(by seconds: TimeInterval) async {
        guard var state = timerState, state.isActive else { return }

        let deviceId = DeviceInfo.currentDeviceId
        state.extend(by: seconds, deviceId: deviceId)

        timerState = state
        activeTimerOrigin = .local

        await onTimerUpdated?(state)

        if let remaining = state.remainingTime, let endTime = state.endTime {
            liveActivityManager.updateLiveActivity(
                remainingSeconds: Int(remaining),
                isPaused: false,
                modeName: currentModeName,
                endTime: endTime
            )
        }

        WidgetDataManager.shared.updateSessionState(isActive: true, endTime: state.endTime)
    }

    // MARK: - Private Methods

    private func minimumExitAt(
        for duration: TimeInterval,
        isStrict: Bool,
        startingAt startTime: Date = Date()
    ) -> Date? {
        guard isStrict else { return nil }
        let configuredCommitment = HardModeManager.shared.config.minimumCommitmentTime
        let delay = configuredCommitment > 0
            ? min(duration, configuredCommitment)
            : duration
        return startTime.addingTimeInterval(max(1, delay))
    }

    private func fetchCurrentState(
        userId: UUID,
        allowsActiveSessionCleanup: Bool
    ) async {
        guard canUsePremiumSync || allowsActiveSessionCleanup else {
            syncError = SyncCoordinatorError.premiumRequired
            return
        }

        do {
            let state = try await remoteClient.fetchCurrent()
            let pending = loadPendingRemoteStop().flatMap {
                $0.userId == userId.uuidString ? $0 : nil
            }
            let localState = activeTimerOrigin == .local ? timerState : nil
            let reconciliation = FocusSessionReconciliation.decision(
                local: localState,
                remote: state,
                queuedCommand: pending?.command,
                now: Date()
            )

            // Offline commands apply only to the exact session version they
            // observed. A different device's newer cloud truth always wins.
            if let pending, reconciliation == .applyQueuedStop,
               shouldApplyPendingRemoteStop(pending: pending, remoteState: state) {
                timerState = state
                activeTimerOrigin = .synced
                try await replayPendingRemoteStop(pending, remoteState: state)
                return
            }

            if reconciliation == .reconcileExpiry {
                let result = try await remoteClient.reconcileExpiry(
                    commandId: pending?.commandId ?? UUID(),
                    deviceId: DeviceInfo.currentDeviceId
                )
                clearPendingRemoteStop()
                await handleStateUpdate(result.state)
                return
            }

            if pending != nil, reconciliation == .discardStaleCommand {
                clearPendingRemoteStop()
            }

            if (reconciliation == .keepLocal || reconciliation == .promoteLocal),
               localState?.isActive == true {
                // Preserve a local-only lock. A different remote session id
                // must not replace it on fetchCurrentState.
                startDisplayTimer()
                if let localState {
                    await reconcilePendingEmergencyExit(with: localState)
                }
                return
            }

            timerState = state
            activeTimerOrigin = .synced

            if state.isActive && !state.hasExpired {
                startDisplayTimer()
                await onTimerActivated?(state)
                registerTimerSessionBoundaryIfNeeded(for: state)
                await reconcilePendingEmergencyExit(with: state)
            } else if state.isActive && state.hasExpired {
                do {
                    try await stopTimer(reason: .expired)
                } catch {
                    await stopLocalTimer(reason: .expired)
                }
            } else {
                if let sessionId = pending?.sessionId.flatMap(UUID.init(uuidString:)) {
                    _ = await finalizeSyncedSession(sessionId: sessionId)
                }
                clearPendingRemoteStop()
                if let pendingSessionId =
                    premium.pendingEmergencyExitSessionId {
                    let deactivation = await BlockEnforcementManager.shared.deactivate(
                        sessionId: pendingSessionId
                    )
                    premium.completeEmergencyExitRedemption(
                        endedSessionId: nil,
                        hasActiveSession: false,
                        enforcementConfirmedInactive: deactivation.isFullyInactive
                    )
                }
            }
        } catch {
            syncError = error
        }
    }

    private func queuePendingRemoteStop(
        userId: UUID,
        sessionId: UUID,
        commandId: UUID,
        expectedVersion: Int64?,
        kind: FocusSessionCommand.Kind,
        completionReason: FocusSessionEndReason
    ) {
        let pending = PendingRemoteTimerStop(
            userId: userId.uuidString,
            sessionId: sessionId.uuidString,
            commandId: commandId,
            expectedVersion: expectedVersion,
            kind: kind,
            completionReason: completionReason,
            queuedAt: Date()
        )
        guard let data = try? JSONEncoder().encode(pending) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingRemoteStopKey)
    }

    private func replayPendingRemoteStop(
        _ pending: PendingRemoteTimerStop,
        remoteState: SharedTimerState
    ) async throws {
        let result: FocusSessionCommandResult
        if pending.kind == .reconcileExpiry {
            result = try await remoteClient.reconcileExpiry(
                commandId: pending.commandId,
                deviceId: DeviceInfo.currentDeviceId
            )
        } else {
            guard let sessionId = pending.sessionId.flatMap(UUID.init(uuidString:)) else {
                clearPendingRemoteStop()
                return
            }
            result = try await remoteClient.stop(
                StopFocusSessionRequest(
                    commandId: pending.commandId,
                    expectedSessionId: sessionId,
                    expectedVersion: pending.expectedVersion ?? remoteState.stateVersion,
                    completionReason: pending.completionReason,
                    deviceId: DeviceInfo.currentDeviceId
                )
            )
        }

        clearPendingRemoteStop()
        syncError = nil
        await handleStateUpdate(result.state)
        if !result.state.isActive,
           let sessionId = pending.sessionId.flatMap(UUID.init(uuidString:)) {
            _ = await finalizeSyncedSession(sessionId: sessionId)
        }
    }

    /// Session-scoped offline stop: never deactivate a newer cloud session.
    private func shouldApplyPendingRemoteStop(
        pending: PendingRemoteTimerStop,
        remoteState: SharedTimerState
    ) -> Bool {
        TimerOfflineStopPlanner.shouldApply(
            pendingSessionId: pending.sessionId,
            pendingExpectedVersion: pending.expectedVersion,
            pendingQueuedAt: pending.queuedAt,
            remoteSessionId: remoteState.id,
            remoteActiveSessionId: remoteState.activeSessionId,
            remoteStateVersion: remoteState.stateVersion,
            remoteStartTime: remoteState.startTime,
            remoteIsActive: remoteState.isActive
        )
    }

    private func loadPendingRemoteStop() -> PendingRemoteTimerStop? {
        guard let data = UserDefaults.standard.data(forKey: Self.pendingRemoteStopKey),
              let pending = try? JSONDecoder().decode(PendingRemoteTimerStop.self, from: data) else {
            return nil
        }
        // Drop stale queues older than a day.
        guard Date().timeIntervalSince(pending.queuedAt) < 24 * 60 * 60 else {
            clearPendingRemoteStop()
            return nil
        }
        return pending
    }

    private func clearPendingRemoteStop() {
        UserDefaults.standard.removeObject(forKey: Self.pendingRemoteStopKey)
    }

    private func handleRealtimeChange(_ change: AnyAction) async {
        switch change {
        case .insert(let action):
            if let state = try? action.decodeRecord(as: SharedTimerState.self, decoder: RealtimeJSONDecoder.decoder) {
                await handleStateUpdate(state)
            }
        case .update(let action):
            if let state = try? action.decodeRecord(as: SharedTimerState.self, decoder: RealtimeJSONDecoder.decoder) {
                await handleStateUpdate(state)
            }
        case .delete:
            timerState = nil
            stopDisplayTimer()
            _ = await onTimerDeactivated?()
            // End Live Activity when timer is deleted
            await liveActivityManager.endLiveActivity(completed: false)
        }
    }

    private func handleStateUpdate(_ incoming: SharedTimerState) async {
        if let current = timerState,
           incoming.stateVersion < current.stateVersion {
            return
        }

        if !FocusRemoteStartPlanner.shouldApplyRemoteState(
            localIsActive: timerState?.isActive == true,
            localOriginIsLocalOnly: activeTimerOrigin == .local,
            localSessionId: timerState?.activeSessionId ?? timerState?.id,
            incomingSessionId: incoming.activeSessionId ?? incoming.id
        ) {
            lastAdoptedStartMessage = FocusStartAdoption.externalStartMessage(
                isStrictLocked: isActiveSessionStrictLocked
            )
            return
        }

        let state = incoming
        let previousState = timerState
        let wasActive = previousState?.isActive ?? false
        timerState = state
        activeTimerOrigin = .synced

        if state.isActive && !state.hasExpired {
            startDisplayTimer()
            WidgetDataManager.shared.updateSessionState(isActive: true, endTime: state.endTime)
            if !wasActive {
                await onTimerActivated?(state)
                registerTimerSessionBoundaryIfNeeded(for: state)
                // Start Live Activity when timer activated from another device
                if let endTime = state.endTime, let duration = state.plannedDurationSeconds {
                    liveActivityManager.startLiveActivity(
                        sessionId: state.activeSessionId ?? state.id,
                        durationMinutes: duration / 60,
                        modeName: state.modeName ?? currentModeName,
                        modeIcon: state.modeIcon ?? currentModeIcon,
                        endTime: endTime
                    )
                }
            } else {
                await onTimerUpdated?(state)
                // Update Live Activity when timer extended from another device
                if let remaining = state.remainingTime, let endTime = state.endTime {
                    liveActivityManager.updateLiveActivity(
                        remainingSeconds: Int(remaining),
                        isPaused: false,
                        modeName: state.modeName ?? currentModeName,
                        endTime: endTime
                    )
                }
            }
            await reconcilePendingEmergencyExit(with: state)
        } else {
            stopDisplayTimer()
            WidgetDataManager.shared.updateSessionState(isActive: false, endTime: nil)
            if wasActive {
                let deactivation = await onTimerDeactivated?()
                var completed = false
                if let previousState {
                    let sessionId = previousState.activeSessionId ?? previousState.id
                    completed = await finalizeSyncedSession(sessionId: sessionId)?.wasCompleted ?? false
                    premium.completeEmergencyExitRedemption(
                        endedSessionId: sessionId,
                        hasActiveSession: false,
                        enforcementConfirmedInactive: deactivation?.isFullyInactive == true
                    )
                }
                await liveActivityManager.endLiveActivity(completed: completed)
            } else if let pendingSessionId =
                premium.pendingEmergencyExitSessionId {
                // Relaunch crash recovery: clear any persisted platform shield
                // before consuming the already-paid redemption.
                let deactivation = await BlockEnforcementManager.shared.deactivate(
                    sessionId: pendingSessionId
                )
                premium.completeEmergencyExitRedemption(
                    endedSessionId: nil,
                    hasActiveSession: false,
                    enforcementConfirmedInactive: deactivation.isFullyInactive
                )
            }
        }
    }

    /// Relaunch recovery for a StoreKit transaction that was durably reserved
    /// before the app could finish deactivating the strict session.
    private func reconcilePendingEmergencyExit(
        with state: SharedTimerState
    ) async {
        guard state.isActive else {
            if let pendingSessionId = premium.pendingEmergencyExitSessionId {
                let deactivation = await BlockEnforcementManager.shared.deactivate(
                    sessionId: pendingSessionId
                )
                premium.completeEmergencyExitRedemption(
                    endedSessionId: nil,
                    hasActiveSession: false,
                    enforcementConfirmedInactive: deactivation.isFullyInactive
                )
            }
            return
        }
        let sessionId = state.activeSessionId ?? state.id
        guard premium.hasPendingEmergencyExitRedemption(for: sessionId) else {
            return
        }

        do {
            try await stopTimer(reason: .emergencyExit)
        } catch {
            await stopLocalTimer(reason: .emergencyExit)
        }
    }

    @discardableResult
    private func finalizeSyncedSession(sessionId: UUID) async -> FocusSession? {
        if finalizedSessionIds.contains(sessionId) {
            return FocusSessionSyncManager.shared.syncedSessions.first { $0.id == sessionId }
                ?? (lastFinalizedSession?.id == sessionId ? lastFinalizedSession : nil)
        }

        guard let session = await FocusSessionSyncManager.shared.fetchSession(id: sessionId),
              session.finalizedAt != nil else {
            return nil
        }

        finalizedSessionIds.insert(sessionId)
        let stamped = session.withEnforcementOverallState(
            session.enforcementOverallState ?? recordedEnforcementState(for: sessionId)
        )
        StatsManager.shared.recordSession(stamped)
        lastFinalizedSession = stamped
        return stamped
    }

    private func finalizeLocalSessionIfNeeded(
        from activeState: SharedTimerState,
        reason: FocusSessionEndReason
    ) async {
        let sessionId = activeState.activeSessionId ?? activeState.id
        guard !finalizedSessionIds.contains(sessionId) else { return }
        finalizedSessionIds.insert(sessionId)

        let plannedSeconds = max(0, activeState.plannedDurationSeconds ?? 0)
        let now = Date()
        let startTime = activeState.startTime ?? now.addingTimeInterval(-TimeInterval(plannedSeconds))
        let endTime = reason.recordsCompletedFocus ? (activeState.endTime ?? now) : now
        let actualSeconds = max(0, Int(endTime.timeIntervalSince(startTime)))
        let blockedWebsites = Array(WebsiteSyncManager.shared.domains.union(activeState.activeWebsiteDomains)).sorted()

        let session = FocusSession(
            id: sessionId,
            userId: activeState.userId,
            deviceId: DeviceInfo.currentDeviceId,
            startTime: startTime,
            endTime: endTime,
            plannedDurationSeconds: plannedSeconds,
            actualDurationSeconds: actualSeconds,
            wasCompleted: reason.recordsCompletedFocus,
            blockedWebsiteCount: blockedWebsites.count,
            blockedAppCount: currentLocalBlockedAppCount,
            blockedWebsites: blockedWebsites,
            modeName: activeState.modeName,
            isHardMode: isHardModeSession(activeState),
            completionReason: reason,
            finalizedAt: now,
            enforcementOverallState: recordedEnforcementState(for: sessionId),
            createdAt: startTime
        )

        StatsManager.shared.recordSession(session)
        lastFinalizedSession = session
    }

    private var currentLocalBlockedAppCount: Int {
        #if os(iOS)
        return BlockEnforcementManager.shared.localAppSelection.appCount
        #elseif os(macOS)
        return MacAppBlocker.shared.blockedBundleIds.count
        #else
        return 0
        #endif
    }

    func recordedEnforcementState(for sessionId: UUID) -> EnforcementState? {
        let manager = EnforcementReceiptManager.shared
        let snapshotState = manager.localSnapshot.map {
            EnforcementReceipt.resolvedOverallState(
                localAppCount: $0.localAppCount,
                websiteCount: $0.websiteCount,
                app: $0.appEnforcementState,
                website: $0.websiteEnforcementState
            )
        }
        return SessionProtectionHonestyPlanner.recordedState(
            sessionId: sessionId,
            snapshotSessionId: manager.localSnapshot?.sessionId,
            snapshotOverallState: snapshotState,
            receiptOverallState: manager.receipts.first(where: { $0.sessionId == sessionId })?.overallState
        )
    }

    private func isHardModeSession(_ state: SharedTimerState) -> Bool {
        state.protectionLevel == .strict
    }

    /// True when an EXTERNAL quick-stop must be refused because the active
    /// session is a locked strict-mode session. Strict mode is a commitment
    /// device: its only sanctioned exits are the in-app emergency exit (paid,
    /// after the minimum commitment) or letting the timer finish. The Siri Stop
    /// intent, the Control Center toggles, the `refocus://stop` deep link, and
    /// the Live Activity End button are all quick-stops that must honor the
    /// commitment instead of silently bypassing it.
    ///
    /// This is checked at those external call sites only — never inside
    /// `stopTimer`/`stopLocalTimer` — so the in-app emergency-exit flow (which
    /// stops the session after payment) is never blocked and the user is never
    /// trapped.
    var isActiveSessionStrictLocked: Bool {
        guard let state = timerState, state.isActive, !state.hasExpired else { return false }
        return isHardModeSession(state)
    }

    // MARK: - Local Timer for Display

    private func startDisplayTimer() {
        stopDisplayTimer()

        localTimerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self = self,
                      let state = self.timerState,
                      state.isActive,
                      let remaining = state.remainingTime else {
                    break
                }

                if DisplayTickPlanner.shouldPublishDisplayRemaining(
                    previousPublishedSeconds: self.lastPublishedDisplaySeconds,
                    remaining: remaining
                ) {
                    self.displayRemainingTime = remaining
                    self.lastPublishedDisplaySeconds = max(0, Int(remaining))
                }

                if remaining <= 0 {
                    // Timer expired
                    if self.activeTimerOrigin == .synced {
                        do {
                            try await self.stopTimer(reason: .expired)
                        } catch {
                            await self.stopLocalTimer(reason: .expired)
                        }
                    } else {
                        await self.stopLocalTimer(reason: .expired)
                    }
                    break
                }

                try? await Task.sleep(nanoseconds: DisplayTickPlanner.logicTickNanoseconds)
            }
        }
    }

    private func stopDisplayTimer() {
        localTimerTask?.cancel()
        localTimerTask = nil
        lastPublishedDisplaySeconds = nil
        displayRemainingTime = 0
    }

    private var canUsePremiumSync: Bool {
        supabase.isAuthenticated && premium.canUsePremiumSync
    }

    private func requirePremiumSyncEntitlement() throws {
        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            throw SyncCoordinatorError.premiumRequired
        }
    }
}

@MainActor
enum FocusTimerStartPolicy {
    struct Snapshot {
        let mode: FocusMode?
        let activeModeWebsiteDomains: [String]
        let activeSessionWebsiteDomains: [String]
        let hasProtectionTargets: Bool
        let startRefusalReason: StartRefusalReason?
    }

    enum StartRefusalReason: Equatable {
        case noProtectionTargets
        case safariWebsiteBlockingOff
        case macWebsiteBlockingUnavailable
        case macWebsiteBlockingOff
        case macAccessibilityOff

        var dialog: String {
            switch self {
            case .noProtectionTargets:
                return "Add one app or website in ReFocus before starting Focus."
            case .safariWebsiteBlockingOff:
                return "Turn on Safari before starting website Focus."
            case .macWebsiteBlockingUnavailable:
                return "Chrome still opens. Set up Mac before starting Focus."
            case .macWebsiteBlockingOff:
                return "Turn on Mac before Focus. Chrome still opens until it is on."
            case .macAccessibilityOff:
                return "Allow Accessibility before starting app Focus."
            }
        }
    }

    enum StartResult {
        case started
        case adoptedExisting
        case refused(StartRefusalReason)

        var didStart: Bool {
            switch self {
            case .started, .adoptedExisting: return true
            case .refused: return false
            }
        }

        var refusalReason: StartRefusalReason? {
            if case let .refused(reason) = self { return reason }
            return nil
        }

        var refusalDialog: String {
            refusalReason?.dialog ?? "Open ReFocus to finish setup before starting Focus."
        }
    }

    static func mode(for id: String?) -> FocusMode? {
        guard let id else { return FocusModeManager.shared.selectedMode }
        return FocusModeManager.shared.modes.first { $0.id.uuidString == id }
            ?? FocusModeManager.shared.selectedMode
    }

    static func snapshot(mode: FocusMode? = FocusModeManager.shared.selectedMode) -> Snapshot {
        let modeDomains = Array(normalizedDomains(from: mode?.websiteDomains ?? [])).sorted()
        let sessionDomains = Array(WebsiteSyncManager.shared.domains.union(modeDomains)).sorted()
        let hasApps = hasLocalAppTargets(mode: mode)

        let baseSnapshot = Snapshot(
            mode: mode,
            activeModeWebsiteDomains: modeDomains,
            activeSessionWebsiteDomains: sessionDomains,
            hasProtectionTargets: hasApps || !sessionDomains.isEmpty,
            startRefusalReason: nil
        )

        return Snapshot(
            mode: baseSnapshot.mode,
            activeModeWebsiteDomains: baseSnapshot.activeModeWebsiteDomains,
            activeSessionWebsiteDomains: baseSnapshot.activeSessionWebsiteDomains,
            hasProtectionTargets: baseSnapshot.hasProtectionTargets,
            startRefusalReason: startReadiness(for: baseSnapshot, allowEmptyProtection: false)
        )
    }

    static func preparePolicy(mode: FocusMode? = FocusModeManager.shared.selectedMode) -> Snapshot {
        let snapshot = snapshot(mode: mode)
        BlockEnforcementManager.shared.prepareTimerPolicy(mode: mode)
        return snapshot
    }

    @discardableResult
    static func startSyncedOrLocalResult(
        durationMinutes: Int,
        mode: FocusMode? = FocusModeManager.shared.selectedMode,
        allowEmptyProtection: Bool = false
    ) async -> StartResult {
        if FocusStartAdoption.shouldAdoptExisting(
            isActive: TimerSyncManager.shared.timerState?.isActive == true
        ) {
            return .adoptedExisting
        }

        await refreshPlatformWebsiteBlockingStatus()
        let snapshot = snapshot(mode: mode)

        let readiness = startReadiness(for: snapshot, allowEmptyProtection: allowEmptyProtection)
        guard readiness == nil else {
            return .refused(readiness!)
        }

        BlockEnforcementManager.shared.prepareTimerPolicy(mode: snapshot.mode)

        do {
            try await TimerSyncManager.shared.startTimer(
                durationMinutes: durationMinutes,
                modeId: snapshot.mode?.id,
                modeName: snapshot.mode?.name,
                modeIcon: snapshot.mode?.icon,
                activeWebsiteDomains: snapshot.activeModeWebsiteDomains
            )
        } catch {
            await TimerSyncManager.shared.startLocalTimer(
                durationMinutes: durationMinutes,
                modeId: snapshot.mode?.id,
                modeName: snapshot.mode?.name,
                modeIcon: snapshot.mode?.icon,
                activeWebsiteDomains: snapshot.activeModeWebsiteDomains
            )
        }

        return .started
    }

    private static func startReadiness(
        for snapshot: Snapshot,
        allowEmptyProtection: Bool
    ) -> StartRefusalReason? {
        if !allowEmptyProtection && !snapshot.hasProtectionTargets {
            return .noProtectionTargets
        }

        #if os(iOS)
        if !snapshot.activeSessionWebsiteDomains.isEmpty && !SafariContentBlockerManager.shared.isEnabled {
            return .safariWebsiteBlockingOff
        }
        #elseif os(macOS)
        if hasLocalAppTargets(mode: snapshot.mode) && !MacAppBlocker.shared.hasAccessibilityPermission {
            return .macAccessibilityOff
        }
        if !snapshot.activeSessionWebsiteDomains.isEmpty && !NetworkExtensionManager.shared.isEnabled {
            if !NetworkExtensionManager.shared.hasRequiredBlockingEntitlements ||
                NetworkExtensionManager.shared.activationFailureNeedsSignedBuild {
                return .macWebsiteBlockingUnavailable
            }

            return .macWebsiteBlockingOff
        }
        #endif

        return nil
    }

    private static func refreshPlatformWebsiteBlockingStatus() async {
        #if os(iOS)
        await SafariContentBlockerManager.shared.refreshStatus()
        #elseif os(macOS)
        await NetworkExtensionManager.shared.loadFilterConfiguration()
        #endif
    }

    private static func normalizedDomains(from domains: [String]) -> Set<String> {
        Set(
            domains.compactMap { domain in
                let trimmed = domain.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                guard !trimmed.isEmpty else { return nil }
                return trimmed
                    .replacingOccurrences(of: "https://", with: "")
                    .replacingOccurrences(of: "http://", with: "")
                    .replacingOccurrences(of: "www.", with: "")
                    .components(separatedBy: "/")
                    .first
            }
        )
    }

    private static func hasLocalAppTargets(mode: FocusMode?) -> Bool {
        #if os(iOS)
        if BlockEnforcementManager.shared.localAppSelection.hasSelections {
            return true
        }

        if let selection = mode?.appSelection {
            return !selection.applicationTokens.isEmpty
                || !selection.categoryTokens.isEmpty
                || !selection.webDomainTokens.isEmpty
        }

        return false
        #elseif os(macOS)
        return !MacAppBlocker.shared.blockedBundleIds.isEmpty
        #else
        return false
        #endif
    }
}
