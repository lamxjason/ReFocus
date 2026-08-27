import SwiftUI

#if os(macOS)
struct MacFocusView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var timerSyncManager: TimerSyncManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @ObservedObject private var premiumManager = PremiumManager.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    @ObservedObject private var modeManager = FocusModeManager.shared
    @StateObject private var scheduleManager = ScheduleManager.shared
    @StateObject private var hardModeManager = HardModeManager.shared
    @StateObject private var enforcementReceiptManager = EnforcementReceiptManager.shared

    // View mode binding to sync with parent
    @Binding var viewModeString: String
    private var viewMode: ViewMode {
        ViewMode(rawValue: viewModeString) ?? .timer
    }

    init(viewModeBinding: Binding<String>) {
        self._viewModeString = viewModeBinding
    }

    @State private var selectedDuration: TimeInterval = Self.loadPreferredFocusDuration()
    @State private var showingDurationPicker = false
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var showingScheduleList = false
    @State private var showingEndDelay = false
    @State private var showingEmptyProtectionWarning = false
    @State private var isLoading = false
    @State private var isTurningOnMacBlocking = false
    @State private var pendingRuntimeProofTestStart = false
    @State private var sessionIsRuntimeProofTest = false

    private let runtimeProofTestDuration: TimeInterval = 60
    private let runtimeProofTestModeName = "Runtime Proof Test"

    private static func loadPreferredFocusDuration() -> TimeInterval {
        let saved = UserDefaults.standard.object(
            forKey: PreferredFocusDurationPlanner.storageKey
        ) as? Double
        return PreferredFocusDurationPlanner.resolved(savedSeconds: saved)
    }

    private func persistPreferredFocusDuration(_ duration: TimeInterval) {
        guard PreferredFocusDurationPlanner.shouldPersistPreferredDuration(
            isRuntimeProofTest: sessionIsRuntimeProofTest,
            pendingRuntimeProofTestStart: pendingRuntimeProofTestStart
        ) else { return }
        UserDefaults.standard.set(duration, forKey: PreferredFocusDurationPlanner.storageKey)
    }

    private func resolveSessionLockChoice() {
        sessionLockChoice = HowStrictPlanner.resolvedChoice(
            savedWantsLock: HowStrictPlanner.savedWantsLock(
                object: UserDefaults.standard.object(forKey: HowStrictPlanner.storageKey)
            ),
            isPremium: premiumManager.isPremium
        )
    }

    private func applySessionLockChoice(_ choice: HowStrictPlanner.SessionChoice) {
        switch HowStrictPlanner.selecting(choice, isPremium: premiumManager.isPremium) {
        case .requiresPlan:
            showingPaywall = true
        case .applied(let applied):
            sessionLockChoice = applied
            persistSessionLockChoice(applied)
        }
    }

    private func persistSessionLockChoice(_ choice: HowStrictPlanner.SessionChoice) {
        guard HowStrictPlanner.shouldPersistPreferredLock(
            isRuntimeProofTest: sessionIsRuntimeProofTest,
            pendingRuntimeProofTestStart: pendingRuntimeProofTestStart
        ) else { return }
        UserDefaults.standard.set(
            HowStrictPlanner.persistValue(choice),
            forKey: HowStrictPlanner.storageKey
        )
    }

    enum ViewMode: String, CaseIterable {
        case timer = "Timer"
        case schedule = "Schedule"
    }

    // Session metadata (countdown on TimerSyncManager — sidebar switches
    // must not destroy an active local session).
    @State private var sessionIsStrict = false
    @State private var sessionLockChoice: HowStrictPlanner.SessionChoice = .soft
    @State private var sessionPlannedDuration: TimeInterval = 0

    // Session review
    @State private var showingSessionReview = false
    @State private var sessionForReview: FocusSession?

    // Emergency exit for strict mode
    @State private var showingEmergencyExit = false
    @State private var currentSessionId = UUID()
    @State private var previewEmergencyExitFocusedTime: TimeInterval?
    @State private var previewEmergencyExitRemainingTime: TimeInterval?

    // Blocking editor
    @State private var showingBlockingEditor = false
    @State private var blockingEditorTab: BlockingEditorTab = .apps

    enum BlockingEditorTab: String, CaseIterable {
        case apps = "Apps"
        case websites = "Sites"
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()
                .allowsHitTesting(false)

            if isTimerActive {
                FocusActiveView(
                    state: macActiveDisplayState,
                    protectionMark: macIdleProtectionMark,
                    onAction: handleMacActiveAction
                )
            } else {
                macInstrumentIdleCanvas
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(DesignSystem.Colors.accent)
        .animation(
            ReFocusMotion.animation(
                ReFocusMotion.navigation,
                reduceMotion: reduceMotion
            ),
            value: viewMode
        )
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .onChange(of: selectedDuration) { _, newValue in
            persistPreferredFocusDuration(newValue)
        }
        .sheet(isPresented: $showingDurationPicker) {
            DurationPickerView(duration: $selectedDuration)
                .frame(minWidth: 420, minHeight: 520)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
        .sheet(isPresented: $showingScheduleList) {
            ScheduleListView()
                .frame(minWidth: 500, minHeight: 600)
        }
        .sheet(isPresented: $showingEmptyProtectionWarning, onDismiss: cancelEmptyProtectionStart) {
            EmptyProtectionStartSheet(
                onSetBlockers: openEmptyProtectionBlockerSetup,
                onStartWithoutBlocking: startWithoutProtection,
                onCancel: cancelEmptyProtectionStart
            )
        }
        .sheet(isPresented: $showingEndDelay) {
            EndSessionDelayView(
                onConfirm: {
                    showingEndDelay = false
                    performStopSession()
                },
                onCancel: {
                    showingEndDelay = false
                },
                modeColor: modeColor
            )
            .frame(minWidth: 400, minHeight: 500)
        }
        .sheet(isPresented: $showingSessionReview) {
            SessionReviewView(session: sessionForReview, modeColor: modeColor)
                .frame(minWidth: 400, minHeight: 500)
        }
        .onReceive(timerSyncManager.$lastFinalizedSession) { session in
            guard let session else { return }
            if session.wasCompleted {
                ReFocusHaptics.completion()
            }
            presentSessionReviewIfNeeded(for: session)
        }
        .sheet(isPresented: $showingEmergencyExit, onDismiss: clearEmergencyExitPreview) {
            EmergencyExitView(
                sessionId: currentSessionId,
                focusedTime: previewEmergencyExitFocusedTime ?? focusedTimeForEmergencyExit,
                remainingTime: previewEmergencyExitRemainingTime ?? currentRemainingTime,
                onConfirmExit: {
                    showingEmergencyExit = false
                    clearEmergencyExitPreview()
                    performStopSession()
                },
                onCancel: {
                    showingEmergencyExit = false
                    clearEmergencyExitPreview()
                },
                modeColor: modeColor
            )
            .frame(minWidth: 400, minHeight: 500)
        }
        .sheet(isPresented: $showingBlockingEditor) {
            MacBlockingEditorSheet(selectedTab: $blockingEditorTab)
                .environmentObject(websiteSyncManager)
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen ?? tab {
        case "focus", "timer":
            viewModeString = ViewMode.timer.rawValue
        case "focus-safari-off", "focus-saved-sites":
            viewModeString = ViewMode.timer.rawValue
        case "duration", "duration-picker", "durationpicker":
            viewModeString = ViewMode.timer.rawValue
        case "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker",
             "new-mode", "add-mode", "mode-editor", "focus-mode-editor":
            viewModeString = ViewMode.timer.rawValue
        case "schedule", "schedules", "schedule-list", "schedule-manager",
             "smart-scheduling", "smart-schedule", "schedule-insights":
            showingScheduleList = true
        case "new-schedule", "add-schedule", "schedule-editor":
            showingScheduleList = true
        case "blocking-editor", "block-editor", "mac-blocking-editor":
            viewModeString = ViewMode.timer.rawValue
            blockingEditorTab = .apps
            showingBlockingEditor = true
        case "website-editor", "websites-editor", "mac-website-editor":
            viewModeString = ViewMode.timer.rawValue
            blockingEditorTab = .websites
            showingBlockingEditor = true
        #if DEBUG
        case "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                showingEndDelay = true
            }
        case "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit":
            viewModeString = ViewMode.timer.rawValue
            currentSessionId = UUID()
            previewEmergencyExitFocusedTime = 12 * 60
            previewEmergencyExitRemainingTime = 18 * 60
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                showingEmergencyExit = true
            }
        #endif
        case "runtime-proof-test", "proof-test", "test-focus":
            viewModeString = ViewMode.timer.rawValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                startRuntimeProofTestSession()
            }
        case "active-session", "start-session":
            viewModeString = ViewMode.timer.rawValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                startRoutedFocusSession()
            }
        case "paywall", "upgrade":
            showingPaywall = true
        case "sync", "signin", "sign-in":
            if premiumManager.isPremium {
                showingSyncSignIn = true
            } else {
                showingPaywall = true
            }
        default:
            break
        }
    }

    private var macInstrumentIdleCanvas: some View {
        VStack(spacing: 0) {
            FocusIdleView(
                state: macIdleDisplayState,
                protectionMark: macIdleProtectionMark,
                onAction: handleMacIdleAction
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                resolveSessionLockChoice()
            }

            Button {
                showingScheduleList = true
            } label: {
                Text("Schedule")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Schedule")
        }
        .padding(.bottom, DesignSystem.Spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func openMacWebsiteProtectionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func openProtectionDiagnostics() {
        ReFocusNavigationQueue.enqueue(screen: "protection-diagnostics")
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.screen: "protection-diagnostics"
            ]
        )
    }

    private var macIdleDisplayState: FocusIdleView.DisplayState {
        FocusIdleView.DisplayState(
            durationText: remainingTimeString,
            durationAccessibilityLabel: "Session duration, \(formatDuration(selectedDuration))",
            durationChoiceText: PreferredFocusDurationPlanner.durationChoiceTitle(
                seconds: selectedDuration
            ),
            protection: macIdleProtectionDisplayState,
            lockChoice: sessionLockChoice,
            startActionTitle: focusPrimaryActionTitle,
            startAccessibilityLabel: "\(focusPrimaryActionTitle), \(formatDuration(selectedDuration))",
            isStarting: isLoading || isTurningOnMacBlocking,
            showsTargetStatus: FocusStartRoutePlanner.showsTargetStatus(for: macStartRoute)
        )
    }

    private var macIdleProtectionDisplayState: FocusProtectionSummaryView.DisplayState {
        FocusProtectionSummaryView.DisplayState(
            FocusBlockersRowPlanner.row(
                FocusBlockersRowPlanner.Inputs(
                    appCount: activeBlockedAppCount,
                    siteCount: activeBlockedSiteCount,
                    isSessionActive: isTimerActive,
                    protectionState: protectionTruth.state,
                    startRoute: macStartRoute,
                    honestyTitle: protectionTruth.title,
                    startDetail: FocusStartRoutePlanner.startDetail(for: macStartRoute)
                )
            )
        )
    }

    private var macIdleProtectionMark: AnyView? {
        guard hasTimerProtectionTargets else { return nil }
        return AnyView(
            HStack(spacing: 4) {
                if !MacAppBlocker.shared.blockedApps.isEmpty {
                    MacAppIconStack(
                        apps: MacAppBlocker.shared.blockedApps,
                        maxVisible: 2,
                        size: 24,
                        spacing: -4,
                        cornerRadius: 6
                    )
                }
                if !activeSessionWebsiteDomains.isEmpty {
                    WebsiteFaviconStack(
                        domains: activeSessionWebsiteDomains,
                        maxVisible: 2,
                        size: 24,
                        spacing: -6,
                        style: .compact
                    )
                }
            }
        )
    }

    private func handleMacIdleAction(_ action: FocusIdleView.Action) {
        switch action {
        case .editDuration:
            showingDurationPicker = true
        case .configureTargets:
            openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites)
        case .chooseSoft:
            applySessionLockChoice(.soft)
        case .chooseLocked:
            applySessionLockChoice(.locked)
        case .start:
            handleFocusPrimaryAction()
        }
    }

    private var macActiveDisplayState: FocusActiveView.DisplayState {
        FocusActiveView.DisplayState(
            timeAccessibilityLabel: "\(remainingTimeString) remaining",
            endTime: timerSyncManager.timerState?.endTime,
            protection: macIdleProtectionDisplayState,
            exit: macActiveExitDisplayState,
            isWorking: isLoading
        )
    }

    private var macActiveExitDisplayState: FocusActiveView.DisplayState.Exit {
        guard sessionIsStrict else {
            return .leaveEarly
        }

        switch emergencyExitStatus {
        case .available(let focusedMinutes, _):
            return .emergencyExit(detail: "Focused for \(focusedMinutes) min")
        case .notAvailable(let reason):
            switch reason {
            case .notEnoughCommitment(let remaining):
                let minutes = Int(remaining / 60) + 1
                return .locked(detail: "Locked for \(minutes) more min")
            case .requiresPro:
                return .locked(detail: "Emergency exit requires Premium")
            case .fullyLocked:
                return .locked(detail: "Locked until completion")
            }
        }
    }

    private func handleMacActiveAction(_ action: FocusActiveView.Action) {
        switch action {
        case .extend:
            extendFocusSession()
        case .openProtection:
            openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites)
        case .leaveEarly:
            showingEndDelay = true
        case .emergencyExit:
            showingEmergencyExit = true
        }
    }

    private func extendFocusSession() {
        guard isTimerActive, !isLoading else { return }
        let extensionSeconds: TimeInterval = 5 * 60
        isLoading = true

        Task { @MainActor in
            defer { isLoading = false }
            do {
                try await timerSyncManager.extendTimer(by: extensionSeconds)
            } catch {
                ReFocusHaptics.failure()
            }
        }
    }

    private func openMacBlockingEditor(tab: BlockingEditorTab) {
        blockingEditorTab = tab
        showingBlockingEditor = true
    }

    private func openEmptyProtectionBlockerSetup() {
        showingEmptyProtectionWarning = false
        pendingRuntimeProofTestStart = false
        blockingEditorTab = .apps
        showingBlockingEditor = true
    }

    private func startWithoutProtection() {
        showingEmptyProtectionWarning = false
        startFocusSession(allowEmptyProtection: true)
    }

    private func cancelEmptyProtectionStart() {
        pendingRuntimeProofTestStart = false
        showingEmptyProtectionWarning = false
    }

    private func requestMacWebsiteBlockingSetup(startFocusAfterSetup: Bool = false) {
        Task {
            await turnOnMacWebsiteBlockingFromFocus(startFocusAfterSetup: startFocusAfterSetup)
        }
    }

    private var macWebsiteBlockingSetupDomains: Set<String> {
        websiteSyncManager.domains.union(Set(activeModeWebsiteDomains))
    }

    private func turnOnMacWebsiteBlockingFromFocus(startFocusAfterSetup: Bool = false) async {
        guard !isTurningOnMacBlocking else { return }
        guard activeBlockedSiteCount > 0 else {
            openMacBlockingEditor(tab: .websites)
            return
        }
        guard networkManager.hasRequiredBlockingEntitlements else {
            await networkManager.loadFilterConfiguration()
            openProtectionDiagnostics()
            return
        }

        isTurningOnMacBlocking = true
        defer { isTurningOnMacBlocking = false }

        let didEnable = await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains.union(blockEnforcementManager.compiledWebsiteDomains), blockingIsActive: blockEnforcementManager.websitePolicyShouldBlock)
        await networkManager.loadFilterConfiguration()

        if !didEnable || !networkManager.isEnabled {
            if networkManager.activationFailureNeedsSignedBuild {
                openProtectionDiagnostics()
            } else {
                openMacWebsiteProtectionSettings()
            }
        } else if startFocusAfterSetup {
            DispatchQueue.main.async {
                startFocusSession()
            }
        }
    }

    private var focusedTimeForEmergencyExit: TimeInterval {
        guard let start = timerSyncManager.timerState?.startTime else { return 0 }
        return Date().timeIntervalSince(start)
    }

    // Emergency exit availability status
    private var emergencyExitStatus: EmergencyExitStatus {
        guard timerSyncManager.isCurrentSessionStrict, let startTime = timerSyncManager.timerState?.startTime else {
            return .notAvailable(reason: .requiresPro)
        }
        return hardModeManager.checkEmergencyExitAvailability(
            sessionStartTime: startTime,
            isPremiumUser: premiumManager.isPremium
        )
    }

    // MARK: - Computed Properties

    private var isTimerActive: Bool {
        timerSyncManager.timerState?.isActive ?? false
    }

    private var protectionTruth: ProtectionTruth {
        ProtectionTruth.current(
            timerState: timerSyncManager.timerState,
            localSnapshot: enforcementReceiptManager.localSnapshot,
            receipts: enforcementReceiptManager.receipts,
            devices: premiumManager.isPremium && supabaseManager.isAuthenticated
                ? deviceRegistry.devices.filter {
                    $0.deviceId == DeviceInfo.currentDeviceId || deviceRegistry.isRecentlySeen($0)
                }
                : deviceRegistry.devices.filter { $0.deviceId == DeviceInfo.currentDeviceId },
            websiteDomains: Set(activeSessionWebsiteDomains),
            hasSavedTargets: hasTimerProtectionTargets
        )
    }

    private var modeColor: Color {
        DesignSystem.Colors.brand
    }

    private var currentRemainingTime: TimeInterval {
        if isTimerActive {
            return timerSyncManager.timerState?.remainingTime ?? 0
        }
        return 0
    }

    private var remainingTimeString: String {
        DisplayTickPlanner.clockString(
            remainingSeconds: DisplayTickPlanner.remainingSeconds(
                now: Date(),
                endTime: timerSyncManager.timerState?.endTime,
                isActive: isTimerActive,
                idleSeconds: Int(selectedDuration)
            )
        )
    }

    private var activeBlockedSiteCount: Int {
        activeSessionWebsiteDomains.count
    }

    private var activeBlockedAppCount: Int {
        MacAppBlocker.shared.blockedApps.count
    }
    private var macStartRoute: FocusStartRoutePlanner.Route {
        FocusStartRoutePlanner.route(
            FocusStartRoutePlanner.Inputs(
                isTimerIdle: !isTimerActive,
                hasAppTargets: !MacAppBlocker.shared.blockedBundleIds.isEmpty,
                hasWebsiteTargets: activeBlockedSiteCount > 0,
                screenTimeApproved: true,
                safariEnabled: true,
                isSimulator: false,
                isMac: true,
                macFilterEnabled: networkManager.isEnabled,
                macNeedsSignedBuild: macBlockingNeedsSignedBuild,
                macAccessibilityApproved: MacAppBlocker.shared.hasAccessibilityPermission
            )
        )
    }

    private var focusPrimaryActionTitle: String {
        if macStartRoute == .turnOnMac && isTurningOnMacBlocking {
            return "Turning on"
        }
        return FocusStartRoutePlanner.startTitle(for: macStartRoute)
    }

    private func handleFocusPrimaryAction() {
        switch macStartRoute {
        case .chooseBlocks:
            openMacBlockingEditor(tab: .apps)
        case .grantScreenTime, .turnOnSafari:
            break
        case .allowAccessibility:
            MacAppBlocker.shared.requestAccessibilityPermission()
        case .setUpMac, .turnOnMac:
            requestMacWebsiteBlockingSetup(startFocusAfterSetup: true)
        case .start:
            startFocusSession()
        }
    }

    private var macBlockingNeedsSignedBuild: Bool {
        networkManager.activationFailureNeedsSignedBuild
    }
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        }
        if hours > 0 {
            return "\(hours)h"
        }
        return "\(minutes) min"
    }

    private func startRuntimeProofTestSession() {
        guard !isTimerActive else { return }
        pendingRuntimeProofTestStart = true
        selectedDuration = runtimeProofTestDuration
        startRoutedFocusSession()
    }

    private func startRoutedFocusSession() {
        guard !isTimerActive else { return }
        handleFocusPrimaryAction()
    }

    private var activeModeWebsiteDomains: [String] {
        Array(normalizedDomains(from: modeManager.selectedMode?.websiteDomains ?? [])).sorted()
    }

    private var activeSessionWebsiteDomains: [String] {
        Array(websiteSyncManager.domains.union(activeModeWebsiteDomains)).sorted()
    }

    private var hasTimerProtectionTargets: Bool {
        !activeSessionWebsiteDomains.isEmpty || !MacAppBlocker.shared.blockedBundleIds.isEmpty
    }

    private func normalizedDomains(from domains: [String]) -> Set<String> {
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

    private func startFocusSession(allowEmptyProtection: Bool = false) {
        if !allowEmptyProtection,
           !FocusStartRoutePlanner.mayStartSession(for: macStartRoute) {
            handleFocusPrimaryAction()
            return
        }

        if !allowEmptyProtection && !hasTimerProtectionTargets {
            showingEmptyProtectionWarning = true
            return
        }

        performStartSession(isStrict: HowStrictPlanner.startIsStrict(sessionLockChoice))
    }

    private func performStartSession(isStrict: Bool) {
        isLoading = true
        sessionIsStrict = isStrict
        let startingRuntimeProofTest = pendingRuntimeProofTestStart
        sessionIsRuntimeProofTest = startingRuntimeProofTest
        pendingRuntimeProofTestStart = false
        sessionPlannedDuration = selectedDuration
        currentSessionId = UUID()
        let selectedMode = modeManager.selectedMode
        blockEnforcementManager.prepareTimerPolicy(mode: selectedMode)

        if supabaseManager.isAuthenticated {
            Task {
                do {
                    try await timerSyncManager.startTimer(
                        duration: selectedDuration,
                        modeId: selectedMode?.id,
                        modeName: startingRuntimeProofTest ? runtimeProofTestModeName : selectedMode?.name,
                        modeIcon: selectedMode?.icon,
                        activeWebsiteDomains: activeModeWebsiteDomains,
                        isStrict: isStrict
                    )
                    if let state = timerSyncManager.timerState {
                        currentSessionId = state.activeSessionId ?? state.id
                    }
                    ReFocusHaptics.confirmedStart()
                    isLoading = false
                } catch {
                    await startLocalTimerOwnedByManager(isStrict: isStrict)
                    ReFocusHaptics.confirmedStart()
                    isLoading = false
                }
            }
        } else {
            Task {
                await startLocalTimerOwnedByManager(isStrict: isStrict)
                ReFocusHaptics.confirmedStart()
                isLoading = false
            }
        }
    }

    private func performStopSession() {
        isLoading = true
        let endReason: FocusSessionEndReason = timerSyncManager.isCurrentSessionStrict ? .emergencyExit : .userEnded

        Task {
            do {
                try await timerSyncManager.stopTimer(reason: endReason)
            } catch {
                await timerSyncManager.stopLocalTimer(reason: endReason)
            }
            sessionIsStrict = false
            sessionIsRuntimeProofTest = false
            sessionPlannedDuration = 0
            isLoading = false
        }
    }

    private func clearEmergencyExitPreview() {
        previewEmergencyExitFocusedTime = nil
        previewEmergencyExitRemainingTime = nil
    }

    private func startLocalTimerOwnedByManager(isStrict: Bool) async {
        let selectedMode = modeManager.selectedMode
        let sessionId = UUID()
        currentSessionId = sessionId
        sessionPlannedDuration = selectedDuration
        sessionIsStrict = isStrict

        await timerSyncManager.startLocalTimer(
            duration: selectedDuration,
            modeId: selectedMode?.id,
            modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : selectedMode?.name,
            modeIcon: selectedMode?.icon,
            activeWebsiteDomains: activeModeWebsiteDomains,
            isStrict: isStrict,
            sessionId: sessionId
        )
    }

    private func presentSessionReviewIfNeeded(for session: FocusSession) {
        guard SessionReviewManager.shared.consumeReviewPrompt(for: session.id) else { return }

        timerSyncManager.acknowledgeFinalizedSession(session.id)
        sessionForReview = session
        showingSessionReview = true
    }
}

