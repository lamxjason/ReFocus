import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
import UIKit
#endif

enum FocusViewMode: String, CaseIterable {
    case timer = "Timer"
    case schedule = "Schedule"
}

struct FocusSessionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject var timerSyncManager: TimerSyncManager
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var modeManager = FocusModeManager.shared
    @StateObject private var hardModeManager = HardModeManager.shared
    @StateObject private var regretManager = RegretPreventionManager.shared
    @StateObject private var localPreferences = LocalPreferencesManager.shared
    @StateObject private var enforcementReceiptManager = EnforcementReceiptManager.shared
    #if os(iOS)
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    #endif

    // View mode binding to sync with parent
    @Binding var viewModeString: String

    init(viewModeBinding: Binding<String>) {
        self._viewModeString = viewModeBinding
    }

    private static let preferredFocusDurationKey = PreferredFocusDurationPlanner.storageKey

    @State private var selectedDuration: TimeInterval = Self.loadPreferredFocusDuration()
    private let runtimeProofTestDuration: TimeInterval = 60
    private let runtimeProofTestModeName = "Runtime Proof Test"
    @State private var showingDurationPicker = false
    @State private var showingScheduleList = false
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingError = false
    @State private var showingEmptyProtectionWarning = false

    // Session metadata (countdown lives on TimerSyncManager so tab switches
    // cannot destroy an active local session).
    @State private var sessionPlannedDuration: TimeInterval = 0

    // Strict mode state for current session
    @State private var sessionIsStrict = false
    @State private var sessionLockChoice: HowStrictPlanner.SessionChoice = .soft
    @State private var pendingRuntimeProofTestStart = false
    @State private var sessionIsRuntimeProofTest = false

    // End session delay
    @State private var showingEndDelay = false
    @State private var showingHardModeDelay = false
    @State private var showingSessionReview = false
    @State private var sessionForReview: FocusSession?
    @State private var currentSessionId = UUID()
    @State private var previewEmergencyExitFocusedTime: TimeInterval?
    @State private var previewEmergencyExitRemainingTime: TimeInterval?

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            #if os(iOS)
            if isTimerActive {
                iPhoneTimerJourney
            } else {
                instrumentIdleCanvas
            }
            #else
            Color.clear
            #endif
        }
        .sheet(isPresented: $showingDurationPicker) {
            DurationPickerView(duration: $selectedDuration)
        }
        .sheet(isPresented: $showingScheduleList) {
            ScheduleListView()
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
        #if os(iOS)
        .sheet(isPresented: $showingQuickBlockEditor) {
            if let mode = modeManager.selectedMode {
                QuickBlockEditorView(mode: mode) { updatedMode in
                    modeManager.updateMode(updatedMode)
                }
            } else {
                FocusModesView()
            }
        }
        #endif
        .onChange(of: selectedDuration) { _, _ in
            persistPreferredFocusDuration(selectedDuration)
        }
        .onAppear {
            // A force-quit mid-session leaves shields applied with no owner;
            // resume the persisted local session or sweep stale enforcement.
            reconcileLocalSessionAfterRelaunch()
            resolveSessionLockChoice()
            // Restore Session Lock flag after tab teardown (manager owns it).
            if timerSyncManager.timerState?.isActive == true {
                sessionIsStrict = timerSyncManager.isCurrentSessionStrict
                if let id = timerSyncManager.timerState?.activeSessionId {
                    currentSessionId = id
                }
            }
        }
        #if os(iOS)
        .onAppear {
            contentBlocker.checkBlockerStatus()
        }
        #endif
        .sheet(isPresented: $showingEndDelay) {
            EndSessionDelayView(
                onConfirm: {
                    showingEndDelay = false
                    performStopSession()
                },
                onCancel: {
                    showingEndDelay = false
                },
                modeColor: modeColor,
                kind: .session
            )
        }
        .sheet(isPresented: $showingHardModeDelay, onDismiss: clearEmergencyExitPreview) {
            EmergencyExitView(
                sessionId: currentSessionId,
                focusedTime: previewEmergencyExitFocusedTime ?? sessionFocusedTime,
                remainingTime: previewEmergencyExitRemainingTime ?? currentRemainingTime,
                onConfirmExit: {
                    showingHardModeDelay = false
                    clearEmergencyExitPreview()
                    performStopSession()
                },
                onCancel: {
                    showingHardModeDelay = false
                    clearEmergencyExitPreview()
                },
                modeColor: modeColor
            )
        }
        .sheet(isPresented: $showingSessionReview) {
            SessionReviewView(session: sessionForReview, modeColor: modeColor)
        }
        .onReceive(timerSyncManager.$lastFinalizedSession) { session in
            guard let session else { return }
            if session.wasCompleted {
                ReFocusHaptics.completion()
            }
            presentSessionReviewIfNeeded(for: session)
        }
        .sheet(isPresented: $showingEmptyProtectionWarning, onDismiss: cancelEmptyProtectionStart) {
            EmptyProtectionStartSheet(
                onSetBlockers: openEmptyProtectionBlockerSetup,
                onStartWithoutBlocking: startWithoutProtection,
                onCancel: cancelEmptyProtectionStart
            )
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { showingError = false }
        } message: {
            Text(errorMessage ?? "An unknown error occurred")
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen ?? tab {
        case "focus", "timer":
            viewModeString = FocusViewMode.timer.rawValue
        case "focus-safari-off", "focus-saved-sites":
            viewModeString = FocusViewMode.timer.rawValue
        case "duration", "duration-picker", "durationpicker":
            viewModeString = FocusViewMode.timer.rawValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                showingDurationPicker = true
            }
        case "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker",
             "new-mode", "add-mode", "mode-editor", "focus-mode-editor":
            viewModeString = FocusViewMode.timer.rawValue
        case "schedule", "schedules", "schedule-list", "schedule-manager",
             "smart-scheduling", "smart-schedule", "schedule-insights":
            showingScheduleList = true
        case "new-schedule", "add-schedule", "schedule-editor":
            showingScheduleList = true
        case "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist":
            viewModeString = FocusViewMode.timer.rawValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                openQuickBlockEditor()
            }
        #if DEBUG
        case "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                showingEndDelay = true
            }
        case "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit":
            previewEmergencyExitFocusedTime = 12 * 60
            previewEmergencyExitRemainingTime = 18 * 60
            currentSessionId = UUID()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                showingHardModeDelay = true
            }
        case "session-review", "post-session-review", "review":
            sessionForReview = makePreviewSessionReview()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                showingSessionReview = true
            }
        #endif
        case "runtime-proof-test", "proof-test", "test-focus":
            viewModeString = FocusViewMode.timer.rawValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                startRuntimeProofTestSession()
            }
        case "active-session", "start-session":
            viewModeString = FocusViewMode.timer.rawValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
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

    private func makePreviewSessionReview() -> FocusSession {
        let endTime = Date()
        let startTime = endTime.addingTimeInterval(-25 * 60)
        let domains = Array(
            (websiteSyncManager.domains.isEmpty
                ? Set(["youtube.com", "instagram.com", "reddit.com"])
                : websiteSyncManager.domains
            )
            .sorted()
            .prefix(3)
        )

        #if os(iOS)
        let appCount = max(blockEnforcementManager.localAppSelection.appCount, 2)
        #else
        let appCount = 0
        #endif

        return FocusSession(
            userId: supabaseManager.currentUserId ?? UUID(),
            deviceId: DeviceInfo.currentDeviceId,
            startTime: startTime,
            endTime: endTime,
            plannedDurationSeconds: 25 * 60,
            actualDurationSeconds: 25 * 60,
            wasCompleted: true,
            blockedWebsiteCount: domains.count,
            blockedAppCount: appCount,
            blockedWebsites: domains,
            modeName: "Deep Work",
            isHardMode: false
        )
    }

    #if os(iOS)
    private var instrumentIdleCanvas: some View {
        VStack(spacing: 0) {
            iPhoneTimerJourney
                .frame(maxWidth: .infinity, maxHeight: .infinity)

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
        .padding(.bottom, DesignSystem.Spacing.sm)
    }

    @ViewBuilder
    private var iPhoneTimerJourney: some View {
        if isTimerActive {
            FocusActiveView(
                state: focusActiveDisplayState,
                protectionMark: focusProtectionSummaryLeadingMark,
                onAction: handleFocusActiveAction
            )
        } else {
            FocusIdleView(
                state: focusIdleDisplayState,
                protectionMark: focusProtectionSummaryLeadingMark,
                onAction: handleFocusIdleAction
            )
        }
    }

    private var focusProtectionSummaryLeadingMark: AnyView? {
        guard hasFocusProtectionTargets else { return nil }
        return AnyView(focusProtectionIconStack)
    }

    private var focusIdleDisplayState: FocusIdleView.DisplayState {
        FocusIdleView.DisplayState(
            durationText: remainingTimeString,
            durationAccessibilityLabel: "Session duration, \(formatDuration(selectedDuration))",
            durationChoiceText: PreferredFocusDurationPlanner.durationChoiceTitle(
                seconds: selectedDuration
            ),
            protection: focusProtectionDisplayState,
            lockChoice: sessionLockChoice,
            startActionTitle: iPhoneFocusStartActionTitle,
            startAccessibilityLabel: "\(iPhoneFocusStartActionTitle), \(formatDuration(selectedDuration))",
            isStarting: isLoading,
            showsTargetStatus: FocusStartRoutePlanner.showsTargetStatus(for: focusStartRoute)
        )
    }

    private var focusActiveDisplayState: FocusActiveView.DisplayState {
        FocusActiveView.DisplayState(
            timeAccessibilityLabel: "\(remainingTimeString) remaining",
            endTime: timerSyncManager.timerState?.endTime,
            protection: focusProtectionDisplayState,
            exit: focusActiveExitDisplayState,
            isWorking: isLoading
        )
    }

    private var focusProtectionDisplayState: FocusProtectionSummaryView.DisplayState {
        FocusProtectionSummaryView.DisplayState(
            FocusBlockersRowPlanner.row(
                FocusBlockersRowPlanner.Inputs(
                    appCount: activeBlockedAppCount,
                    siteCount: activeBlockedSiteCount,
                    isSessionActive: isTimerActive,
                    protectionState: protectionTruth.state,
                    startRoute: focusStartRoute,
                    honestyTitle: protectionTruth.title,
                    startDetail: FocusStartRoutePlanner.startDetail(for: focusStartRoute)
                )
            )
        )
    }

    private var iPhoneFocusStartActionTitle: String {
        FocusStartRoutePlanner.startTitle(for: focusStartRoute)
    }

    private var focusStartRoute: FocusStartRoutePlanner.Route {
        FocusStartRoutePlanner.route(
            FocusStartRoutePlanner.Inputs(
                isTimerIdle: !isTimerActive,
                hasAppTargets: hasTimerAppTargets,
                hasWebsiteTargets: !activeSessionWebsiteDomains.isEmpty,
                screenTimeApproved: blockEnforcementManager.screenTimeAuthorizationState == .approved,
                safariEnabled: {
                    #if os(iOS)
                    return contentBlocker.isEnabled
                    #else
                    return true
                    #endif
                }(),
                isSimulator: isIOSSimulatorBuild,
                isMac: false,
                macFilterEnabled: true,
                macNeedsSignedBuild: false
            )
        )
    }

    private var focusActiveExitDisplayState: FocusActiveView.DisplayState.Exit {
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

    private func handleFocusIdleAction(_ action: FocusIdleView.Action) {
        switch action {
        case .editDuration:
            showingDurationPicker = true
        case .configureTargets:
            openFocusProtectionSummary()
        case .chooseSoft:
            applySessionLockChoice(.soft)
        case .chooseLocked:
            applySessionLockChoice(.locked)
        case .start:
            performFocusStartAction()
        }
    }

    private func performFocusStartAction() {
        switch focusStartRoute {
        case .chooseBlocks:
            openQuickBlockEditor()
        case .grantScreenTime:
            requestScreenTimeForStart()
        case .allowAccessibility:
            break
        case .turnOnSafari:
            openSafariWebsiteBlockingSetup()
        case .setUpMac, .turnOnMac:
            break
        case .start:
            startFocusSession()
        }
    }

    private func handleFocusActiveAction(_ action: FocusActiveView.Action) {
        switch action {
        case .extend:
            extendFocusSession()
        case .openProtection:
            openFocusProtectionSummary()
        case .leaveEarly:
            showingEndDelay = true
        case .emergencyExit:
            showingHardModeDelay = true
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
                if let plannedDurationSeconds = timerSyncManager.timerState?.plannedDurationSeconds {
                    sessionPlannedDuration = TimeInterval(plannedDurationSeconds)
                }
                if timerSyncManager.isCurrentSessionLocal {
                    persistLocalSessionRecordFromManager()
                }
            } catch {
                errorMessage = "ReFocus could not extend this session. Please try again."
                showingError = true
                ReFocusHaptics.failure()
            }
        }
    }
    #endif

    private func openFocusProtectionSummary() {
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if !isIOSSimulatorBuild {
                openSafariWebsiteBlockingSetup()
                return
            }
            #endif
        }

        openQuickBlockEditor()
    }

    @ViewBuilder
    private var focusProtectionIconStack: some View {
        if activeBlockedAppCount + activeBlockedSiteCount > 0 {
            HStack(spacing: 6) {
                #if os(iOS)
                if let selection = activeFamilyActivitySelection, activeBlockedAppCount > 0 {
                    ReFocusScreenTimeTargetIcon(
                        selection: selection,
                        size: focusSummaryIconSize,
                        tint: DesignSystem.Colors.brand,
                        showsCountBadge: false,
                        fallbackSystemName: ReFocusIconography.Setup.localApps
                    )
                }
                #else
                if let app = focusSummaryMacApps.first {
                    focusSummaryMacAppIcon(app)
                }
                #endif

                if let domain = focusSummaryWebsiteDomains.first {
                    WebsiteFavicon(domain: domain, size: focusSummaryIconSize, style: .compact)
                }

                #if os(iOS)
                if let selection = activeFamilyActivitySelection,
                   activeBlockedAppCount == 0,
                   focusSummaryWebsiteDomains.isEmpty,
                   activeLocalWebDomainTokenCount > 0 {
                    ReFocusScreenTimeTargetIcon(
                        selection: selection,
                        size: focusSummaryIconSize,
                        tint: DesignSystem.Colors.brand,
                        showsCountBadge: false,
                        fallbackSystemName: ReFocusIconography.Website.policy
                    )
                }
                #endif

            }
            .frame(height: focusSummaryIconSize)
            .accessibilityHidden(true)
        }
    }

    private var focusSummaryIconSize: CGFloat { 24 }

    private var focusSummaryWebsiteDomains: [String] {
        Array(activeSessionWebsiteDomains.prefix(1))
    }

    #if os(iOS)
    private var activeFamilyActivitySelection: FamilyActivitySelection? {
        if let selection = modeManager.selectedMode?.appSelection {
            return selection
        }

        return blockEnforcementManager.localAppSelection.hasSelections ? blockEnforcementManager.localAppSelection.selection : nil
    }
    #else
    private var focusSummaryMacApps: [BlockedMacApp] {
        Array(MacAppBlocker.shared.blockedApps.prefix(1))
    }

    @ViewBuilder
    private func focusSummaryMacAppIcon(_ app: BlockedMacApp) -> some View {
        MacAppIcon(app: app, size: focusSummaryIconSize, cornerRadius: 6)
    }
    #endif

    private var hasFocusProtectionTargets: Bool {
        activeBlockedAppCount + activeBlockedSiteCount > 0
    }

    private func openQuickBlockEditor() {
        showingQuickBlockEditor = true
    }

    private func openEmptyProtectionBlockerSetup() {
        showingEmptyProtectionWarning = false
        pendingRuntimeProofTestStart = false
        openQuickBlockEditor()
    }

    private func startWithoutProtection() {
        showingEmptyProtectionWarning = false
        startFocusSession(allowEmptyProtection: true)
    }

    private func cancelEmptyProtectionStart() {
        pendingRuntimeProofTestStart = false
        showingEmptyProtectionWarning = false
    }

    private var activeBlockedSiteCount: Int {
        activeSyncedWebsiteCount + activeLocalWebDomainTokenCount
    }

    private var activeSyncedWebsiteCount: Int {
        activeSessionWebsiteDomains.count
    }

    private var activeLocalWebDomainTokenCount: Int {
        #if os(iOS)
        return activeFamilyActivitySelection?.webDomainTokens.count ?? 0
        #else
        return 0
        #endif
    }

    private var activeBlockedAppCount: Int {
        #if os(iOS)
        let selection = activeFamilyActivitySelection
        return (selection?.applicationTokens.count ?? 0) + (selection?.categoryTokens.count ?? 0)
        #else
        return MacAppBlocker.shared.blockedApps.count
        #endif
    }

    @State private var showingQuickBlockEditor = false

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
            hasSavedTargets: hasFocusProtectionTargets
        )
    }

    private var activeModeWebsiteDomains: [String] {
        let domains = modeManager.selectedMode?.websiteDomains ?? []
        return Array(Set(domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })).sorted()
    }

    private var activeSessionWebsiteDomains: [String] {
        Array(websiteSyncManager.domains.union(activeModeWebsiteDomains)).sorted()
    }

    private var needsSafariWebsiteBlockingSetup: Bool {
        #if os(iOS)
        return !activeSessionWebsiteDomains.isEmpty && (isIOSSimulatorBuild || !contentBlocker.isEnabled)
        #else
        return false
        #endif
    }

    private var isIOSSimulatorBuild: Bool {
        #if os(iOS) && targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    private var hasTimerAppTargets: Bool {
        #if os(iOS)
        if blockEnforcementManager.localAppSelection.hasSelections {
            return true
        }
        if let selection = modeManager.selectedMode?.appSelection {
            return !selection.applicationTokens.isEmpty ||
                !selection.categoryTokens.isEmpty ||
                !selection.webDomainTokens.isEmpty
        }
        #endif
        return false
    }

    private var hasTimerProtectionTargets: Bool {
        !activeSessionWebsiteDomains.isEmpty || hasTimerAppTargets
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

    /// Session start regardless of transport: manager-owned local and synced
    /// sessions both carry start_time on `timerState`.
    private var sessionStartTime: Date? {
        timerSyncManager.timerState?.startTime
    }

    /// How long the user has been focusing in the current session
    private var sessionFocusedTime: TimeInterval {
        if let start = sessionStartTime {
            return max(0, Date().timeIntervalSince(start))
        }
        return max(0, sessionPlannedDuration - currentRemainingTime)
    }

    /// Check if emergency exit is available for strict mode session
    private var emergencyExitStatus: EmergencyExitStatus {
        guard sessionIsStrict, let start = sessionStartTime else {
            return .notAvailable(reason: .fullyLocked)
        }
        return hardModeManager.checkEmergencyExitAvailability(
            sessionStartTime: start,
            isPremiumUser: premiumManager.isPremium
        )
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

    // MARK: - Actions

    private func startRuntimeProofTestSession() {
        guard !isTimerActive else { return }
        pendingRuntimeProofTestStart = true
        selectedDuration = runtimeProofTestDuration
        startRoutedFocusSession()
    }

    private func startRoutedFocusSession() {
        guard !isTimerActive else { return }
        #if os(iOS)
        performFocusStartAction()
        #else
        startFocusSession()
        #endif
    }

    private func startFocusSession(allowEmptyProtection: Bool = false) {
        #if os(iOS)
        if !allowEmptyProtection,
           !FocusStartRoutePlanner.mayStartSession(for: focusStartRoute) {
            performFocusStartAction()
            return
        }
        #endif

        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)
                return
            }
            #endif
            openSafariWebsiteBlockingSetup()
            return
        }

        if !allowEmptyProtection && !hasTimerProtectionTargets {
            showingEmptyProtectionWarning = true
            return
        }

        performStartSession(isStrict: HowStrictPlanner.startIsStrict(sessionLockChoice))
    }

    private func performSimulatorSavedSitesStart(allowEmptyProtection: Bool) {
        if !allowEmptyProtection && !hasTimerProtectionTargets {
            showingEmptyProtectionWarning = true
            return
        }

        performStartSession(isStrict: HowStrictPlanner.startIsStrict(sessionLockChoice))
    }

    private func requestScreenTimeForStart() {
        #if os(iOS)
        blockEnforcementManager.checkScreenTimeAuthorization()
        Task { @MainActor in
            try? await blockEnforcementManager.requestScreenTimeAuthorization()
        }
        #endif
    }

    private func openSafariWebsiteBlockingSetup() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    private static func loadPreferredFocusDuration() -> TimeInterval {
        let saved = UserDefaults.standard.object(forKey: preferredFocusDurationKey) as? Double
        return PreferredFocusDurationPlanner.resolved(savedSeconds: saved)
    }

    private static func persistPreferredFocusDuration(_ duration: TimeInterval) {
        UserDefaults.standard.set(duration, forKey: preferredFocusDurationKey)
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

    private func persistPreferredFocusDuration(_ duration: TimeInterval) {
        guard PreferredFocusDurationPlanner.shouldPersistPreferredDuration(
            isRuntimeProofTest: sessionIsRuntimeProofTest,
            pendingRuntimeProofTestStart: pendingRuntimeProofTestStart
        ) else { return }
        Self.persistPreferredFocusDuration(duration)
    }

    private func performStartSession(isStrict: Bool) {
        isLoading = true
        sessionIsStrict = isStrict
        let startingRuntimeProofTest = pendingRuntimeProofTestStart
        sessionIsRuntimeProofTest = startingRuntimeProofTest
        pendingRuntimeProofTestStart = false
        let selectedMode = modeManager.selectedMode
        blockEnforcementManager.prepareTimerPolicy(mode: selectedMode)

        // Try synced timer first, fall back to local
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
                        sessionPlannedDuration = TimeInterval(state.plannedDurationSeconds ?? Int(selectedDuration))
                    }
                    ReFocusHaptics.confirmedStart()
                    isLoading = false
                } catch {
                    print("Sync failed, using local timer: \(error)")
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

    private func clearEmergencyExitPreview() {
        previewEmergencyExitFocusedTime = nil
        previewEmergencyExitRemainingTime = nil
    }

    private func performStopSession() {
        isLoading = true
        let endReason: FocusSessionEndReason = sessionIsStrict ? .emergencyExit : .userEnded

        Task {
            do {
                try await timerSyncManager.stopTimer(reason: endReason)
            } catch {
                // Never trap the user: if the synced stop can't reach the
                // server (offline, auth hiccup), end the session locally —
                // enforcement lifts, the session is recorded, and the
                // remote row reconciles when connectivity returns.
                Log.Sync.error("Synced stop failed; ending session locally", error: error)
                await timerSyncManager.stopLocalTimer(reason: endReason)
            }
            sessionIsStrict = false
            sessionIsRuntimeProofTest = false
            sessionPlannedDuration = 0
            LocalSessionRecord.clear()
            regretManager.startPostSessionProtection()
            isLoading = false
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours) hour\(hours > 1 ? "s" : "")"
        } else {
            return "\(minutes) minutes"
        }
    }

    private func shouldOfferSessionReview(for session: FocusSession? = nil) -> Bool {
        guard !localPreferences.isMinimalModeEnabled else { return false }
        guard !sessionIsRuntimeProofTest else { return false }
        guard session?.modeName != runtimeProofTestModeName else { return false }
        return true
    }

    // MARK: - Local Timer (Manager-owned)

    /// Starts a device-local session via TimerSyncManager so countdown state
    /// survives Focus tab teardown. Persists LocalSessionRecord for force-quit.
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

        persistLocalSessionRecordFromManager()
    }

    private func persistLocalSessionRecordFromManager() {
        guard let state = timerSyncManager.timerState,
              state.isActive,
              let start = state.startTime,
              let end = state.endTime else { return }

        #if os(iOS)
        let appCount = blockEnforcementManager.localAppSelection.appCount
        #else
        let appCount = 0
        #endif

        let domains = activeSessionWebsiteDomains
        let sessionId = state.activeSessionId ?? currentSessionId
        LocalSessionRecord(
            id: sessionId,
            startTime: start,
            endTime: end,
            plannedDurationSeconds: state.plannedDurationSeconds ?? Int(sessionPlannedDuration),
            isStrict: timerSyncManager.isCurrentSessionStrict,
            modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : modeManager.selectedMode?.name,
            blockedWebsiteCount: domains.count,
            blockedAppCount: appCount,
            blockedWebsites: domains,
            enforcementOverallState: timerSyncManager.recordedEnforcementState(for: sessionId)
        ).save()
    }

    /// Relaunch reconciliation for device-local sessions. A force-quit killed
    /// the process but left Screen Time shields applied. If the persisted
    /// session is still running, resume it on the manager; if it ended (or
    /// none exists), credit the finished session and sweep stale enforcement.
    private func reconcileLocalSessionAfterRelaunch() {
        timerSyncManager.reconcileLocalSessionAfterRelaunch()
        if let record = LocalSessionRecord.load(), !record.hasEnded {
            currentSessionId = record.id
            sessionPlannedDuration = TimeInterval(record.plannedDurationSeconds)
            sessionIsStrict = record.isStrict
        } else if timerSyncManager.timerState?.isActive == true {
            currentSessionId = timerSyncManager.timerState?.activeSessionId ?? currentSessionId
            sessionIsStrict = timerSyncManager.isCurrentSessionStrict
        }
    }

    private func presentSessionReviewIfNeeded(for session: FocusSession) {
        guard shouldOfferSessionReview(for: session) else { return }
        guard SessionReviewManager.shared.consumeReviewPrompt(for: session.id) else { return }

        timerSyncManager.acknowledgeFinalizedSession(session.id)
        sessionForReview = session
        showingSessionReview = true
        regretManager.startPostSessionProtection()
    }
}

