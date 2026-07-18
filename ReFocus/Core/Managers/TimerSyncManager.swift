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

    // MARK: - Local Timer for UI Updates

    @Published private(set) var displayRemainingTime: TimeInterval = 0
    private var localTimerTask: Task<Void, Never>?
    private var activeTimerOrigin: TimerOrigin = .local

    // MARK: - Callbacks for Enforcement

    var onTimerActivated: ((SharedTimerState) -> Void)?
    var onTimerDeactivated: (() -> Void)?
    var onTimerUpdated: ((SharedTimerState) -> Void)?

    // MARK: - Current Session Info (for Live Activity)

    private var currentModeName: String = "Focus"
    private var currentModeIcon: String = "timer"
    /// Session-level strict lock. `nil` means "not decided in this process"
    /// (e.g. remote sync activation) — fall back to the mode preset then.
    private var activeSessionIsStrict: Bool?

    /// True when the active session was started with Session Lock.
    var isCurrentSessionStrict: Bool {
        guard let state = timerState, state.isActive else { return false }
        return isHardModeSession(state)
    }

    // MARK: - Private

    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private let liveActivityManager = LiveActivityManager.shared
    private var finalizedSessionIds: Set<UUID> = []
    private static let pendingRemoteStopKey = "pendingRemoteTimerStop"

    private struct PendingRemoteTimerStop: Codable {
        let userId: String
        /// Session that was stopped offline. Nil only for legacy queued stops.
        let sessionId: String?
        let completed: Bool
        let queuedAt: Date
    }

    private init() {}

    private enum TimerOrigin {
        case local
        case synced
    }

    // MARK: - Subscription

    /// Subscribe to timer state changes for the current user
    func subscribe() async throws {
        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()

        // First, fetch current state
        await fetchCurrentState(userId: userId)

        // Then subscribe to realtime changes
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
    }

    /// Unsubscribe from realtime updates
    func unsubscribe() async {
        subscriptionID = UUID()
        realtimeTask?.cancel()
        realtimeTask = nil
        await realtimeChannel?.unsubscribe()
        realtimeChannel = nil
        isConnected = false
        stopDisplayTimer()
    }

    /// Pull the latest timer row (reconnect / manual refresh).
    /// Replays a queued offline stop when the cloud row is still active.
    func fetchCurrentState() async throws {
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        await fetchCurrentState(userId: userId)
    }

    /// Cross-account safety: drop the previous account's timer state so a
    /// different signed-in account neither sees nor writes against it.
    func clearLocalStateForAccountChange() {
        timerState = nil
        lastFinalizedSession = nil
        displayRemainingTime = 0
        syncError = nil
        clearPendingRemoteStop()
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
        try requirePremiumSyncEntitlement()
        let userId = try supabase.requireUserId()
        let deviceId = DeviceInfo.currentDeviceId

        // Store mode info for Live Activity
        if let name = modeName {
            currentModeName = name
        }
        if let icon = modeIcon {
            currentModeIcon = icon
        }
        activeSessionIsStrict = isStrict

        var newState = timerState ?? SharedTimerState.inactive(userId: userId, deviceId: deviceId)
        newState.activate(
            duration: duration,
            deviceId: deviceId,
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains
        )

        // Upsert to Supabase
        try await supabase.client.from("timer_states")
            .upsert(newState, onConflict: "user_id")
            .execute()

        // Optimistic update
        timerState = newState
        activeTimerOrigin = .synced
        startDisplayTimer()

        // Notify enforcement layer
        onTimerActivated?(newState)

        // Update widget data
        WidgetDataManager.shared.updateSessionState(isActive: true, endTime: newState.endTime)

        // Start Live Activity (iOS 16.2+)
        if let endTime = newState.endTime {
            liveActivityManager.startLiveActivity(
                sessionId: newState.activeSessionId ?? newState.id,
                durationMinutes: Int(duration / 60),
                modeName: currentModeName,
                modeIcon: currentModeIcon,
                endTime: endTime
            )
        }
    }

    /// Start a new timer with duration in minutes (syncs to all devices)
    func startTimer(
        durationMinutes: Int,
        modeId: UUID? = nil,
        modeName: String? = nil,
        modeIcon: String? = nil,
        activeWebsiteDomains: [String] = []
    ) async throws {
        try await startTimer(
            duration: TimeInterval(durationMinutes * 60),
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains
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
        let userId = supabase.currentUserId ?? UUID()
        let deviceId = DeviceInfo.currentDeviceId

        if let name = modeName {
            currentModeName = name
        }
        if let icon = modeIcon {
            currentModeIcon = icon
        }
        activeSessionIsStrict = isStrict

        var newState = SharedTimerState.inactive(userId: userId, deviceId: deviceId)
        newState.activate(
            duration: duration,
            deviceId: deviceId,
            modeId: modeId,
            modeName: modeName,
            modeIcon: modeIcon,
            activeWebsiteDomains: activeWebsiteDomains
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

        onTimerActivated?(newState)
        WidgetDataManager.shared.updateSessionState(isActive: true, endTime: newState.endTime)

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
    func stopTimer(completed: Bool = true) async throws {
        guard var state = timerState, state.isActive else { return }

        let activeState = state
        guard let expectedSessionId = TimerWritePlanner.expectedSessionId(forActiveState: activeState) else {
            return
        }
        let deviceId = DeviceInfo.currentDeviceId
        state.deactivate(deviceId: deviceId)

        do {
            // CAS: only deactivate if this session is still the active cloud session.
            let updatedRows: [SharedTimerState] = try await supabase.client.from("timer_states")
                .update(state)
                .eq("user_id", value: state.userId.uuidString)
                .eq("active_session_id", value: expectedSessionId.uuidString)
                .select()
                .execute()
                .value

            if TimerWritePlanner.didWinCompareAndSwap(updatedRows: updatedRows) {
                clearPendingRemoteStop()
            } else {
                // Lost race — another device already stopped or replaced this session.
                clearPendingRemoteStop()
                await fetchCurrentState(userId: state.userId)
                return
            }
        } catch {
            // Offline stop: keep local inactive and replay the stop when we reconnect.
            queuePendingRemoteStop(
                userId: state.userId,
                sessionId: expectedSessionId,
                completed: completed
            )
            throw error
        }

        // Optimistic update
        timerState = state
        activeSessionIsStrict = nil
        stopDisplayTimer()

        // Notify enforcement layer
        onTimerDeactivated?()

        // Update widget data
        WidgetDataManager.shared.updateSessionState(isActive: false, endTime: nil)

        // End Live Activity
        await liveActivityManager.endLiveActivity(completed: completed)

        await finalizeSessionIfNeeded(from: activeState, completed: completed)
    }

    /// Stop the current local-only timer without writing to Supabase.
    func stopLocalTimer(completed: Bool = true) async {
        guard var state = timerState, state.isActive else { return }

        let activeState = state
        let deviceId = DeviceInfo.currentDeviceId
        state.deactivate(deviceId: deviceId)

        // If the user is paid+signed-in, remember to deactivate the cloud row later.
        if canUsePremiumSync {
            queuePendingRemoteStop(
                userId: state.userId,
                sessionId: activeState.activeSessionId ?? activeState.id,
                completed: completed
            )
        }

        timerState = state
        activeTimerOrigin = .local
        activeSessionIsStrict = nil
        stopDisplayTimer()

        onTimerDeactivated?()
        WidgetDataManager.shared.updateSessionState(isActive: false, endTime: nil)
        await liveActivityManager.endLiveActivity(completed: completed)
        await finalizeSessionIfNeeded(from: activeState, completed: completed)
        LocalSessionRecord.clear()
    }

    /// Extend the current timer by additional seconds
    func extendTimer(by seconds: TimeInterval) async throws {
        try requirePremiumSyncEntitlement()
        guard var state = timerState, state.isActive else { return }
        guard let expectedSessionId = TimerWritePlanner.expectedSessionId(forActiveState: state) else {
            return
        }

        let deviceId = DeviceInfo.currentDeviceId
        state.extend(by: seconds, deviceId: deviceId)

        // CAS: only extend if this session is still the active cloud session.
        let updatedRows: [SharedTimerState] = try await supabase.client.from("timer_states")
            .update(state)
            .eq("user_id", value: state.userId.uuidString)
            .eq("active_session_id", value: expectedSessionId.uuidString)
            .select()
            .execute()
            .value

        guard TimerWritePlanner.didWinCompareAndSwap(updatedRows: updatedRows) else {
            await fetchCurrentState(userId: state.userId)
            return
        }

        // Optimistic update
        timerState = state

        // Notify enforcement layer
        onTimerUpdated?(state)

        // Update Live Activity with new end time
        if let remaining = state.remainingTime, let endTime = state.endTime {
            liveActivityManager.updateLiveActivity(
                remainingSeconds: Int(remaining),
                isPaused: false,
                modeName: currentModeName,
                endTime: endTime
            )
        }

        // Update widget data with new end time
        WidgetDataManager.shared.updateSessionState(isActive: true, endTime: state.endTime)
    }

    /// Extend the current local-only timer without writing to Supabase.
    func extendLocalTimer(by seconds: TimeInterval) async {
        guard var state = timerState, state.isActive else { return }

        let deviceId = DeviceInfo.currentDeviceId
        state.extend(by: seconds, deviceId: deviceId)

        timerState = state
        activeTimerOrigin = .local

        onTimerUpdated?(state)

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

    private func fetchCurrentState(userId: UUID) async {
        guard canUsePremiumSync else {
            syncError = SyncCoordinatorError.premiumRequired
            return
        }

        do {
            let response: [SharedTimerState] = try await supabase.client
                .from("timer_states")
                .select()
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value

            if let state = response.first {
                // Offline stop must win over the same still-active cloud session —
                // never a newer session another device started while we were offline.
                if state.isActive, let pending = loadPendingRemoteStop(),
                   pending.userId == userId.uuidString,
                   shouldApplyPendingRemoteStop(pending: pending, remoteState: state) {
                    timerState = state
                    activeTimerOrigin = .synced
                    do {
                        try await stopTimer(completed: pending.completed)
                    } catch {
                        await stopLocalTimer(completed: pending.completed)
                    }
                    return
                }

                if let pending = loadPendingRemoteStop(),
                   pending.userId == userId.uuidString,
                   !shouldApplyPendingRemoteStop(pending: pending, remoteState: state) {
                    // Stale offline stop no longer matches cloud truth.
                    clearPendingRemoteStop()
                }

                timerState = state
                activeTimerOrigin = .synced

                if state.isActive && !state.hasExpired {
                    startDisplayTimer()
                    onTimerActivated?(state)
                } else if state.isActive && state.hasExpired {
                    // Timer expired while we were offline, stop it
                    do {
                        try await stopTimer()
                    } catch {
                        await stopLocalTimer(completed: true)
                    }
                } else {
                    clearPendingRemoteStop()
                }
            }
        } catch {
            syncError = error
        }
    }

    private func queuePendingRemoteStop(userId: UUID, sessionId: UUID, completed: Bool) {
        let pending = PendingRemoteTimerStop(
            userId: userId.uuidString,
            sessionId: sessionId.uuidString,
            completed: completed,
            queuedAt: Date()
        )
        guard let data = try? JSONEncoder().encode(pending) else { return }
        UserDefaults.standard.set(data, forKey: Self.pendingRemoteStopKey)
    }

    /// Session-scoped offline stop: never deactivate a newer cloud session.
    private func shouldApplyPendingRemoteStop(
        pending: PendingRemoteTimerStop,
        remoteState: SharedTimerState
    ) -> Bool {
        TimerOfflineStopPlanner.shouldApply(
            pendingSessionId: pending.sessionId,
            pendingQueuedAt: pending.queuedAt,
            remoteSessionId: remoteState.id,
            remoteActiveSessionId: remoteState.activeSessionId,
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
            if let state = try? action.decodeRecord(as: SharedTimerState.self, decoder: JSONDecoder()) {
                await handleStateUpdate(state)
            }
        case .update(let action):
            if let state = try? action.decodeRecord(as: SharedTimerState.self, decoder: JSONDecoder()) {
                await handleStateUpdate(state)
            }
        case .delete:
            timerState = nil
            stopDisplayTimer()
            onTimerDeactivated?()
            // End Live Activity when timer is deleted
            await liveActivityManager.endLiveActivity(completed: false)
        }
    }

    private func handleStateUpdate(_ state: SharedTimerState) async {
        let previousState = timerState
        let wasActive = previousState?.isActive ?? false
        timerState = state
        activeTimerOrigin = .synced

        if state.isActive && !state.hasExpired {
            startDisplayTimer()
            if !wasActive {
                onTimerActivated?(state)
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
                onTimerUpdated?(state)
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
        } else {
            stopDisplayTimer()
            if wasActive {
                onTimerDeactivated?()
                let completed = previousState.map { previousState in
                    isCompletedStop(previousState: previousState, inactiveState: state)
                } ?? state.hasExpired

                // End Live Activity when timer stopped from another device
                await liveActivityManager.endLiveActivity(completed: completed)

                if let previousState {
                    await finalizeSessionIfNeeded(from: previousState, completed: completed)
                }
            }
        }
    }

    private func finalizeSessionIfNeeded(from activeState: SharedTimerState, completed: Bool) async {
        let sessionId = activeState.activeSessionId ?? activeState.id
        guard !finalizedSessionIds.contains(sessionId) else { return }
        finalizedSessionIds.insert(sessionId)

        let plannedSeconds = max(0, activeState.plannedDurationSeconds ?? 0)
        let now = Date()
        let startTime = activeState.startTime ?? now.addingTimeInterval(-TimeInterval(plannedSeconds))
        let endTime = completed ? (activeState.endTime ?? now) : now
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
            wasCompleted: completed,
            blockedWebsiteCount: blockedWebsites.count,
            blockedAppCount: currentLocalBlockedAppCount,
            blockedWebsites: blockedWebsites,
            modeName: activeState.modeName,
            isHardMode: isHardModeSession(activeState),
            createdAt: startTime
        )

        StatsManager.shared.recordSession(session)
        await FocusSessionSyncManager.shared.saveSession(session)
        lastFinalizedSession = session
    }

    private func isCompletedStop(previousState: SharedTimerState, inactiveState: SharedTimerState) -> Bool {
        guard let plannedEnd = previousState.endTime else {
            return inactiveState.hasExpired
        }

        return inactiveState.lastModifiedAt >= plannedEnd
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

    private func isHardModeSession(_ state: SharedTimerState) -> Bool {
        // Explicit start-time commitment wins (including unlocked starts).
        if let override = activeSessionIsStrict {
            return override
        }

        // Remote sync activation with no local override: use the mode preset.
        if let modeId = state.modeId,
           let mode = FocusModeManager.shared.modes.first(where: { $0.id == modeId }) {
            return mode.isStrictMode
        }

        if let modeName = state.modeName,
           let mode = FocusModeManager.shared.modes.first(where: { $0.name == modeName }) {
            return mode.isStrictMode
        }

        return false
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

                self.displayRemainingTime = remaining

                if remaining <= 0 {
                    // Timer expired
                    if self.activeTimerOrigin == .synced {
                        do {
                            try await self.stopTimer()
                        } catch {
                            await self.stopLocalTimer(completed: true)
                        }
                    } else {
                        await self.stopLocalTimer(completed: true)
                    }
                    break
                }

                try? await Task.sleep(nanoseconds: 100_000_000) // 100ms for smooth updates
            }
        }
    }

    private func stopDisplayTimer() {
        localTimerTask?.cancel()
        localTimerTask = nil
        displayRemainingTime = 0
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
            }
        }
    }

    enum StartResult {
        case started
        case refused(StartRefusalReason)

        var didStart: Bool {
            if case .started = self { return true }
            return false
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

    @discardableResult
    static func startSyncedOrLocal(
        durationMinutes: Int,
        mode: FocusMode? = FocusModeManager.shared.selectedMode,
        allowEmptyProtection: Bool = false
    ) async -> Bool {
        let result = await startSyncedOrLocalResult(
            durationMinutes: durationMinutes,
            mode: mode,
            allowEmptyProtection: allowEmptyProtection
        )
        return result.didStart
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