// MARK: - Combined Blocking Editor Sheet

struct MacBlockingEditorSheet: View {
    @Binding var selectedTab: MacFocusView.BlockingEditorTab
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @ObservedObject private var appBlocker = MacAppBlocker.shared

    // App picker
    @State private var showingAppPicker = false

    // Website input
    @State private var newWebsite = ""
    @State private var isAddingWebsite = false
    @FocusState private var isWebsiteInputFocused: Bool

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: DesignSystem.Spacing.md) {
                    blockEditorIconStack
                        .frame(width: 76, height: 36, alignment: .leading)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("What blocks")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(blockEditorSummary)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button("Done") {
                        dismiss()
                    }
                    .buttonStyle(.plain)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.accent)
                }
                .padding(DesignSystem.Spacing.lg)
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.md)

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        appsSection
                        websitesSection
                    }
                    .padding(DesignSystem.Spacing.lg)
                }
            }
        }
        .frame(width: 500, height: 600)
        .preferredColorScheme(.dark)
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .sheet(isPresented: $showingAppPicker) {
            MacAppPickerSheet { app in
                appBlocker.addBlockedApp(app)
            }
        }
    }

    private var websiteDomains: [String] {
        websiteSyncManager.blockedWebsites.map(\.domain).sorted()
    }

    private var blockEditorSummary: String {
        switch (appBlocker.blockedApps.count, websiteDomains.count) {
        case (0, 0):
            return "Add apps or websites."
        case (0, let siteCount):
            return "\(siteCount) site\(siteCount == 1 ? "" : "s")"
        case (let appCount, 0):
            return "\(appCount) app\(appCount == 1 ? "" : "s")"
        case (let appCount, let siteCount):
            return "\(appCount) app\(appCount == 1 ? "" : "s"), \(siteCount) site\(siteCount == 1 ? "" : "s")"
        }
    }

    @ViewBuilder
    private var blockEditorIconStack: some View {
        HStack(spacing: -8) {
            if !appBlocker.blockedApps.isEmpty {
                MacAppIconStack(
                    apps: appBlocker.blockedApps,
                    maxVisible: websiteDomains.isEmpty ? 3 : 2,
                    size: 30,
                    spacing: -8,
                    cornerRadius: 7
                )
            }

            if !websiteDomains.isEmpty {
                WebsiteFaviconStack(
                    domains: websiteDomains,
                    maxVisible: appBlocker.blockedApps.isEmpty ? 3 : 2,
                    size: 30,
                    spacing: -8,
                    style: .compact
                )
            }

            if appBlocker.blockedApps.isEmpty && websiteDomains.isEmpty {
                ReFocusTargetMark(kind: .blocklist, size: 30, tint: DesignSystem.Colors.textTertiary)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Apps Section

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack {
                appSectionIcon
                    .frame(width: 48, height: 28, alignment: .leading)

                Text("Apps")
                    .font(DesignSystem.Typography.subheadline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Spacer()

                Button {
                    showingAppPicker = true
                } label: {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "plus")
                        Text("Add")
                    }
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
            }

            if appBlocker.blockedApps.isEmpty {
                emptyEditorRow(
                    title: "Choose apps",
                    detail: "Their icons appear here.",
                    kind: .apps
                ) {
                    showingAppPicker = true
                }
            } else {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    ForEach(appBlocker.blockedApps) { app in
                        blockedAppRow(app)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var appSectionIcon: some View {
        let iconSize: CGFloat = 28

        if appBlocker.blockedApps.isEmpty {
            ReFocusTargetMark(kind: .apps, size: iconSize, tint: DesignSystem.Colors.textTertiary)
        } else {
            MacAppIconStack(
                apps: appBlocker.blockedApps,
                maxVisible: 2,
                size: 26,
                spacing: -7,
                cornerRadius: 6
            )
        }
    }

    private func blockedAppRow(_ app: BlockedMacApp) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            MacAppIcon(app: app, size: 32, cornerRadius: 6)

            Text(app.name)
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)

            Spacer()

            // Remove button
            Button {
                withAnimation {
                    appBlocker.removeBlockedApp(app)
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(DesignSystem.Colors.textMuted.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
    }

    // MARK: - Sites Section

    private var websitesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack {
                websiteSectionIcon
                    .frame(width: 48, height: 28, alignment: .leading)

                Text("Sites")
                    .font(DesignSystem.Typography.subheadline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Spacer()
            }

            // Add website input
            HStack(spacing: DesignSystem.Spacing.sm) {
                TextField("Add site (e.g., twitter.com)", text: $newWebsite)
                    .textFieldStyle(.plain)
                    .font(DesignSystem.Typography.body)
                    .focused($isWebsiteInputFocused)
                    .onSubmit {
                        addWebsite()
                    }

                if !newWebsite.isEmpty {
                    Button {
                        addWebsite()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(DesignSystem.Colors.accent)
                    }
                    .buttonStyle(.plain)
                    .disabled(isAddingWebsite)
                }
            }
            .padding(.vertical, DesignSystem.Spacing.sm)

            if websiteSyncManager.blockedWebsites.isEmpty {
                emptyEditorRow(
                    title: "Add a website",
                    detail: "Favicons appear here.",
                    kind: .websites
                ) {
                    isWebsiteInputFocused = true
                }
            } else {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    ForEach(websiteSyncManager.blockedWebsites) { website in
                        blockedWebsiteRow(website)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var websiteSectionIcon: some View {
        let iconSize: CGFloat = 28

        if websiteDomains.isEmpty {
            ReFocusTargetMark(kind: .websites, size: iconSize, tint: DesignSystem.Colors.textTertiary)
        } else {
            WebsiteFaviconStack(
                domains: websiteDomains,
                maxVisible: 2,
                size: 26,
                spacing: -7,
                style: .compact
            )
        }
    }

    private func blockedWebsiteRow(_ website: BlockedWebsite) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            WebsiteFavicon(domain: website.domain, size: 28, style: .compact)

            Text(website.domain)
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)

            Spacer()

            // Remove button
            Button {
                Task {
                    try? await websiteSyncManager.removeWebsite(website)
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(DesignSystem.Colors.textMuted.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
    }

    private func emptyEditorRow(
        title: String,
        detail: String,
        kind: ReFocusTargetMark.Kind,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                ReFocusTargetMark(kind: kind, size: 28, tint: DesignSystem.Colors.textTertiary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(detail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                Spacer()
            }
            .padding(.vertical, DesignSystem.Spacing.sm)
        }
        .buttonStyle(.plain)
    }

    private func addWebsite() {
        let domain = newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !domain.isEmpty else { return }

        // Clean up domain (remove http://, https://, www., and trailing slashes)
        var cleanDomain = domain
        cleanDomain = cleanDomain.replacingOccurrences(of: "https://", with: "")
        cleanDomain = cleanDomain.replacingOccurrences(of: "http://", with: "")
        cleanDomain = cleanDomain.replacingOccurrences(of: "www.", with: "")
        if cleanDomain.hasSuffix("/") {
            cleanDomain = String(cleanDomain.dropLast())
        }

        guard !cleanDomain.isEmpty else { return }

        isAddingWebsite = true
        Task {
            _ = try? await websiteSyncManager.addWebsite(cleanDomain)
            await MainActor.run {
                newWebsite = ""
                isAddingWebsite = false
            }
        }
    }
}
#endif