// MARK: - Empty Protection Start Sheet

/// Empty-start gate: nothing selected yet. One honesty line, then a choice.
struct EmptyProtectionStartSheet: View {
    let onSetBlockers: () -> Void
    let onStartWithoutBlocking: () -> Void
    let onCancel: () -> Void

    var body: some View {
        #if os(iOS)
        sheetContent
            .presentationDetents([.height(420)])
            .presentationDragIndicator(.visible)
            .presentationBackground(DesignSystem.Colors.background)
            .preferredColorScheme(.dark)
        #else
        sheetContent
            .frame(width: 420)
            .preferredColorScheme(.dark)
        #endif
    }

    private var sheetContent: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Nothing will block yet")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Start a timer, or choose sites and apps first.")
                            .font(DesignSystem.Typography.callout)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Button("Not now", action: onCancel)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .buttonStyle(.plain)
                }

                VStack(spacing: DesignSystem.Spacing.md) {
                    Button("Choose what to block", action: onSetBlockers)
                        .buttonStyle(.primary)

                    Button("Timer only", action: onStartWithoutBlocking)
                        .buttonStyle(.secondary)
                }
            }
            .padding(DesignSystem.Spacing.xl)
            .padding(DesignSystem.Spacing.lg)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Nothing will block yet. Start a timer, or choose sites and apps first.")
        }
    }
}

// MARK: - Quick Block Editor

#if os(iOS)
struct QuickBlockEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let mode: FocusMode
    let onSave: (FocusMode) -> Void

    @State private var editedMode: FocusMode
    @State private var showingAppPicker = false
    @State private var newWebsite = ""
    @State private var isRequestingScreenTimeAuth = false
    @State private var screenTimeAuthFailed = false
    @State private var confirmedEmptyQuickBlockSelection = false
    @State private var lastReadableTokenLabels: [String] = []

    private var appSelection: FamilyActivitySelection {
        editedMode.appSelection ?? FamilyActivitySelection()
    }

    private var appTokens: [ApplicationToken] {
        Array(appSelection.applicationTokens)
    }

    private var categoryTokens: [ActivityCategoryToken] {
        Array(appSelection.categoryTokens)
    }

    private var localScreenTimeTargetCount: Int {
        appSelection.applicationTokens.count +
        appSelection.categoryTokens.count +
        appSelection.webDomainTokens.count
    }

    private var modeColor: Color {
        DesignSystem.Colors.brand
    }

    private var canAddWebsite: Bool {
        !newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var hasQuickBlockTargets: Bool {
        localScreenTimeTargetCount > 0 || !editedMode.websiteDomains.isEmpty
    }

    init(mode: FocusMode, onSave: @escaping (FocusMode) -> Void) {
        self.mode = mode
        self.onSave = onSave
        self._editedMode = State(initialValue: mode)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                        policySummary
                        appPolicySection
                        websitePolicySection
                    }
                    .padding(.horizontal, DesignSystem.Spacing.lg)
                    .padding(.top, DesignSystem.Spacing.md)
                    .padding(.bottom, DesignSystem.Spacing.xxxl)
                    .frame(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth, alignment: .center)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(hasQuickBlockTargets ? "Edit Blocks" : "Choose Blocks")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let tokenLabels = Array(Set(lastReadableTokenLabels + ScreenTimeTokenDisplayNameReader.labels(in: appSelection)))
                        editedMode.websiteDomains = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
                            existing: editedMode.websiteDomains,
                            tokenLabels: tokenLabels
                        )
                        onSave(editedMode)
                        BlockEnforcementManager.shared.syncKnownIdentitiesFromScreenTimeSelection(
                            editedMode.appSelection ?? FamilyActivitySelection(),
                            exceptModeID: editedMode.id
                        )
                        dismiss()
                    }
                }
            }
            .familyActivityPicker(isPresented: $showingAppPicker, selection: Binding(
                get: { editedMode.appSelection ?? FamilyActivitySelection() },
                set: { selection in
                    guard BlockEnforcementManager.shared.screenTimeAuthorizationState == .approved else {
                        return
                    }
                    confirmedEmptyQuickBlockSelection = selection.applicationTokens.isEmpty
                        && selection.categoryTokens.isEmpty
                        && selection.webDomainTokens.isEmpty
                    editedMode.setAppSelection(selection)
                }
            ))
            .tint(modeColor)
            .screenTimeTokenIdentityCommitGate(
                selection: appSelection,
                pickerIsPresented: showingAppPicker,
                mode: .stageTitlesOnly,
                persistedThisContextEmpty: true,
                onTitles: { lastReadableTokenLabels = $0 }
            )
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
    }

    private var policySummary: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 6) {
                Text(editedMode.name)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)

                Text("Choose apps and sites.")
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                metricPill(count: localScreenTimeTargetCount, title: "apps") {
                    quickBlockAppMetricIcon
                }

                metricPill(count: editedMode.websiteDomains.count, title: "websites") {
                    quickBlockWebsiteMetricIcon
                }
            }
        }
        .padding(.top, DesignSystem.Spacing.xs)
    }

    private var appPolicySection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                title: "Apps",
                detail: "iPhone."
            ) {
                quickBlockAppHeaderIcon
            }

            Button {
                openAppPickerRequestingAuthIfNeeded()
            } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
                    appPolicyLeadingIcon

                    VStack(alignment: .leading, spacing: 3) {
                        Text(quickBlockPickerTitle)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(quickBlockPickerSubtitle)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
                .padding(.vertical, DesignSystem.Spacing.sm)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(localScreenTimeTargetCount > 0 ? "Change \(localScreenTimeTargetCount) selected blockers. Deselect items below." : "Choose apps for this routine")

            if screenTimeAuthFailed {
                Text("Screen Time access is needed to pick apps. Allow it in Settings > Screen Time.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if localScreenTimeTargetCount > 0 {
                AppSelectionRemovalRail(
                    selection: appSelection,
                    accentColor: modeColor,
                    onClearAll: clearAppSelection,
                    onRemoveApplication: removeApplicationToken,
                    onRemoveCategory: removeCategoryToken,
                    onRemoveWebDomain: removeWebDomainToken
                )
            }
        }
    }

    /// The picker returns empty tokens without Screen Time authorization —
    /// request it first (same pattern as AppSelectionView) instead of
    /// silently showing a picker that cannot work.
    private var quickBlockPickerTitle: String {
        ScreenTimePickerButtonCopyPolicy.title(
            hasSelection: localScreenTimeTargetCount > 0,
            authorization: BlockEnforcementManager.shared.screenTimeAuthorizationState
        )
    }

    private var quickBlockPickerSubtitle: String {
        ScreenTimePickerButtonCopyPolicy.subtitle(
            tokenCount: localScreenTimeTargetCount,
            confirmedEmpty: confirmedEmptyQuickBlockSelection,
            authorization: BlockEnforcementManager.shared.screenTimeAuthorizationState,
            lastAuthFailed: screenTimeAuthFailed
        )
    }

    private func openAppPickerRequestingAuthIfNeeded() {
        let enforcement = BlockEnforcementManager.shared
        enforcement.checkScreenTimeAuthorization()
        switch ScreenTimePickerPresentationPolicy.decision(
            for: enforcement.screenTimeAuthorizationState
        ) {
        case .presentPicker:
            screenTimeAuthFailed = false
            showingAppPicker = true
        case .showDeniedRepair:
            screenTimeAuthFailed = true
            #if os(iOS)
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
            #endif
        case .requestAuthorizationThenPresent:
            guard !isRequestingScreenTimeAuth else { return }
            isRequestingScreenTimeAuth = true
            screenTimeAuthFailed = false
            Task { @MainActor in
                defer { isRequestingScreenTimeAuth = false }
                do {
                    try await enforcement.requestScreenTimeAuthorization()
                    if enforcement.screenTimeAuthorizationState == .approved {
                        showingAppPicker = true
                    } else {
                        screenTimeAuthFailed = true
                    }
                } catch {
                    screenTimeAuthFailed = true
                }
            }
        }
    }

    @ViewBuilder
    private var appPolicyLeadingIcon: some View {
        if localScreenTimeTargetCount > 0 {
            selectedScreenTimeTargetIcon(size: 42)
        } else {
            Image(systemName: "plus")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(modeColor)
                .frame(width: 42, height: 42)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(modeColor.opacity(0.12))
                }
        }
    }

    @ViewBuilder
    private func selectedScreenTimeTargetIcon(size: CGFloat) -> some View {
        if let token = appTokens.first {
            Label(token)
                .labelStyle(.iconOnly)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else if let token = categoryTokens.first {
            Label(token)
                .labelStyle(.iconOnly)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else if let token = appSelection.webDomainTokens.first {
            Label(token)
                .labelStyle(.iconOnly)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else {
            Image(systemName: ReFocusIconography.Setup.localApps)
                .font(.system(size: size * 0.38, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }

    private var websitePolicySection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                title: "Sites",
                detail: "Add sites for this routine."
            ) {
                quickBlockWebsiteHeaderIcon
            }

            websiteInputRow

            if !editedMode.websiteDomains.isEmpty {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    ForEach(editedMode.websiteDomains, id: \.self) { domain in
                        websiteDomainRow(domain)
                    }
                }
            }
        }
    }

    private var websiteInputRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(modeColor)
                .frame(width: 32, height: 32)
                .background {
                    Circle()
                        .fill(modeColor.opacity(0.12))
                }

            TextField("youtube.com", text: $newWebsite)
                .font(DesignSystem.Typography.body)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .submitLabel(.done)
                .onSubmit {
                    addWebsite()
                }

            Button {
                addWebsite()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(canAddWebsite ? .white : DesignSystem.Colors.textTertiary)
                    .frame(width: 34, height: 34)
                    .background {
                        Circle()
                            .fill(canAddWebsite ? modeColor : DesignSystem.Colors.backgroundElevated)
                    }
            }
            .buttonStyle(.plain)
            .disabled(!canAddWebsite)
            .accessibilityLabel("Add website")
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
    }

    @ViewBuilder
    private var quickBlockAppMetricIcon: some View {
        Image(systemName: ReFocusIconography.Setup.localApps)
            .font(.system(size: 11, weight: .bold))
    }

    @ViewBuilder
    private var quickBlockAppHeaderIcon: some View {
        if localScreenTimeTargetCount > 0 {
            ReFocusTargetSummaryMark(
                kind: .apps,
                count: localScreenTimeTargetCount,
                size: 28,
                tint: modeColor
            )
        } else {
            sectionSystemIcon("iphone")
        }
    }

    @ViewBuilder
    private var quickBlockWebsiteMetricIcon: some View {
        Image(systemName: ReFocusIconography.Website.policy)
            .font(.system(size: 11, weight: .bold))
    }

    @ViewBuilder
    private var quickBlockWebsiteHeaderIcon: some View {
        if editedMode.websiteDomains.isEmpty {
            sectionSystemIcon(ReFocusIconography.Website.policy)
        } else {
            ReFocusTargetSummaryMark(
                kind: .websites,
                count: editedMode.websiteDomains.count,
                size: 28,
                tint: modeColor
            )
        }
    }

    private func sectionSystemIcon(_ icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(modeColor)
            .frame(width: 28, height: 28)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .fill(modeColor.opacity(0.12))
            }
    }

    private func sectionHeader<Icon: View>(
        title: String,
        detail: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            icon()

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .textCase(.uppercase)
                    .tracking(0.6)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private func metricPill<Icon: View>(
        count: Int,
        title: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            icon()

            Text("\(count)")
                .font(.system(size: 13, weight: .bold, design: .rounded))

            Text(title)
                .font(.system(size: 12, weight: .medium))
        }
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(height: 34)
    }

    private func websiteDomainRow(_ domain: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            WebsiteFavicon(domain: domain, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(domain)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                removeWebsite(domain)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 30, height: 30)
                    .background {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.9))
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(domain)")
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
    }

    private func addWebsite() {
        let toPersist = BlockerIdentityExpansionPlanner.domainsToPersist(
            adding: newWebsite,
            existing: Set(editedMode.websiteDomains)
        )
        newWebsite = ""
        guard !toPersist.isEmpty else { return }
        editedMode.websiteDomains.append(contentsOf: toPersist)
    }

    private func clearAppSelection() {
        editedMode.setAppSelection(FamilyActivitySelection())
    }

    private func removeApplicationToken(_ token: ApplicationToken) {
        var selection = appSelection
        selection.applicationTokens.remove(token)
        editedMode.setAppSelection(selection)
    }

    private func removeCategoryToken(_ token: ActivityCategoryToken) {
        var selection = appSelection
        selection.categoryTokens.remove(token)
        editedMode.setAppSelection(selection)
    }

    private func removeWebDomainToken(_ token: WebDomainToken) {
        var selection = appSelection
        selection.webDomainTokens.remove(token)
        editedMode.setAppSelection(selection)
    }

    private func removeWebsite(_ domain: String) {
        editedMode.websiteDomains = BlockerIdentityExpansionPlanner.domainsAfterRemoving(
            domain,
            from: editedMode.websiteDomains
        )
    }
}
#endif

#Preview {
    @Previewable @State var viewMode = "Timer"
    FocusSessionView(viewModeBinding: $viewMode)
        .environmentObject(SupabaseManager.shared)
        .environmentObject(TimerSyncManager.shared)
        .environmentObject(WebsiteSyncManager.shared)
        .environmentObject(BlockEnforcementManager.shared)
}
