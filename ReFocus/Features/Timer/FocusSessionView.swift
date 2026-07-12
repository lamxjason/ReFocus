import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
#endif

enum FocusViewMode: String, CaseIterable {
    case timer = "Timer"
    case schedule = "Schedule"

    var displayTitle: String {
        switch self {
        case .timer:
            return "Now"
        case .schedule:
            return "Schedule"
        }
    }

    var iconName: String {
        switch self {
        case .timer:
            return "timer"
        case .schedule:
            return "calendar"
        }
    }
}

struct FocusSessionView: View {
    @EnvironmentObject var timerSyncManager: TimerSyncManager
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var modeManager = FocusModeManager.shared
    @StateObject private var scheduleManager = ScheduleManager.shared
    @StateObject private var hardModeManager = HardModeManager.shared
    @StateObject private var regretManager = RegretPreventionManager.shared
    @StateObject private var sessionSyncManager = FocusSessionSyncManager.shared
    @StateObject private var localPreferences = LocalPreferencesManager.shared
    #if os(iOS)
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    #endif
    private let statsManager = StatsManager.shared

    // View mode binding to sync with parent
    @Binding var viewModeString: String
    private var viewMode: FocusViewMode {
        get { FocusViewMode(rawValue: viewModeString) ?? .timer }
    }

    init(viewModeBinding: Binding<String>) {
        self._viewModeString = viewModeBinding
    }

    private static let preferredFocusDurationKey = "focus.preferredDurationSeconds"
    private static let defaultFocusDuration: TimeInterval = 25 * 60

    @State private var selectedDuration: TimeInterval = Self.loadPreferredFocusDuration()
    private let runtimeProofTestDuration: TimeInterval = 60
    private let runtimeProofTestModeName = "Runtime Proof Test"
    @State private var showingDurationPicker = false
    @State private var showingModesPicker = false
    @State private var showingScheduleList = false
    @State private var showingSmartSchedulingOnOpen = false
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingError = false
    @State private var showingEmptyProtectionWarning = false

    // Local timer fallback when not syncing
    @State private var localTimerActive = false
    @State private var localTimerStart: Date?
    @State private var localTimerEnd: Date?
    @State private var localTimerRemaining: TimeInterval = 0
    @State private var localTimerTask: Task<Void, Never>?
    @State private var sessionPlannedDuration: TimeInterval = 0

    // Strict mode state for current session
    @State private var sessionIsStrict = false
    @State private var pendingRuntimeProofTestStart = false
    @State private var sessionIsRuntimeProofTest = false

    // Strict mode confirmation
    @State private var showingStrictConfirmation = false

    // End session delay
    @State private var showingEndDelay = false
    @State private var showingHardModeDelay = false
    @State private var showingSessionReview = false
    @State private var sessionForReview: FocusSession?
    @State private var sessionIdsPromptedForReview: Set<UUID> = []
    @State private var currentSessionId = UUID()
    @State private var previewEmergencyExitFocusedTime: TimeInterval?
    @State private var previewEmergencyExitRemainingTime: TimeInterval?

    // Timer dial rotation tracking
    @State private var lastDragLocation: CGPoint?

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            focusBackdrop
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    focusTopBar

                    if !isTimerActive && !scheduleManager.isScheduleActive {
                        if statsManager.isStreakAtRisk && localPreferences.showStreakWarnings {
                            StreakWarningBanner(
                                currentStreak: statsManager.currentStreak,
                                hoursRemaining: statsManager.hoursRemainingToProtectStreak,
                                freezesAvailable: statsManager.streakFreezesAvailable,
                                onUseFreeze: {
                                    if statsManager.useStreakFreeze() {
                                        // Streak freeze used successfully
                                    }
                                }
                            )
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }

                    focusHeroCard

                    if !isTimerActive && !scheduleManager.isScheduleActive {
                        viewModeToggle
                    }

                    Group {
                        if viewMode == .timer {
                            timerBelowRingContent
                        } else {
                            scheduleBelowRingContent
                        }
                    }
                    .animation(.easeInOut(duration: 0.2), value: viewMode)
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.md)
                .padding(.bottom, scrollBottomPadding)
                .refocusReadablePage()
            }
        }
        .sheet(isPresented: $showingDurationPicker) {
            DurationPickerView(duration: $selectedDuration)
        }
        .sheet(isPresented: $showingModesPicker) {
            FocusModesView()
        }
        .sheet(isPresented: $showingScheduleList, onDismiss: {
            showingSmartSchedulingOnOpen = false
        }) {
            ScheduleListView(initiallyShowingSmartScheduling: showingSmartSchedulingOnOpen)
        }
        .sheet(item: $editingSchedule) { schedule in
            NavigationStack {
                ScheduleEditorView(schedule: schedule)
            }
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
                modeColor: modeColor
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
            presentSessionReviewIfNeeded(for: session)
        }
        .confirmationDialog(
            "Start Strict Mode Session?",
            isPresented: $showingStrictConfirmation,
            titleVisibility: .visible
        ) {
            Button("Lock Session", role: .destructive) {
                confirmStartStrict()
            }
            Button("Start Without Lock") {
                performStartSession(isStrict: false)
            }
            Button("Cancel", role: .cancel) {
                pendingRuntimeProofTestStart = false
            }
        } message: {
            Text("Strict Mode is enabled. Once started, this \(formatDuration(selectedDuration)) session cannot be ended early. Are you sure?")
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
        case "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker":
            viewModeString = FocusViewMode.timer.rawValue
            showingModesPicker = true
        case "new-mode", "add-mode", "mode-editor", "focus-mode-editor":
            viewModeString = FocusViewMode.timer.rawValue
            showingModesPicker = true
        case "schedule", "schedules", "schedule-list", "schedule-manager":
            viewModeString = FocusViewMode.schedule.rawValue
            showingScheduleList = true
        case "new-schedule", "add-schedule", "schedule-editor":
            viewModeString = FocusViewMode.schedule.rawValue
            showingScheduleList = true
        case "smart-scheduling", "smart-schedule", "schedule-insights":
            viewModeString = FocusViewMode.schedule.rawValue
            showingSmartSchedulingOnOpen = true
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
                #if DEBUG
                seedActiveBlockListPreviewForQA()
                #endif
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

    // MARK: - Premium Focus Console

    private var scrollBottomPadding: CGFloat {
        #if os(iOS)
        188
        #else
        DesignSystem.Spacing.xxxl
        #endif
    }

    private var focusTopBar: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Re:Focus")
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(focusTopBarSubtitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            Spacer(minLength: DesignSystem.Spacing.md)

            syncStatusButton
        }
        .padding(.top, DesignSystem.Spacing.xs)
    }

    private var focusTopBarSubtitle: String {
        if isTimerActive {
            return "In session."
        }
        if activeBlockedSiteCount > 0 && needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild { return "Websites saved." }
            #endif
            return "Turn on Safari to block."
        }
        if !premiumManager.isPremium { return "Saved sites and apps." }
        if hasFocusProtectionTargets { return "Blocks selected." }
        return "Choose what to block."
    }

    private var syncStatusButton: some View {
        Button {
            if !premiumManager.isPremium {
                showingPaywall = true
            } else if !supabaseManager.isAuthenticated {
                showingSyncSignIn = true
            } else {
                openProtectionDiagnostics()
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.xs) {
                ReFocusSharedListGlyph(size: 18, tone: syncStatusTone)
                    .frame(width: 20, height: 20)

                Text(syncStatusTitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .lineLimit(1)
            }
            .foregroundStyle(DesignSystem.Colors.textSecondary)
            .padding(.leading, 7)
            .padding(.trailing, DesignSystem.Spacing.sm)
            .padding(.vertical, 6)
            .background {
                Capsule()
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                Capsule()
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mac and iPhone: \(syncStatusTitle). Open help.")
    }

    private var syncStatusTone: ReFocusLinkMark.Tone {
        if websiteSyncManager.hasWebsiteSyncFailure ||
            syncCoordinator.syncStatus == .error ||
            (activeBlockedSiteCount > 0 && deviceRegistry.hasRecentWebsitePolicyMismatch) ||
            (activeBlockedSiteCount > 0 && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch) {
            return .warning
        }
        if premiumManager.isPremium && supabaseManager.isAuthenticated { return .synced }
        return .idle
    }

    private func openProtectionDiagnostics() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "settings",
                ReFocusDeepLinkKey.screen: "protection-diagnostics"
            ]
        )
    }

    @ViewBuilder
    private var focusHeroCard: some View {
        if shouldShowEmptyScheduleSetup {
            scheduleSetupHeroCard
        } else if isSoftSetupState {
            focusSetupHeroCard
        } else {
            focusSessionHeroCard
        }
    }

    private var focusSessionHeroCard: some View {
        VStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            focusHeroTitleRow

            VStack(alignment: .center, spacing: DesignSystem.Spacing.xs) {
                Text(remainingTimeString)
                    .font(.system(size: 66, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                if shouldShowFocusHeroLine {
                    Text(focusHeroLine)
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if isTimerActive {
                focusProgressBar
            }

            if hasTimerProtectionTargets {
                focusProtectionSummaryRow
            }

            actionButton

            if shouldShowCompactPreflightStrip {
                compactPreflightStrip
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(focusHeroSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var focusSetupHeroCard: some View {
        VStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            focusSetupHeaderRow

            VStack(alignment: .center, spacing: 6) {
                Text(remainingTimeString)
                    .font(.system(size: 66, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(focusHeroLine)
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            actionButton
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(focusHeroSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var focusSetupHeaderRow: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Focus")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text("Nothing selected")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: DesignSystem.Spacing.md)

            focusDurationButton
        }
    }

    private var scheduleSetupHeroCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Run blocks automatically")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text("No schedule yet.")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }

            HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                ReFocusHeroObject(size: 82, isActive: false)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Pick days, time, and blocks.")
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("ReFocus starts it for you.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)
            }

            Button {
                showingScheduleList = true
            } label: {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "calendar")
                        .font(.system(size: 17, weight: .semibold))

                    Text("Create Schedule")
                        .font(DesignSystem.Typography.bodyMedium)
                }
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.accent)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(focusHeroSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var focusHeroSurface: LinearGradient {
        DesignSystem.Colors.focusSurfaceGradient
    }

    private var focusHeroLine: String {
        if isTimerActive {
            return focusActiveProtectionLine
        }

        if shouldShowAddBlockersPrimary {
            return "Choose what to block."
        }

        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                return focusSelectedProtectionLine
            }
            #endif
            return "Turn on Safari to block sites."
        }

        return focusSelectedProtectionLine
    }

    private var shouldShowFocusHeroLine: Bool {
        isTimerActive || !hasFocusProtectionTargets
    }

    private var focusActiveProtectionLine: String {
        if activeBlockedAppCount == 0 && activeBlockedSiteCount == 0 {
            return sessionIsStrict ? "Locked timer. Nothing is blocked." : "Timer running. Nothing is blocked."
        }

        if needsSafariWebsiteBlockingSetup {
            if activeBlockedAppCount > 0 {
                return sessionIsStrict
                    ? "Locked. Blocking \(focusHeroAppLabel). Sites saved."
                    : "Blocking \(focusHeroAppLabel). Sites saved."
            }

            return "Sites saved."
        }

        return sessionIsStrict
            ? "Locked. Blocking \(focusHeroProtectionTargetText)."
            : "Blocking \(focusHeroProtectionTargetText)."
    }

    private var focusSelectedProtectionLine: String {
        if activeBlockedAppCount == 0 && activeBlockedSiteCount == 0 {
            return "Choose what to block."
        }

        return "\(focusHeroProtectionTargetText) selected."
    }

    private var focusHeroProtectionTargetText: String {
        if activeBlockedAppCount > 0 && activeBlockedSiteCount > 0 {
            return "\(focusHeroAppLabel) and \(focusHeroSiteLabel)"
        }

        if activeBlockedAppCount > 0 {
            return focusHeroAppLabel
        }

        return focusHeroSiteLabel
    }

    private var focusHeroAppLabel: String {
        "\(activeBlockedAppCount) app\(activeBlockedAppCount == 1 ? "" : "s")"
    }

    private var focusHeroSiteLabel: String {
        let siteText = "\(activeBlockedSiteCount) site\(activeBlockedSiteCount == 1 ? "" : "s") saved"

        if activeSyncedWebsiteCount > 0 && activeLocalWebDomainTokenCount == 0 && savedWebsitesCanUseMacAndIPhone {
            return "\(siteText) on Mac and iPhone"
        }

        if activeSyncedWebsiteCount == 0 && activeLocalWebDomainTokenCount > 0 {
            return "\(siteText) on iPhone"
        }

        return siteText
    }

    private var focusProtectionSummaryRow: some View {
        Button(action: openFocusProtectionSummary) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                if shouldShowFocusProtectionSummaryIcons {
                    focusProtectionIconStack
                }

                Text(focusProtectionSummaryText)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(focusProtectionActionLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(height: 42)
            .background {
                Capsule(style: .continuous)
                    .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.86))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(focusProtectionAccessibilityLabel)
    }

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

    private var shouldShowFocusProtectionSummaryIcons: Bool {
        hasFocusProtectionTargets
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

                if focusProtectionHiddenTargetCount > 0 {
                    Text("+\(focusProtectionHiddenTargetCount)")
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.horizontal, 3)
                        .frame(height: focusSummaryIconSize)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .frame(height: focusSummaryIconSize)
            .accessibilityHidden(true)
        }
    }

    private var focusSummaryIconSize: CGFloat { 24 }
    private var focusSummaryIconLimit: Int { 4 }

    private var activeProtectionWebsiteDomains: [String] {
        if viewMode == .schedule {
            let scheduleDomains = (selectedSchedule ?? scheduleManager.activeSchedule)?.websiteDomains ?? []
            return Array(Set(scheduleDomains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })).sorted()
        }

        return activeSessionWebsiteDomains
    }

    private var focusSummaryWebsiteDomains: [String] {
        Array(activeProtectionWebsiteDomains.prefix(1))
    }

    private var focusProtectionHiddenTargetCount: Int {
        max(0, activeBlockedAppCount + activeBlockedSiteCount - focusProtectionVisibleTargetIconCount)
    }

    #if os(iOS)
    private var activeFamilyActivitySelection: FamilyActivitySelection? {
        if viewMode == .schedule {
            return (selectedSchedule ?? scheduleManager.activeSchedule)?.appSelection
        }

        if let selection = modeManager.selectedMode?.appSelection {
            return selection
        }

        return blockEnforcementManager.localAppSelection.hasSelections ? blockEnforcementManager.localAppSelection.selection : nil
    }

    private var focusSummaryApplicationTokens: [ApplicationToken] {
        Array((activeFamilyActivitySelection?.applicationTokens ?? []).prefix(2))
    }

    private var focusSummaryCategoryTokens: [ActivityCategoryToken] {
        let remaining = max(0, 2 - focusSummaryApplicationTokens.count)
        return Array((activeFamilyActivitySelection?.categoryTokens ?? []).prefix(remaining))
    }

    private var focusSummaryWebDomainTokens: [WebDomainToken] {
        let remaining = max(0, focusSummaryIconLimit - focusSummaryNonWebsiteIconCount - focusSummaryWebsiteDomains.count)
        return Array((activeFamilyActivitySelection?.webDomainTokens ?? []).prefix(remaining))
    }

    private var focusSummaryNonWebsiteIconCount: Int {
        activeBlockedAppCount > 0 ? 1 : 0
    }

    private var focusProtectionVisibleTargetIconCount: Int {
        let appIconCount = activeBlockedAppCount > 0 ? 1 : 0
        let savedWebsiteIconCount = focusSummaryWebsiteDomains.isEmpty ? 0 : 1
        let localWebDomainIconCount = appIconCount == 0 && savedWebsiteIconCount == 0 && activeLocalWebDomainTokenCount > 0 ? 1 : 0
        return appIconCount + savedWebsiteIconCount + localWebDomainIconCount
    }
    #else
    private var focusSummaryMacApps: [BlockedMacApp] {
        Array(MacAppBlocker.shared.blockedApps.prefix(1))
    }

    private var focusSummaryNonWebsiteIconCount: Int {
        activeBlockedAppCount > 0 ? 1 : 0
    }

    private var focusProtectionVisibleTargetIconCount: Int {
        (activeBlockedAppCount > 0 ? 1 : 0) + (focusSummaryWebsiteDomains.isEmpty ? 0 : 1)
    }

    @ViewBuilder
    private func focusSummaryMacAppIcon(_ app: BlockedMacApp) -> some View {
        MacAppIcon(app: app, size: focusSummaryIconSize, cornerRadius: 6)
    }
    #endif

    private var focusProtectionSummaryText: String {
        guard hasFocusProtectionTargets else {
            return isTimerActive ? "Timer only" : "Add apps or sites"
        }

        return [
            focusProtectionAppSummaryText,
            focusProtectionSiteSummaryText
        ]
        .compactMap { $0 }
        .joined(separator: ", ")
    }

    private var focusProtectionAppSummaryText: String? {
        guard activeBlockedAppCount > 0 else { return nil }
        return "\(activeBlockedAppCount) app\(activeBlockedAppCount == 1 ? "" : "s")"
    }

    private var focusProtectionSiteSummaryText: String? {
        guard activeBlockedSiteCount > 0 else { return nil }

        if needsSafariWebsiteBlockingSetup {
            return "\(activeBlockedSiteCount) saved site\(activeBlockedSiteCount == 1 ? "" : "s")"
        } else if activeSyncedWebsiteCount > 0 && activeLocalWebDomainTokenCount == 0 && savedWebsitesCanUseMacAndIPhone {
            return "\(activeBlockedSiteCount) site\(activeBlockedSiteCount == 1 ? "" : "s") on Mac and iPhone"
        } else if activeSyncedWebsiteCount > 0 && activeLocalWebDomainTokenCount == 0 {
            return "\(activeBlockedSiteCount) saved site\(activeBlockedSiteCount == 1 ? "" : "s")"
        } else if activeSyncedWebsiteCount == 0 && activeLocalWebDomainTokenCount > 0 {
            return "\(activeBlockedSiteCount) site\(activeBlockedSiteCount == 1 ? "" : "s") on iPhone"
        }

        return "\(activeBlockedSiteCount) site\(activeBlockedSiteCount == 1 ? "" : "s")"
    }

    private var hasFocusProtectionTargets: Bool {
        activeBlockedAppCount + activeBlockedSiteCount > 0
    }

    private var focusProtectionActionLabel: String {
        if isTimerActive {
            if needsSafariWebsiteBlockingSetup {
                #if os(iOS)
                return isIOSSimulatorBuild ? "Edit" : "Setup"
                #else
                return "Setup"
                #endif
            }
            return hasFocusProtectionTargets ? "On" : "Timer"
        }

        return hasFocusProtectionTargets ? "Edit" : "Add"
    }

    private var focusProtectionAccessibilityLabel: String {
        if hasFocusProtectionTargets {
            if needsSafariWebsiteBlockingSetup {
                return "\(focusProtectionSummaryText). \(focusProtectionActionLabel)."
            }

            return "\(isTimerActive ? "Blocking" : "Selected") \(focusProtectionSummaryText). \(focusProtectionActionLabel)."
        }

        return "\(focusProtectionSummaryText). \(focusProtectionActionLabel)."
    }

    private var focusSetupWebsiteListRow: some View {
        Button(action: openQuickBlockEditor) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                if activeSessionWebsiteDomains.isEmpty {
                    ReFocusTargetMark(kind: .websites, size: 30, tint: DesignSystem.Colors.brand)
                } else {
                    HStack(spacing: -8) {
                        ForEach(Array(activeSessionWebsiteDomains.prefix(2).enumerated()), id: \.element) { _, domain in
                            WebsiteFavicon(domain: domain, size: 30, style: .bare)
                        }

                        focusPreviewOverflowBadge(
                            count: max(0, activeSessionWebsiteDomains.count - 2),
                            size: 30
                        )
                    }
                    .frame(width: 44, height: 32, alignment: .leading)
                    .accessibilityHidden(true)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Websites")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(focusSetupWebsiteListDetail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(activeSessionWebsiteDomains.isEmpty ? "Add" : "Edit")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.brand)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(height: 52)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundSubtle)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 0.8)
            }
        }
        .buttonStyle(.plain)
    }

    private var focusSetupWebsiteListDetail: String {
        if activeSessionWebsiteDomains.isEmpty {
            return "Add once for Mac and iPhone."
        }
        return "\(activeSessionWebsiteDomains.count) site\(activeSessionWebsiteDomains.count == 1 ? "" : "s") saved."
    }

    private var focusTogetherSetupSteps: [ReFocusTogetherSetupStep] {
        [
            ReFocusTogetherSetupStep(
                title: "Saved sites",
                detail: activeSessionWebsiteDomains.isEmpty ? "No sites yet." : "Saved for Mac and iPhone.",
                status: activeSessionWebsiteDomains.isEmpty ? "Add" : "\(activeSessionWebsiteDomains.count) site\(activeSessionWebsiteDomains.count == 1 ? "" : "s")",
                icon: ReFocusIconography.Website.policy,
                websiteDomains: activeSessionWebsiteDomains,
                color: activeSessionWebsiteDomains.isEmpty ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.brand,
                action: openQuickBlockEditor
            ),
            ReFocusTogetherSetupStep(
                title: localWebsiteProtectionSetupTitle,
                detail: localWebsiteProtectionSetupDetail,
                status: localWebsiteProtectionSetupStatus,
                icon: localWebsiteProtectionSetupIcon,
                color: localWebsiteProtectionSetupColor,
                action: localWebsiteProtectionSetupAction
            ),
            ReFocusTogetherSetupStep(
                title: "Open Mac",
                detail: deviceRegistry.hasRecentWebsitePolicyMatch ? "Mac has these sites." : "Open ReFocus on Mac.",
                status: deviceRegistry.hasRecentWebsitePolicyMatch ? "Saved" : "Open",
                icon: ReFocusIconography.Website.macPolicy,
                color: deviceRegistry.hasRecentWebsitePolicyMatch ? DesignSystem.Colors.success : DesignSystem.Colors.brand,
                action: openConnectedDevicesFromFocus
            )
        ]
    }

    private var localWebsiteProtectionSetupTitle: String {
        #if os(iOS)
        return needsSafariWebsiteBlockingSetup ? "Turn on Safari" : "iPhone"
        #else
        return "Mac"
        #endif
    }

    private var localWebsiteProtectionSetupDetail: String {
        #if os(iOS)
        if needsSafariWebsiteBlockingSetup {
            return "Turn on Safari first."
        }
        return activeBlockedAppCount == 0 ? "Start Focus to block in Safari." : "Start Focus to block Safari and apps."
        #else
        return "Blocks saved sites on Mac."
        #endif
    }

    private var localWebsiteProtectionSetupStatus: String {
        #if os(iOS)
        if needsSafariWebsiteBlockingSetup {
            return "Turn on"
        }
        return activeBlockedAppCount == 0 ? "On" : "\(activeBlockedAppCount) app\(activeBlockedAppCount == 1 ? "" : "s")"
        #else
        return "On"
        #endif
    }

    private var localWebsiteProtectionSetupIcon: String {
        #if os(iOS)
        return contentBlocker.isEnabled ? ReFocusIconography.Website.safariPrepared : ReFocusIconography.Website.safari
        #else
        return ReFocusIconography.Website.platformPrepared
        #endif
    }

    private var localWebsiteProtectionSetupColor: Color {
        needsSafariWebsiteBlockingSetup ? DesignSystem.Colors.warning : DesignSystem.Colors.brand
    }

    private func localWebsiteProtectionSetupAction() {
        if needsSafariWebsiteBlockingSetup {
            openSafariWebsiteBlockingSetup()
        } else {
            openQuickBlockEditor()
        }
    }

    private func openFocusTogetherPrimaryAction() {
        if shouldShowAddBlockersPrimary {
            openQuickBlockEditor()
        } else {
            startFocusSession()
        }
    }

    private func openConnectedDevicesFromFocus() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "settings",
                ReFocusDeepLinkKey.screen: "connected-devices"
            ]
        )
    }

    private func focusSetupRow(mark: ReFocusTargetMark.Kind, title: String, detail: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ReFocusTargetMark(kind: mark, size: 34, tint: focusSurfaceAccent)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var focusHeroTitleRow: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            focusTitleIdentityMark

            VStack(alignment: .leading, spacing: 1) {
                Text(heroTitle)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                if !heroSubtitle.isEmpty {
                    Text(heroSubtitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            if viewMode == .timer && !isTimerActive {
                focusDurationButton
            }
        }
    }

    private var focusReadyVisual: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            focusReadyIdentityMark

            VStack(alignment: .leading, spacing: 5) {
                Text(focusReadyHeadline)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)

                Text(focusReadyDetail)
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var focusTitleIdentityMark: some View {
        ReFocusTargetMark(kind: .blocklist, size: 34, tint: DesignSystem.Colors.textTertiary)
    }

    @ViewBuilder
    private var focusReadyIdentityMark: some View {
        if activeBlockedAppCount > 0 || activeBlockedSiteCount > 0 {
            focusTargetIdentityPreview(iconSize: 42, maxVisible: 3)
                .frame(width: 74, height: 46, alignment: .leading)
        } else {
            ReFocusTargetMark(kind: .blocklist, size: 54, tint: DesignSystem.Colors.textTertiary)
        }
    }

    @ViewBuilder
    private func focusTargetIdentityPreview(iconSize: CGFloat, maxVisible: Int) -> some View {
        if activeBlockedAppCount > 0 || activeBlockedSiteCount > 0 {
            #if os(iOS)
            let firstWebsite = activeProtectionWebsiteDomains.first
            let shouldShowLocalWebDomainIcon = activeBlockedAppCount == 0 && firstWebsite == nil && activeLocalWebDomainTokenCount > 0
            let visibleCount = (activeBlockedAppCount > 0 ? 1 : 0) + (firstWebsite == nil ? 0 : 1) + (shouldShowLocalWebDomainIcon ? 1 : 0)

            HStack(spacing: 8) {
                if let selection = activeFamilyActivitySelection, activeBlockedAppCount > 0 {
                    ReFocusScreenTimeTargetIcon(
                        selection: selection,
                        size: iconSize,
                        tint: DesignSystem.Colors.brand,
                        showsCountBadge: false,
                        fallbackSystemName: ReFocusIconography.Setup.localApps
                    )
                }

                if let domain = firstWebsite {
                    WebsiteFavicon(domain: domain, size: iconSize, style: .bare)
                }

                if let selection = activeFamilyActivitySelection, shouldShowLocalWebDomainIcon {
                    ReFocusScreenTimeTargetIcon(
                        selection: selection,
                        size: iconSize,
                        tint: DesignSystem.Colors.brand,
                        showsCountBadge: false,
                        fallbackSystemName: ReFocusIconography.Website.policy
                    )
                }

                focusPreviewOverflowBadge(
                    count: max(0, activeBlockedAppCount + activeBlockedSiteCount - visibleCount),
                    size: iconSize
                )
            }
            .frame(height: iconSize)
            .accessibilityHidden(true)
            #else
            let firstApp = MacAppBlocker.shared.blockedApps.first
            let firstWebsite = activeProtectionWebsiteDomains.first
            let visibleCount = (firstApp == nil ? 0 : 1) + (firstWebsite == nil ? 0 : 1)

            HStack(spacing: 8) {
                if let app = firstApp {
                    MacAppIcon(app: app, size: iconSize, cornerRadius: max(6, iconSize * 0.22))
                }

                if let domain = firstWebsite {
                    WebsiteFavicon(domain: domain, size: iconSize, style: .bare)
                }

                focusPreviewOverflowBadge(
                    count: max(0, activeBlockedAppCount + activeBlockedSiteCount - visibleCount),
                    size: iconSize
                )
            }
            .frame(height: iconSize)
            .accessibilityHidden(true)
            #endif
        } else {
            ReFocusTargetSummaryMark(
                kind: .blocklist,
                count: activeBlockedAppCount + activeBlockedSiteCount,
                size: iconSize,
                tint: DesignSystem.Colors.brand
            )
        }
    }

    @ViewBuilder
    private func focusPreviewOverflowBadge(count: Int, size: CGFloat) -> some View {
        if count > 0 {
            Text("+\(count)")
                .font(.system(size: max(8, size * 0.24), weight: .semibold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.70)
                .padding(.horizontal, 3)
                .frame(height: size)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    #if os(iOS)
    private var activeLocalTargetTokenCount: Int {
        (activeFamilyActivitySelection?.applicationTokens.count ?? 0) +
            (activeFamilyActivitySelection?.categoryTokens.count ?? 0) +
            (activeFamilyActivitySelection?.webDomainTokens.count ?? 0)
    }
    #else
    private var focusPreviewMacApps: [BlockedMacApp] {
        Array(MacAppBlocker.shared.blockedApps.prefix(4))
    }
    #endif

    private var focusDurationButton: some View {
        Button {
            showingDurationPicker = true
        } label: {
            HStack(spacing: 5) {
                Text(compactDuration(selectedDuration))
                    .font(DesignSystem.Typography.captionMedium)
                    .lineLimit(1)

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(DesignSystem.Colors.textPrimary)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 9)
            .background { Capsule().fill(DesignSystem.Colors.backgroundElevated) }
            .overlay {
                Capsule()
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var focusSharedListTone: ReFocusLinkMark.Tone {
        if preflightNeedsRepair || needsSafariWebsiteBlockingSetup {
            return .warning
        }
        if activeBlockedSiteCount > 0 || activeBlockedAppCount > 0 {
            return .synced
        }
        return .idle
    }

    private var focusReadyHeadline: String {
        if activeBlockedSiteCount > 0 && savedWebsitesCanUseMacAndIPhone {
            return "Website list set"
        }

        if activeBlockedAppCount > 0 && activeBlockedSiteCount > 0 {
            return "\(activeBlockedAppCount + activeBlockedSiteCount) blockers set"
        }
        if activeBlockedSiteCount > 0 {
            return "\(activeBlockedSiteCount) site\(activeBlockedSiteCount == 1 ? "" : "s") set"
        }
        if activeBlockedAppCount > 0 {
            return "\(activeBlockedAppCount) app\(activeBlockedAppCount == 1 ? "" : "s") set"
        }
        return "Focus"
    }

    private var focusReadyDetail: String {
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                return "Start Focus anytime."
            }
            #endif
            return "Turn on Safari once."
        }

        if activeSyncedWebsiteCount > 0 && savedWebsitesCanUseMacAndIPhone {
            return "Saved for Mac and iPhone."
        }

        if activeBlockedAppCount > 0 && activeBlockedSiteCount == 0 {
            return localAppsProtectionLabel
        }

        return "Start Focus anytime."
    }

    @ViewBuilder
    private var focusHeroGlyph: some View {
        ReFocusFocusGlyph(kind: heroGlyphKind, color: focusSurfaceAccent, size: 40)
    }

    private var focusMetricStrip: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DesignSystem.Spacing.sm) {
            focusMetric(
                glyph: .apps,
                color: focusSurfaceAccent,
                value: "\(activeBlockedAppCount)",
                label: "Local apps"
            )

            focusMetric(
                glyph: .websites,
                color: focusSurfaceAccent,
                value: "\(activeBlockedSiteCount)",
                label: "Websites"
            )

            focusMetric(
                glyph: .sync,
                color: syncStatusColor,
                value: syncStatusTitle,
                label: "Mac and iPhone"
            )

            focusMetric(
                glyph: viewMode == .timer ? .duration : .schedule,
                color: focusSurfaceAccent,
                value: viewMode == .timer ? compactDuration(selectedDuration) : scheduleMetricValue,
                label: viewMode == .timer ? "Duration" : "Next rule"
            )
        }
    }

    private func focusMetric(glyph: ReFocusFocusGlyph.Kind, color: Color, value: String, label: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ReFocusFocusGlyph(kind: glyph, color: color, size: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 11)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var focusProgressBar: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            HStack(spacing: 4) {
                Text(isTimerActive ? "Session progress" : "Session plan")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Spacer()

                Text(isTimerActive ? "\(Int(currentProgress * 100))%" : formatDuration(selectedDuration))
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(DesignSystem.Colors.backgroundElevated)

                    Capsule()
                        .fill(focusSurfaceAccent)
                        .frame(width: proxy.size.width * max(0.04, isTimerActive ? currentProgress : 1))
                }
            }
            .frame(height: 7)
        }
    }

    private var heroGlyphKind: ReFocusFocusGlyph.Kind {
        if viewMode == .schedule {
            return .schedule
        }
        if sessionIsStrict {
            return .commitment
        }
        return .focusWindow
    }

    private var heroIcon: String {
        if viewMode == .schedule {
            return scheduleManager.activeSchedule?.isStrictMode == true ? "lock.fill" : "calendar"
        }
        return modeManager.selectedMode?.icon ?? "timer"
    }

    private var heroTitle: String {
        if viewMode == .schedule {
            if let active = scheduleManager.activeSchedule {
                return active.name
            }
            if let next = scheduleManager.findNextEnabledSchedule() {
                return next.name
            }
            return "Schedule"
        }
        return modeManager.selectedMode?.displayName ?? "Focus"
    }

    private var heroSubtitle: String {
        if viewMode == .schedule {
            if scheduleManager.isScheduleActive {
                return "Blocking until \(scheduleManager.activeSchedule?.endTime.formatted ?? "")"
            }
            if scheduleManager.schedules.isEmpty {
                return "Automate your focus windows"
            }
            return "Next focus is set"
        }
        if isTimerActive {
            if needsSafariWebsiteBlockingSetup {
                if activeBlockedAppCount > 0 {
                    return sessionIsStrict ? "Apps locked" : "Apps are blocked"
                }

                return sessionIsStrict ? "Locked timer" : "Timer running"
            }

            return sessionIsStrict ? "Session locked" : "Distractions are blocked"
        }
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild { return "Websites saved" }
            #endif
            return "Turn on Safari to block"
        }
        return activeBlockedSiteCount + activeBlockedAppCount > 0 ? "Start Focus" : ""
    }

    private var scheduleMetricValue: String {
        if scheduleManager.isScheduleActive {
            return "active"
        }
        if let timeUntil = scheduleManager.timeUntilNextSchedule {
            return formatTimeUntilSchedule(timeUntil)
        }
        return "none"
    }

    private var syncStatusTitle: String {
        if !premiumManager.isPremium { return "Saved sites" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return "Saving" }
        if activeBlockedSiteCount > 0 { return "Saved" }
        return localDeviceStatusTitle
    }

    private var localDeviceStatusTitle: String {
        #if os(iOS)
        return "iPhone"
        #else
        return "Mac"
        #endif
    }

    private var pairedDeviceStatusTitle: String {
        #if os(iOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var syncStatusIcon: String {
        if !premiumManager.isPremium { return ReFocusIconography.Premium.deviceSync }
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return ReFocusIconography.Website.syncPending }
        if activeBlockedSiteCount > 0 && deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if activeBlockedSiteCount > 0 && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch { return ReFocusIconography.Premium.deviceSync }
        if activeBlockedSiteCount > 0 && deviceRegistry.hasRecentWebsitePolicyMatch { return ReFocusIconography.Website.platformPrepared }
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.deviceSync }
        if syncCoordinator.syncStatus == .synced { return ReFocusIconography.Website.syncMatched }
        return ReFocusIconography.Website.localOnly
    }

    private var syncStatusColor: Color {
        if !premiumManager.isPremium { return DesignSystem.Colors.accent }
        if !supabaseManager.isAuthenticated { return DesignSystem.Colors.brand }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return DesignSystem.Colors.warning }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return DesignSystem.Colors.info }
        if activeBlockedSiteCount > 0 && deviceRegistry.hasRecentWebsitePolicyMismatch { return DesignSystem.Colors.warning }
        if activeBlockedSiteCount > 0 && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch { return DesignSystem.Colors.warning }
        if activeBlockedSiteCount > 0 && deviceRegistry.hasRecentWebsitePolicyMatch { return DesignSystem.Colors.textSecondary }
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentlySeenOtherDevice { return DesignSystem.Colors.textSecondary }
        if syncCoordinator.syncStatus == .synced { return DesignSystem.Colors.textSecondary }
        return DesignSystem.Colors.textSecondary
    }

    private var sessionPreflightPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Protection check")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(preflightSummary)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text(preflightScoreLabel)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(preflightScoreColor)
                    .padding(.horizontal, DesignSystem.Spacing.sm)
                    .frame(height: 28)
                    .background {
                        Capsule()
                            .fill(preflightScoreColor.opacity(0.13))
                    }
                    .overlay {
                        Capsule()
                            .strokeBorder(preflightScoreColor.opacity(0.25), lineWidth: 1)
                    }
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                ForEach(sessionPreflightRows) { row in
                    preflightRow(row)
                }
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.82))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(preflightScoreColor.opacity(0.22), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Protection check, \(preflightScoreLabel). \(preflightSummary)")
    }

    private var compactPreflightStrip: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            ReFocusFocusGlyph(kind: preflightStripGlyphKind, color: preflightScoreColor, size: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(focusNoticeTitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(focusNoticeDetail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.sm)

            if shouldShowFocusNoticeAction {
                Button {
                    openFocusNoticeAction()
                } label: {
                    Text(focusNoticeActionTitle)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.background)
                .padding(.horizontal, 10)
                .frame(minWidth: 58, minHeight: 26)
                .background {
                    Capsule()
                        .fill(DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.82))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(preflightScoreColor.opacity(0.20), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(focusNoticeTitle). \(focusNoticeDetail)")
    }

    private var shouldShowCompactPreflightStrip: Bool {
        #if os(iOS)
        if needsSafariWebsiteBlockingSetup && isIOSSimulatorBuild {
            return false
        }
        #endif

        return !isTimerActive && viewMode == .timer && preflightNeedsRepair
    }

    private func preflightRow(_ row: SessionPreflightRow) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            preflightRowIcon(row)
                .frame(width: preflightTargetIconFrameWidth, height: 34, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(row.title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(row.status.label)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(row.status.color)
                        .lineLimit(1)
                }

                Text(row.detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            if let actionTitle = row.actionTitle, let action = row.action {
                Button(actionTitle) {
                    action()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(row.status.color)
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 7)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
        }
    }

    private var preflightTargetIconFrameWidth: CGFloat { 58 }

    @ViewBuilder
    private func preflightRowIcon(_ row: SessionPreflightRow) -> some View {
        switch row.id {
        case "targets":
            if hasTimerProtectionTargets {
                focusTargetIdentityPreview(iconSize: 24, maxVisible: 3)
            } else {
                preflightFallbackIcon(for: row)
            }
        case "websites", "sync":
            if !activeSessionWebsiteDomains.isEmpty {
                ReFocusTargetSummaryMark(
                    kind: .websites,
                    count: activeSessionWebsiteDomains.count,
                    size: 24,
                    tint: row.status.color
                )
            } else {
                preflightFallbackIcon(for: row)
            }
        default:
            preflightFallbackIcon(for: row)
        }
    }

    private func preflightFallbackIcon(for row: SessionPreflightRow) -> some View {
        ReFocusFocusGlyph(kind: preflightGlyphKind(for: row), color: row.status.color, size: 28)
    }

    private var sessionPreflightRows: [SessionPreflightRow] {
        [
            targetPreflightRow,
            websitePreflightRow,
            syncPreflightRow,
            lockPreflightRow
        ]
    }

    private var targetPreflightRow: SessionPreflightRow {
        if hasTimerProtectionTargets {
            return SessionPreflightRow(
                id: "targets",
                icon: ReFocusIconography.Website.platformPrepared,
                title: "What blocks",
                detail: "\(activeBlockedAppCount) iPhone app\(activeBlockedAppCount == 1 ? "" : "s") and \(activeSessionWebsiteDomains.count) shared website\(activeSessionWebsiteDomains.count == 1 ? "" : "s") selected.",
                status: .ready,
                actionTitle: "Edit",
                action: openQuickBlockEditor
            )
        }

        return SessionPreflightRow(
                id: "targets",
                icon: "shield.slash",
                title: "What blocks",
                detail: "Choose iPhone apps or shared websites before starting.",
            status: .setup,
            actionTitle: "Add",
            action: openQuickBlockEditor
        )
    }

    private var websitePreflightRow: SessionPreflightRow {
        let websiteCount = activeSessionWebsiteDomains.count
        guard websiteCount > 0 else {
            return SessionPreflightRow(
                id: "websites",
                icon: ReFocusIconography.Website.policy,
                title: "Saved sites",
                detail: "Add sites for Focus.",
                status: .setup,
                actionTitle: "Add",
                action: openQuickBlockEditor
            )
        }

        if websiteSyncManager.hasWebsiteSyncFailure {
            return SessionPreflightRow(
                id: "websites",
                icon: ReFocusIconography.Website.syncMismatch,
                title: "Saved sites",
                detail: "A site change needs another try.",
                status: .attention,
                actionTitle: "Retry",
                action: retryWebsitePolicySync
            )
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return SessionPreflightRow(
                id: "websites",
                icon: ReFocusIconography.Website.syncPending,
                title: "Saved sites",
                detail: "Saving \(websiteCount) site\(websiteCount == 1 ? "" : "s").",
                status: .pending,
                actionTitle: "Save now",
                action: retryWebsitePolicySync
            )
        }

        if needsSafariWebsiteBlockingSetup {
            return SessionPreflightRow(
                id: "websites",
                icon: ReFocusIconography.Website.safari,
                title: "Safari setup",
                detail: "Turn on Safari before Focus can block saved sites.",
                status: .attention,
                actionTitle: "Turn on",
                action: openSafariWebsiteBlockingSetup
            )
        }

        return SessionPreflightRow(
            id: "websites",
            icon: ReFocusIconography.Website.policy,
            title: "Saved sites",
            detail: "\(websiteCount) site\(websiteCount == 1 ? "" : "s") saved.",
            status: .ready,
            actionTitle: "Edit",
            action: openQuickBlockEditor
        )
    }

    private var syncPreflightRow: SessionPreflightRow {
        if !premiumManager.isPremium {
            return SessionPreflightRow(
                id: "sync",
                icon: ReFocusIconography.Premium.deviceSync,
                title: "Sites",
                detail: "Saved sites on Mac and iPhone.",
                status: .setup,
                actionTitle: "See plan",
                action: { showingPaywall = true }
            )
        }

        if !supabaseManager.isAuthenticated {
            return SessionPreflightRow(
                id: "sync",
                icon: ReFocusIconography.Premium.accountNeeded,
                title: "Sites",
                detail: "Sign in for saved sites on Mac.",
                status: .setup,
                actionTitle: "Sign in",
                action: { showingSyncSignIn = true }
            )
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return SessionPreflightRow(
                id: "sync",
                icon: ReFocusIconography.Website.syncMismatch,
                title: "Sites",
                detail: "Saved here. Retry for \(pairedDeviceStatusTitle).",
                status: .attention,
                actionTitle: "Retry",
                action: retryWebsitePolicySync
            )
        }

        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting {
            return SessionPreflightRow(
                id: "sync",
                icon: ReFocusIconography.Website.syncPending,
                title: "Sites",
                detail: "Saving these sites for \(pairedDeviceStatusTitle).",
                status: .pending,
                actionTitle: "Check",
                action: openProtectionDiagnostics
            )
        }

        if activeSessionWebsiteDomains.isEmpty {
            return SessionPreflightRow(
                id: "sync",
                icon: ReFocusIconography.Website.syncMatched,
                title: "Sites",
                detail: deviceRegistry.hasRecentlySeenOtherDevice ? "Add sites anytime." : "Open ReFocus on Mac.",
                status: deviceRegistry.hasRecentlySeenOtherDevice ? .ready : .setup,
                actionTitle: "Check",
                action: openProtectionDiagnostics
            )
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return SessionPreflightRow(
                id: "sync",
                icon: "exclamationmark.circle",
                title: "Sites",
                detail: "Update Mac and iPhone.",
                status: .attention,
                actionTitle: "Update",
                action: openProtectionDiagnostics
            )
        }

        if deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch {
            return SessionPreflightRow(
                id: "sync",
                icon: "questionmark.circle",
                title: "Sites",
                detail: "Open ReFocus on Mac once.",
                status: .attention,
                actionTitle: "Check",
                action: openProtectionDiagnostics
            )
        }

        if deviceRegistry.hasRecentWebsitePolicyMatch {
            return SessionPreflightRow(
                id: "sync",
                icon: "checkmark.circle",
                title: "Sites",
                detail: "Mac has these sites.",
                status: .ready,
                actionTitle: "View",
                action: openProtectionDiagnostics
            )
        }

        return SessionPreflightRow(
            id: "sync",
            icon: ReFocusIconography.Website.macPolicy,
            title: "Sites",
            detail: "Open ReFocus on Mac.",
            status: .attention,
            actionTitle: "Open",
            action: openProtectionDiagnostics
        )
    }

    private var lockPreflightRow: SessionPreflightRow {
        let modeHasStrictMode = modeManager.selectedMode?.isStrictMode ?? false
        let strictWillApply = modeHasStrictMode || premiumManager.isStrictModeEnabled

        guard strictWillApply else {
            return SessionPreflightRow(
                id: "lock",
                icon: "lock.open",
                title: "Commitment",
                detail: "Soft session. You can end early after the confirmation delay.",
                status: .ready,
                actionTitle: nil,
                action: nil
            )
        }

        if premiumManager.isPremium {
            return SessionPreflightRow(
                id: "lock",
                icon: "lock.fill",
                title: "Commitment",
                detail: "Strict Mode will lock this \(formatDuration(selectedDuration)) session.",
                status: .ready,
                actionTitle: nil,
                action: nil
            )
        }

        return SessionPreflightRow(
            id: "lock",
            icon: "lock.trianglebadge.exclamationmark",
            title: "Commitment",
            detail: "Session Lock is in the yearly plan.",
            status: .attention,
            actionTitle: "See plan",
            action: { showingPaywall = true }
        )
    }

    private var readyPreflightCount: Int {
        sessionPreflightRows.filter { $0.status == .ready }.count
    }

    private var preflightScoreLabel: String {
        if readyPreflightCount == sessionPreflightRows.count {
            return "All set"
        }

        return "\(readyPreflightCount)/\(sessionPreflightRows.count) set"
    }

    private var preflightScoreColor: Color {
        if readyPreflightCount == sessionPreflightRows.count {
            return DesignSystem.Colors.success
        }
        return preflightNeedsRepair ? DesignSystem.Colors.warning : DesignSystem.Colors.brand
    }

    private var preflightStripGlyphKind: ReFocusFocusGlyph.Kind {
        if readyPreflightCount == sessionPreflightRows.count {
            return .ready
        }
        return preflightNeedsRepair ? .repair : .setup
    }

    private func preflightGlyphKind(for row: SessionPreflightRow) -> ReFocusFocusGlyph.Kind {
        if row.status == .attention {
            return .repair
        }

        switch row.id {
        case "targets":
            return .blocklist
        case "websites":
            return .websites
        case "sync":
            return .sync
        case "lock":
            return .commitment
        default:
            return row.status == .ready ? .ready : .setup
        }
    }

    private var preflightNeedsRepair: Bool {
        let strictRequiresPremium = (modeManager.selectedMode?.isStrictMode ?? false || premiumManager.isStrictModeEnabled) && !premiumManager.isPremium
        return websiteSyncManager.hasWebsiteSyncFailure ||
            syncCoordinator.syncStatus == .error ||
            needsSafariWebsiteBlockingSetup ||
            deviceRegistry.hasRecentWebsitePolicyMismatch ||
            (activeBlockedSiteCount > 0 && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch) ||
            strictRequiresPremium
    }

    private var preflightSummary: String {
        if readyPreflightCount == sessionPreflightRows.count {
            return "All set. Start Focus."
        }
        if preflightNeedsRepair {
            return "One step before Focus."
        }
        return shouldShowAddBlockersPrimary ? "Choose what to block first." : "One step before Focus."
    }

    private var focusNoticeTitle: String {
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Sites saved here"
        }
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                return "Websites saved"
            }
            #endif
            return "Turn on Safari"
        }
        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Saved sites differ"
        }
        if (modeManager.selectedMode?.isStrictMode ?? false || premiumManager.isStrictModeEnabled) && !premiumManager.isPremium {
            return "Session Lock needs yearly plan"
        }
        return "Check sites"
    }

    private var focusNoticeDetail: String {
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Retry so \(pairedDeviceStatusTitle) gets the same sites."
        }
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                return "Start Focus anytime."
            }
            #endif
            return "Turn on Safari for saved sites."
        }
        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Update Mac and iPhone."
        }
        if (modeManager.selectedMode?.isStrictMode ?? false || premiumManager.isStrictModeEnabled) && !premiumManager.isPremium {
            return "Start without Session Lock."
        }
        return "Open \(pairedDeviceStatusTitle) once."
    }

    private var focusNoticeActionTitle: String {
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Retry"
        }
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                return "Start"
            }
            #endif
            return "Open"
        }
        if (modeManager.selectedMode?.isStrictMode ?? false || premiumManager.isStrictModeEnabled) && !premiumManager.isPremium {
            return "See plan"
        }
        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Choose"
        }
        return "Check"
    }

    private var shouldShowFocusNoticeAction: Bool {
        #if os(iOS)
        if needsSafariWebsiteBlockingSetup && isIOSSimulatorBuild {
            return false
        }
        #endif
        return true
    }

    private func openFocusNoticeAction() {
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            retryWebsitePolicySync()
        } else if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                openConnectedDevicesFromFocus()
            } else {
                openSafariWebsiteBlockingSetup()
            }
            #else
            openSafariWebsiteBlockingSetup()
            #endif
        } else if (modeManager.selectedMode?.isStrictMode ?? false || premiumManager.isStrictModeEnabled) && !premiumManager.isPremium {
            showingPaywall = true
        } else {
            openProtectionDiagnostics()
        }
    }

    private func openQuickBlockEditor() {
        if modeManager.selectedMode != nil {
            showingQuickBlockEditor = true
        } else {
            showingModesPicker = true
        }
    }

    private var localAppsProtectionLabel: String {
        #if os(macOS)
        return "Mac only"
        #else
        return "iPhone only"
        #endif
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

    private func retryWebsitePolicySync() {
        Task {
            try? await websiteSyncManager.retryPendingWebsiteMutations()
            _ = try? await syncCoordinator.bootstrapDeviceSync()
        }
    }

    private var activeBlockedSiteCount: Int {
        activeSyncedWebsiteCount + activeLocalWebDomainTokenCount
    }

    private var savedWebsitesCanUseMacAndIPhone: Bool {
        premiumManager.isPremium && supabaseManager.isAuthenticated
    }

    private var activeSyncedWebsiteCount: Int {
        activeProtectionWebsiteDomains.count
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

    // MARK: - View Mode Toggle

    private var viewModeToggle: some View {
        GeometryReader { geometry in
            let segmentWidth = (geometry.size.width - 8) / 2

            ZStack(alignment: .leading) {
                // Background
                Capsule()
                    .fill(DesignSystem.Colors.backgroundSubtle)

                // Sliding selection indicator
                Capsule()
                    .fill(DesignSystem.Colors.accent)
                    .frame(width: segmentWidth)
                    .offset(x: viewMode == .timer ? 4 : segmentWidth + 4)

                // Buttons
                HStack(spacing: 0) {
                    ForEach(FocusViewMode.allCases, id: \.self) { mode in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModeString = mode.rawValue
                            }
                        } label: {
                            HStack(spacing: DesignSystem.Spacing.xs) {
                                Image(systemName: mode.iconName)
                                    .font(.system(size: 14))

                                Text(mode.displayTitle)
                                    .font(DesignSystem.Typography.captionMedium)
                            }
                            .foregroundStyle(viewMode == mode ? DesignSystem.Colors.background : DesignSystem.Colors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: geometry.size.height)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .frame(height: 40)
        .padding(.horizontal, DesignSystem.Spacing.lg)
    }

    // MARK: - Shared Ring Area

    private var timerRingArea: some View {
        let ringSize = premiumRingSize

        return ZStack {
            Circle()
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
                .frame(width: ringSize + 22, height: ringSize + 22)

            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 9)
                .frame(width: ringSize, height: ringSize)

            Group {
                if viewMode == .timer {
                    timerRingContent
                } else {
                    scheduleRingContent
                }
            }
            .animation(.easeInOut(duration: 0.2), value: viewMode)
        }
        .frame(width: ringSize, height: ringSize)
    }

    private var timerRingContent: some View {
        let ringSize = premiumRingSize

        return ZStack {
            Circle()
                .fill(Color.black.opacity(0.18))
                .frame(width: ringSize - 28, height: ringSize - 28)

            Circle()
                .trim(from: 0, to: isTimerActive ? currentProgress : 1.0)
                .stroke(
                    AngularGradient(
                        colors: [
                            modeColor.opacity(0.72),
                            Color.white.opacity(0.78),
                            modeColor
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 7, lineCap: .round)
                )
                .frame(width: ringSize, height: ringSize)
                .rotationEffect(.degrees(-90))
                .shadow(color: modeColor.opacity(isTimerActive ? 0.42 : 0.22), radius: 12, x: 0, y: 0)

            VStack(spacing: 9) {
                Text(remainingTimeString)
                    .font(timerFont)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    if sessionIsStrict && isTimerActive {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(modeColor)
                    }

                    Text(isTimerActive ? (sessionIsStrict ? "Locked" : "Focusing") : "Set")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isTimerActive ? modeColor : DesignSystem.Colors.textTertiary)
                }
            }
            .frame(maxWidth: ringSize - 42)
        }
    }

    private var scheduleRingContent: some View {
        let ringSize = premiumRingSize

        return ZStack {
            if let activeSchedule = scheduleManager.activeSchedule {
                Circle()
                    .trim(from: 0, to: scheduleProgress)
                    .stroke(DesignSystem.Colors.brand, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .frame(width: ringSize, height: ringSize)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: DesignSystem.Spacing.xs) {
                    Text(formatScheduleRemaining(scheduleManager.liveRemainingTime))
                        .font(scheduleTimerFont(scheduleManager.liveRemainingTime))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Circle()
                            .fill(DesignSystem.Colors.success)
                            .frame(width: 8, height: 8)
                            .modifier(PulsingModifier())

                        if activeSchedule.isStrictMode {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(DesignSystem.Colors.brand)
                        }

                        Text("Active now")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.success)
                    }
                }
                .frame(maxWidth: ringSize - 42)
            } else if let nextSchedule = scheduleManager.findNextEnabledSchedule(),
                      let timeUntil = scheduleManager.timeUntilNextSchedule {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    Text(formatTimeUntilSchedule(timeUntil))
                        .font(.system(size: 36, weight: .light, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .monospacedDigit()

                    VStack(spacing: 4) {
                        Text("Until")
                            .font(.system(size: 11))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                        Text(nextSchedule.name)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                    }
                }
            } else {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "timer")
                        .font(.system(size: 48, weight: .thin))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text("Free time")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
        }
    }

    private var premiumRingSize: CGFloat {
        216
    }

    /// Format time until schedule starts - always clear with labels
    private func formatTimeUntilSchedule(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(seconds) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours >= 24 {
            let days = hours / 24
            let remainingHours = hours % 24
            if remainingHours > 0 {
                return "\(days)d \(remainingHours)h"
            }
            return "\(days) day\(days > 1 ? "s" : "")"
        } else if hours > 0 {
            // Always show with clear labels: "19h 10m" not "19:10"
            if minutes > 0 {
                return "\(hours)h \(minutes)m"
            }
            return "\(hours)h"
        } else if minutes > 0 {
            return "\(minutes) min"
        } else {
            let secs = Int(seconds) % 60
            return "\(secs)s"
        }
    }

    // MARK: - Timer Below Ring Content

    private var timerBelowRingContent: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            if isTimerActive {
                blockingPreview
            }

            if isTimerActive && sessionIsStrict {
                strictModeActiveIndicator
            }
        }
    }

    // MARK: - Schedule Below Ring Content

    @State private var selectedScheduleId: UUID?
    @State private var showingEndScheduleConfirmation = false
    @State private var showingScheduleBlockEditor = false

    private var scheduleBelowRingContent: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            if scheduleManager.schedules.isEmpty {
                EmptyView()
            } else {
                scheduleSelector
                scheduleBlockingPreview
                scheduleActionButtons
            }
        }
    }

    // MARK: - Schedule Blocking Preview (same as Timer side)

    private var scheduleBlockingPreview: some View {
        let schedule = selectedSchedule ?? scheduleManager.activeSchedule

        return Group {
            if let schedule = schedule {
                #if os(iOS)
                let appTokens = Array(schedule.appSelection?.applicationTokens ?? [])
                let categoryTokens = Array(schedule.appSelection?.categoryTokens ?? [])

                BlockingPreviewView(
                    websites: schedule.websiteDomains,
                    appTokens: appTokens,
                    categoryTokens: categoryTokens,
                stateLabel: scheduleBlockingPreviewStateLabel,
                onTapApps: { editingSchedule = schedule },
                onTapSites: { editingSchedule = schedule },
                animateTrigger: selectedScheduleId
                )
                .padding(.horizontal, DesignSystem.Spacing.lg)
                #else
                BlockingPreviewView(
                    websites: schedule.websiteDomains,
                stateLabel: scheduleBlockingPreviewStateLabel,
                onTapSites: { editingSchedule = schedule }
            )
                .padding(.horizontal, DesignSystem.Spacing.lg)
                #endif
            } else if scheduleManager.schedules.isEmpty {
                EmptyView()
            }
        }
    }

    private var emptySchedulePrompt: some View {
        Button {
            showingScheduleList = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundElevated)
                        .frame(width: 42, height: 42)

                    Image(systemName: "calendar")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Create schedule")
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Days, time, blocks.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: DesignSystem.Spacing.md)

                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, DesignSystem.Spacing.lg)
    }

    private var scheduleActionButtons: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            if scheduleManager.isScheduleActive {
                // END SCHEDULE button when active (not strict)
                if let activeSchedule = scheduleManager.activeSchedule, !activeSchedule.isStrictMode {
                    Button {
                        showingEndScheduleConfirmation = true
                    } label: {
                        Text("End Schedule Early")
                    }
                    .buttonStyle(FrostedButtonStyle(isProminent: false))
                    .padding(.horizontal, DesignSystem.Spacing.lg)
                    .confirmationDialog(
                        "End Schedule Early?",
                        isPresented: $showingEndScheduleConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button("End Now", role: .destructive) {
                            scheduleManager.endScheduleEarly()
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("This will unblock all apps and websites until the next scheduled time.")
                    }
                } else if let activeSchedule = scheduleManager.activeSchedule, activeSchedule.isStrictMode {
                    // Locked message for strict schedules
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12))
                        Text("Locked until \(activeSchedule.endTime.formatted)")
                            .font(DesignSystem.Typography.caption)
                    }
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }

            // Always show manage button
            Button {
                showingScheduleList = true
            } label: {
                Text(scheduleManager.schedules.isEmpty ? "Create Schedule" : "Manage Schedules")
            }
            .buttonStyle(ColoredPrimaryButtonStyle(color: DesignSystem.Colors.accent))
            .padding(.horizontal, DesignSystem.Spacing.lg)
        }
        .padding(.top, DesignSystem.Spacing.sm)
    }

    // MARK: - Schedule Selector (Centered)

    private var scheduleSelector: some View {
        Button {
            showingScheduleList = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                scheduleSelectorLeadingIcon

                VStack(alignment: .leading, spacing: 3) {
                    Text(selectedSchedule?.name ?? "Choose a schedule")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Text(selectedScheduleDetail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text("Manage")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, DesignSystem.Spacing.lg)
    }

    @ViewBuilder
    private var scheduleSelectorLeadingIcon: some View {
        if selectedScheduleHasTargets {
            focusTargetIdentityPreview(iconSize: 24, maxVisible: 3)
                .frame(width: 58, height: 38, alignment: .leading)
        } else {
            ReFocusTabMark(kind: .focus, isSelected: true, size: 32)
                .frame(width: 38, height: 38)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                        .fill(DesignSystem.Colors.accent.opacity(0.10))
                }
        }
    }

    private var selectedScheduleHasTargets: Bool {
        guard let schedule = selectedSchedule else { return false }

        #if os(iOS)
        let selection = schedule.appSelection
        let localTargetCount = (selection?.applicationTokens.count ?? 0) +
            (selection?.categoryTokens.count ?? 0) +
            (selection?.webDomainTokens.count ?? 0)
        return localTargetCount > 0 || !schedule.websiteDomains.isEmpty
        #else
        return !schedule.websiteDomains.isEmpty || !MacAppBlocker.shared.blockedApps.isEmpty
        #endif
    }

    private var selectedScheduleDetail: String {
        guard let schedule = selectedSchedule else {
            return "Pick one automatic focus block."
        }

        let durationMinutes = max(0, schedule.endTime.totalMinutes - schedule.startTime.totalMinutes)
        let durationLabel = durationMinutes >= 60 && durationMinutes % 60 == 0
            ? "\(durationMinutes / 60)h"
            : "\(durationMinutes)m"
        return "\(schedule.daysDescription) · \(schedule.timeRangeDescription) · \(durationLabel)"
    }

    private var selectedSchedule: FocusSchedule? {
        if let id = selectedScheduleId {
            return scheduleManager.schedules.first { $0.id == id }
        }
        return scheduleManager.activeSchedule ?? scheduleManager.schedules.first
    }

    @State private var editingSchedule: FocusSchedule?

    private var scheduleRingDisplay: some View {
        ZStack {
            Circle()
                .stroke(DesignSystem.Colors.backgroundCard, lineWidth: 8)
                .frame(width: DesignSystem.Sizes.timerRingSize, height: DesignSystem.Sizes.timerRingSize)

            if let activeSchedule = scheduleManager.activeSchedule {
                // Active schedule - show progress
                Circle()
                    .trim(from: 0, to: scheduleProgress)
                    .stroke(DesignSystem.Colors.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: DesignSystem.Sizes.timerRingSize, height: DesignSystem.Sizes.timerRingSize)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: DesignSystem.Spacing.xs) {
                    if let remaining = scheduleManager.remainingTimeInSchedule {
                        Text(formatScheduleRemaining(remaining))
                            .font(DesignSystem.Typography.timerLarge)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .monospacedDigit()
                    }

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        if activeSchedule.isStrictMode {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(DesignSystem.Colors.accent)
                        }
                        Text("Scheduled")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }
                }
            } else {
                // Free time - show calm state
                VStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "timer")
                        .font(.system(size: 48, weight: .thin))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text("Free time")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
        }
    }

    private var scheduleInfoArea: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            if let activeSchedule = scheduleManager.activeSchedule {
                // Active schedule info
                Text(activeSchedule.name)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Until \(activeSchedule.endTime.formatted)")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            } else if let nextSchedule = findNextSchedule() {
                // Next schedule info
                Text("Next: \(nextSchedule.name)")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(formatNextScheduleTime(nextSchedule))
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            } else if scheduleManager.schedules.isEmpty {
                // Empty state hint
                Text("No schedules yet")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Text("Create one to automate your focus")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            } else {
                // Has schedules but none upcoming
                Text("No upcoming schedules")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Text("All schedules are disabled")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
        }
        .frame(height: 80) // Fixed height to match mode selector area
    }

    private var scheduleEmptyState: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Image(systemName: "calendar")
                .font(.system(size: 64, weight: .thin))
                .foregroundStyle(scheduleAccentColor)

            VStack(spacing: DesignSystem.Spacing.sm) {
                Text("Schedule Your Focus")
                    .font(DesignSystem.Typography.title)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Set recurring times to automatically block distractions. Perfect for work hours or daily routines.")
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignSystem.Spacing.xl)
            }
        }
    }

    private func activeScheduleDisplay(_ schedule: FocusSchedule) -> some View {
        let scheduleColor = DesignSystem.Colors.brand

        return VStack(spacing: DesignSystem.Spacing.lg) {
            // Progress ring for schedule
            ZStack {
                Circle()
                    .stroke(DesignSystem.Colors.backgroundCard, lineWidth: 8)
                    .frame(width: DesignSystem.Sizes.timerRingSize, height: DesignSystem.Sizes.timerRingSize)

                Circle()
                    .trim(from: 0, to: scheduleProgress)
                    .stroke(scheduleColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: DesignSystem.Sizes.timerRingSize, height: DesignSystem.Sizes.timerRingSize)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: DesignSystem.Spacing.xs) {
                    if let remaining = scheduleManager.remainingTimeInSchedule {
                        Text(formatScheduleRemaining(remaining))
                            .font(DesignSystem.Typography.timerLarge)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .monospacedDigit()
                    }

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        if schedule.isStrictMode {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(scheduleColor)
                        }

                        Text("Scheduled")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }
                }
            }

            // Schedule name
            VStack(spacing: DesignSystem.Spacing.xs) {
                Text(schedule.name)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Until \(schedule.endTime.formatted)")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
        }
    }

    private var nextScheduleDisplay: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            // Idle state - no active schedule
            ZStack {
                Circle()
                    .stroke(DesignSystem.Colors.backgroundCard, lineWidth: 8)
                    .frame(width: DesignSystem.Sizes.timerRingSize, height: DesignSystem.Sizes.timerRingSize)

                VStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "timer")
                        .font(.system(size: 48, weight: .thin))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text("Free time")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }

            // Next schedule info
            if let nextSchedule = findNextSchedule() {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    Text("Next: \(nextSchedule.name)")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(formatNextScheduleTime(nextSchedule))
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
        }
    }

    private var scheduleProgress: Double {
        guard let schedule = scheduleManager.activeSchedule,
              let remaining = scheduleManager.remainingTimeInSchedule else {
            return 0
        }

        let totalMinutes = Double(schedule.endTime.totalMinutes - schedule.startTime.totalMinutes)
        let remainingMinutes = remaining / 60.0
        return 1.0 - (remainingMinutes / totalMinutes)
    }

    private func formatScheduleRemaining(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        let secs = Int(seconds) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

    private func findNextSchedule() -> FocusSchedule? {
        let now = Date()
        let calendar = Calendar.current
        let currentWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        let currentTime = TimeComponents.from(date: now)

        // Find enabled schedules
        let enabledSchedules = scheduleManager.schedules.filter { $0.isEnabled }

        // Look for next schedule today
        for schedule in enabledSchedules {
            if let weekday = currentWeekday,
               schedule.days.contains(weekday),
               schedule.startTime > currentTime {
                return schedule
            }
        }

        // Look for schedule on upcoming days
        for dayOffset in 1...7 {
            let futureDate = calendar.date(byAdding: .day, value: dayOffset, to: now) ?? now
            let futureWeekday = Weekday(rawValue: calendar.component(.weekday, from: futureDate))

            for schedule in enabledSchedules {
                if let weekday = futureWeekday, schedule.days.contains(weekday) {
                    return schedule
                }
            }
        }

        return nil
    }

    private func formatNextScheduleTime(_ schedule: FocusSchedule) -> String {
        let now = Date()
        let calendar = Calendar.current
        let currentWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        let currentTime = TimeComponents.from(date: now)

        // Check if it's today
        if let weekday = currentWeekday,
           schedule.days.contains(weekday),
           schedule.startTime > currentTime {
            return "Today at \(schedule.startTime.formatted)"
        }

        // Find the next day
        for dayOffset in 1...7 {
            let futureDate = calendar.date(byAdding: .day, value: dayOffset, to: now) ?? now
            let futureWeekday = Weekday(rawValue: calendar.component(.weekday, from: futureDate))

            if let weekday = futureWeekday, schedule.days.contains(weekday) {
                if dayOffset == 1 {
                    return "Tomorrow at \(schedule.startTime.formatted)"
                } else {
                    return "\(weekday.shortName) at \(schedule.startTime.formatted)"
                }
            }
        }

        return schedule.startTime.formatted
    }

    /// Calculate time interval until the next schedule starts
    private func timeUntilNextSchedule(_ schedule: FocusSchedule) -> TimeInterval? {
        let now = Date()
        let calendar = Calendar.current
        let currentWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        let currentTime = TimeComponents.from(date: now)

        // Check if it's today
        if let weekday = currentWeekday,
           schedule.days.contains(weekday),
           schedule.startTime > currentTime {
            // Calculate seconds until start time today
            let nowComponents = calendar.dateComponents([.hour, .minute, .second], from: now)
            let nowMinutes = (nowComponents.hour ?? 0) * 60 + (nowComponents.minute ?? 0)
            let nowSeconds = nowMinutes * 60 + (nowComponents.second ?? 0)
            let targetSeconds = schedule.startTime.totalMinutes * 60
            return TimeInterval(targetSeconds - nowSeconds)
        }

        // Find the next day
        for dayOffset in 1...7 {
            let futureDate = calendar.date(byAdding: .day, value: dayOffset, to: now) ?? now
            let futureWeekday = Weekday(rawValue: calendar.component(.weekday, from: futureDate))

            if let weekday = futureWeekday, schedule.days.contains(weekday) {
                // Calculate from now until midnight + days + start time
                let startOfToday = calendar.startOfDay(for: now)
                let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday)!
                let targetDate = calendar.date(bySettingHour: schedule.startTime.hour,
                                               minute: schedule.startTime.minute,
                                               second: 0,
                                               of: targetDay)!
                return targetDate.timeIntervalSince(now)
            }
        }

        return nil
    }

    /// Format time until next schedule in a human-readable way
    private func formatTimeUntilNextSchedule(_ schedule: FocusSchedule) -> String? {
        guard let seconds = timeUntilNextSchedule(schedule) else { return nil }

        let totalMinutes = Int(seconds) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours >= 24 {
            let days = hours / 24
            let remainingHours = hours % 24
            if remainingHours > 0 {
                return "\(days)d \(remainingHours)h"
            }
            return "\(days) day\(days > 1 ? "s" : "")"
        } else if hours > 0 {
            if minutes > 0 {
                return "\(hours)h \(minutes)m"
            }
            return "\(hours) hour\(hours > 1 ? "s" : "")"
        } else if minutes > 0 {
            return "\(minutes) min"
        } else {
            return "soon"
        }
    }

    // MARK: - Mode Selector

    private var modeSelector: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("What blocks")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Saved sites on Mac and iPhone. Apps stay on \(localDeviceStatusTitle).")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Button {
                    showingModesPicker = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(width: 36, height: 36)
                        .background {
                            Circle()
                                .fill(Color.white.opacity(0.08))
                        }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, DesignSystem.Spacing.xs)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: DesignSystem.Spacing.sm)], spacing: DesignSystem.Spacing.sm) {
                ForEach(modeManager.modes) { mode in
                    focusModeTile(mode)
                }
            }

            blockingPreview
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func focusModeTile(_ mode: FocusMode) -> some View {
        let isSelected = modeManager.selectedModeId == mode.id

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                modeManager.selectMode(mode)
                selectedDuration = mode.duration
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.xs) {
                Image(systemName: mode.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 22)

                Text(mode.displayName)
                    .font(DesignSystem.Typography.captionMedium)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                if mode.isStrictMode {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                }

                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected ? DesignSystem.Colors.background : DesignSystem.Colors.textPrimary)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(height: 44)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(isSelected ? Color.clear : DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Blocking Preview

    @State private var showingQuickBlockEditor = false

    private var blockingPreview: some View {
        let websites = modeManager.selectedMode?.websiteDomains ?? []
        #if os(iOS)
        let appSelection = modeManager.selectedMode?.appSelection
        let appTokens = Array(appSelection?.applicationTokens ?? [])
        let categoryTokens = Array(appSelection?.categoryTokens ?? [])
        #else
        let appTokens: [Any] = []
        let categoryTokens: [Any] = []
        #endif

        return Group {
            #if os(iOS)
            BlockingPreviewView(
                websites: websites,
                appTokens: appTokens,
                categoryTokens: categoryTokens,
                stateLabel: blockingPreviewStateLabel,
                onTapApps: { showingQuickBlockEditor = true },
                onTapSites: openBlockingPreviewSites,
                animateTrigger: modeManager.selectedModeId
            )
            #else
            BlockingPreviewView(
                websites: websites,
                stateLabel: blockingPreviewStateLabel,
                onTapSites: openBlockingPreviewSites
            )
            #endif
        }
        .padding(.horizontal, DesignSystem.Spacing.xs)
    }

    private func openBlockingPreviewSites() {
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if !isIOSSimulatorBuild {
                openSafariWebsiteBlockingSetup()
                return
            }
            #endif
        }

        showingQuickBlockEditor = true
    }

    // MARK: - Computed Properties

    private var isTimerActive: Bool {
        localTimerActive || (timerSyncManager.timerState?.isActive ?? false)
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

    private var blockingPreviewStateLabel: String {
        if isTimerActive {
            if needsSafariWebsiteBlockingSetup {
                #if os(iOS)
                return isIOSSimulatorBuild ? "Saved" : "Setup"
                #else
                return "Setup"
                #endif
            }
            return "On"
        }

        return "Edit"
    }

    private var scheduleBlockingPreviewStateLabel: String {
        if scheduleManager.isScheduleActive {
            if needsSafariWebsiteBlockingSetup {
                #if os(iOS)
                return isIOSSimulatorBuild ? "Saved" : "Setup"
                #else
                return "Setup"
                #endif
            }
            return "On"
        }

        return "Edit"
    }

    private var isIOSSimulatorBuild: Bool {
        #if os(iOS) && targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    private var hasTimerProtectionTargets: Bool {
        if !activeSessionWebsiteDomains.isEmpty {
            return true
        }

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

    /// Current mode's accent color - animates when mode changes
    /// Uses schedule color when in schedule view mode
    private var modeColor: Color {
        // If in schedule mode, use schedule colors
        if viewMode == .schedule {
            return scheduleAccentColor
        }

        return DesignSystem.Colors.brand
    }

    private var focusSurfaceAccent: Color {
        isSoftSetupState ? DesignSystem.Colors.brand : modeColor
    }

    private var isSoftSetupState: Bool {
        viewMode == .timer && !isTimerActive && !hasTimerProtectionTargets
    }

    private var shouldShowEmptyScheduleSetup: Bool {
        viewMode == .schedule && !isTimerActive && !scheduleManager.isScheduleActive && scheduleManager.schedules.isEmpty
    }

    /// Schedule accent color based on active or next upcoming schedule
    private var scheduleAccentColor: Color {
        DesignSystem.Colors.brand
    }

    private var focusBackdrop: some View {
        GeometryReader { geometry in
            ZStack {
                RadialGradient(
                    colors: [
                        DesignSystem.Colors.brand.opacity(0.10),
                        DesignSystem.Colors.info.opacity(0.04),
                        .clear
                    ],
                    center: UnitPoint(x: 0.18, y: 0.08),
                    startRadius: 0,
                    endRadius: geometry.size.height * 0.42
                )

                RadialGradient(
                    colors: [
                        DesignSystem.Colors.info.opacity(0.06),
                        .clear
                    ],
                    center: UnitPoint(x: 0.9, y: 0.18),
                    startRadius: 0,
                    endRadius: geometry.size.height * 0.36
                )
            }
        }
    }

    /// Warm opal accent (shifts with mode color)
    private var opalAccentColor: Color {
        // Create a complementary warm tone
        let baseHue = modeColor.hueComponent
        let warmHue = (baseHue + 0.08).truncatingRemainder(dividingBy: 1.0) // Slight shift toward warm
        return Color(hue: warmHue, saturation: 0.5, brightness: 0.9)
    }

    /// Cool opal undertone (shifts with mode color)
    private var opalCoolColor: Color {
        // Create a complementary cool tone
        let baseHue = modeColor.hueComponent
        let coolHue = (baseHue - 0.12 + 1.0).truncatingRemainder(dividingBy: 1.0) // Shift toward cool
        return Color(hue: coolHue, saturation: 0.4, brightness: 0.85)
    }

    private var currentProgress: Double {
        if localTimerActive, let end = localTimerEnd {
            let total = selectedDuration
            let remaining = max(0, end.timeIntervalSinceNow)
            return total > 0 ? 1.0 - (remaining / total) : 0
        }
        return timerSyncManager.timerState?.progress ?? 0
    }

    private var currentRemainingTime: TimeInterval {
        if localTimerActive {
            return localTimerRemaining
        }
        return timerSyncManager.displayRemainingTime
    }

    /// Session start regardless of transport: local fallback sessions set
    /// localTimerStart; synced sessions carry start_time on the shared row.
    /// The emergency exit MUST resolve for both — keying it to the local
    /// path alone locked paying subscribers (the standard signed-in path)
    /// out of their promised $1.99 safety valve for the whole session.
    private var sessionStartTime: Date? {
        localTimerStart ?? timerSyncManager.timerState?.startTime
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

    /// Dynamic font size based on duration - smaller for hour+ durations
    private var timerFont: Font {
        let totalSeconds = isTimerActive
            ? Int(currentRemainingTime)
            : Int(selectedDuration)
        let hours = totalSeconds / 3600

        // Use smaller font when showing hours (h:mm:ss format)
        if hours > 0 {
            return .system(size: 44, weight: .light, design: .rounded)
        }
        return .system(size: 56, weight: .light, design: .rounded)
    }

    /// Dynamic font size for schedule timer
    private func scheduleTimerFont(_ duration: TimeInterval) -> Font {
        let hours = Int(duration) / 3600
        if hours > 0 {
            return .system(size: 44, weight: .light, design: .rounded)
        }
        return .system(size: 52, weight: .light, design: .rounded)
    }

    private var remainingTimeString: String {
        let totalSeconds = isTimerActive
            ? Int(currentRemainingTime)
            : Int(selectedDuration)

        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Timer Display

    private var timerDisplay: some View {
        let ringSize: CGFloat = 260
        let strokeWidth: CGFloat = 4

        return ZStack {
            // Soft ambient glow when active
            if isTimerActive {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                modeColor.opacity(0.15),
                                modeColor.opacity(0.05),
                                .clear
                            ],
                            center: .center,
                            startRadius: ringSize * 0.4,
                            endRadius: ringSize * 0.7
                        )
                    )
                    .frame(width: ringSize + 60, height: ringSize + 60)
            }

            // Background ring
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: strokeWidth)
                .frame(width: ringSize, height: ringSize)

            // Progress ring with gradient
            Circle()
                .trim(from: 0, to: isTimerActive ? currentProgress : 1.0)
                .stroke(
                    AngularGradient(
                        colors: [
                            modeColor,
                            modeColor.opacity(0.7),
                            modeColor
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                )
                .frame(width: ringSize, height: ringSize)
                .rotationEffect(.degrees(-90))
                .shadow(color: modeColor.opacity(0.4), radius: 8, x: 0, y: 0)
                .animation(.easeInOut(duration: 0.5), value: currentProgress)

            // Time and status
            VStack(spacing: DesignSystem.Spacing.sm) {
                // Mode name (when active)
                if isTimerActive, let mode = modeManager.selectedMode {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 12, weight: .medium))
                        Text(mode.displayName)
                            .font(DesignSystem.Typography.captionMedium)
                    }
                    .foregroundStyle(modeColor)
                    .padding(.bottom, DesignSystem.Spacing.xs)
                }

                // Time display
                if isTimerActive {
                    Text(remainingTimeString)
                        .font(.system(size: 56, weight: .light, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .accessibilityLabel("\(remainingTimeString) remaining")
                } else {
                    Button {
                        showingDurationPicker = true
                    } label: {
                        Text(remainingTimeString)
                            .font(.system(size: 56, weight: .light, design: .rounded))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Session length, \(remainingTimeString)")
                    .accessibilityHint("Double tap to change the session length")
                }

                // Status
                Text(statusText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isTimerActive ? modeColor : Color.white.opacity(0.4))
            }
        }
    }

    private var statusText: String {
        if isTimerActive {
            return sessionIsStrict ? "Locked" : "Focusing"
        }
        return "set"
    }

    // MARK: - Duration Selector

    private var durationSelector: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ForEach([15, 25, 45, 60], id: \.self) { minutes in
                durationPill(minutes: minutes)
            }

            // Custom duration button
            Button {
                showingDurationPicker = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .buttonStyle(PillButtonStyle(isSelected: false))
        }
    }

    private func durationPill(minutes: Int) -> some View {
        let isSelected = selectedDuration == TimeInterval(minutes * 60)

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                selectedDuration = TimeInterval(minutes * 60)
            }
        } label: {
            Text(minutes < 60 ? "\(minutes)m" : "\(minutes/60)h")
        }
        .buttonStyle(PillButtonStyle(isSelected: isSelected))
    }

    private var preferredStartSummary: String {
        if shouldShowAddBlockersPrimary {
            return "Choose what to block."
        }

        return "\(compactDuration(selectedDuration)) session."
    }

    private var timerSetupCaption: String {
        shouldShowAddBlockersPrimary ? "Next" : "Set"
    }

    private var focusStartActionTitle: String {
        if shouldShowAddBlockersPrimary {
            return "Choose what to block"
        }
        if needsSafariWebsiteBlockingSetup {
            #if os(iOS)
            if isIOSSimulatorBuild {
                return "Start Focus"
            }
            #endif
            return "Turn on Safari"
        }
        return "Start Focus"
    }

    private var shouldShowAddBlockersPrimary: Bool {
        viewMode == .timer && !isTimerActive && !hasTimerProtectionTargets
    }

    // MARK: - Strict Mode Toggle

    private var strictModeToggle: some View {
        Button {
            if premiumManager.isPremium {
                withAnimation(DesignSystem.Animation.quick) {
                    premiumManager.toggleStrictMode()
                }
            } else {
                showingPaywall = true
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: premiumManager.isStrictModeEnabled ? "lock.fill" : "lock.open")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(premiumManager.isStrictModeEnabled
                                     ? DesignSystem.Colors.accent
                                     : DesignSystem.Colors.textMuted)

                Text("Strict Mode")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(premiumManager.isStrictModeEnabled
                                     ? DesignSystem.Colors.textPrimary
                                     : DesignSystem.Colors.textSecondary)

                if !premiumManager.isPremium {
                    Text("Plan")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.accent)
                        }
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .background {
                Capsule()
                    .fill(premiumManager.isStrictModeEnabled
                          ? DesignSystem.Colors.accentSoft
                          : DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        premiumManager.isStrictModeEnabled
                            ? DesignSystem.Colors.accent.opacity(0.5)
                            : DesignSystem.Colors.border,
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Strict Mode Active Indicator

    private var strictModeActiveIndicator: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(DesignSystem.Colors.caution)

            Text("Session locked")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.caution)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.xs)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.caution.opacity(0.12))
        }
    }

    // MARK: - Action Button

    private var actionButton: some View {
        Group {
            if isTimerActive {
                if sessionIsStrict {
                    // STRICT MODE: Session is locked
                    strictModeActionButton
                } else {
                    // Normal session: End button available
                    Button {
                        showingEndDelay = true
                    } label: {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("End Session")
                        }
                    }
                    .buttonStyle(FrostedButtonStyle(isProminent: false))
                    .disabled(isLoading)
                }
            } else {
                // Start focus - prominent frosted white button
                if isLoading {
                    ProgressView()
                        .tint(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background {
                            RoundedRectangle(cornerRadius: 28)
                                .fill(.white.opacity(0.95))
                        }
                } else {
                    FrostedStartButton(
                        title: focusStartActionTitle,
                        accentColor: DesignSystem.Colors.accent,
                        isLocked: premiumManager.isStrictModeEnabled
                    ) {
                        if shouldShowAddBlockersPrimary {
                            openQuickBlockEditor()
                        } else if needsSafariWebsiteBlockingSetup {
                            #if os(iOS)
                            if isIOSSimulatorBuild {
                                startFocusSession()
                            } else {
                                openSafariWebsiteBlockingSetup()
                            }
                            #else
                            openSafariWebsiteBlockingSetup()
                            #endif
                        } else {
                            startFocusSession()
                        }
                    }
                    .animation(.easeInOut(duration: 0.3), value: modeColor)
                }
            }
        }
    }

    /// Strict mode action button - locked by default, emergency exit after commitment
    private var strictModeActionButton: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            switch emergencyExitStatus {
            case .available(let focusedMinutes, _):
                // Commitment met - show emergency exit option (subtle, not prominent)
                Button {
                    showingHardModeDelay = true
                } label: {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "escape")
                            .font(.system(size: 12))
                        Text("Emergency Exit")
                            .font(DesignSystem.Typography.captionMedium)
                    }
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                }
                .buttonStyle(.plain)

                Text("You've focused for \(focusedMinutes) min")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

            case .notAvailable(let reason):
                // Show why exit is not available (or nothing at all)
                switch reason {
                case .notEnoughCommitment(let remaining):
                    // Show subtle countdown to when exit becomes available
                    let minutes = Int(remaining / 60) + 1
                    Text("Session locked for \(minutes) more min")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                case .requiresPro:
                    // Yearly plan members get the emergency exit; free sessions stay locked.
                    Text("Session locked")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                case .fullyLocked:
                    // No escape possible
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12))
                        Text("Session locked until completion")
                            .font(DesignSystem.Typography.caption)
                    }
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                }
            }
        }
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
        startFocusSession()
    }

    #if DEBUG
    private func seedActiveBlockListPreviewForQA() {
        var mode = modeManager.selectedMode ?? FocusMode(
            name: "Focus",
            icon: "timer",
            themeGradient: .amber,
            duration: selectedDuration
        )

        mode.websiteDomains = ["youtube.com", "instagram.com", "reddit.com"]

        if modeManager.modes.contains(where: { $0.id == mode.id }) {
            modeManager.updateMode(mode, syncToServer: false)
        } else {
            modeManager.addMode(mode, syncToServer: false)
        }

        modeManager.selectMode(mode)
    }
    #endif

    private func startFocusSession(allowEmptyProtection: Bool = false) {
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

        // Check if the selected mode has strict mode enabled
        let modeHasStrictMode = modeManager.selectedMode?.isStrictMode ?? false
        let globalStrictEnabled = premiumManager.isStrictModeEnabled

        // If either the mode or global setting has strict mode
        if modeHasStrictMode || globalStrictEnabled {
            // Check if user has Pro access
            if premiumManager.isPremium {
                // Pro user - show confirmation warning
                showingStrictConfirmation = true
            } else {
                // Non-Pro user - show paywall
                showingPaywall = true
            }
            return
        }

        performStartSession(isStrict: false)
    }

    private func performSimulatorSavedSitesStart(allowEmptyProtection: Bool) {
        if !allowEmptyProtection && !hasTimerProtectionTargets {
            showingEmptyProtectionWarning = true
            return
        }

        let modeHasStrictMode = modeManager.selectedMode?.isStrictMode ?? false
        let globalStrictEnabled = premiumManager.isStrictModeEnabled

        if modeHasStrictMode || globalStrictEnabled {
            if premiumManager.isPremium {
                showingStrictConfirmation = true
            } else {
                showingPaywall = true
            }
            return
        }

        performStartSession(isStrict: false)
    }

    private func confirmStartStrict() {
        performStartSession(isStrict: true)
    }

    private func openSafariWebsiteBlockingSetup() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    private static func loadPreferredFocusDuration() -> TimeInterval {
        let savedDuration = UserDefaults.standard.double(forKey: preferredFocusDurationKey)
        guard savedDuration >= 5 * 60, savedDuration <= 24 * 60 * 60 else {
            return defaultFocusDuration
        }
        return savedDuration
    }

    private static func persistPreferredFocusDuration(_ duration: TimeInterval) {
        UserDefaults.standard.set(duration, forKey: preferredFocusDurationKey)
    }

    private func persistPreferredFocusDuration(_ duration: TimeInterval) {
        guard !sessionIsRuntimeProofTest && !pendingRuntimeProofTestStart else { return }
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
                        activeWebsiteDomains: activeModeWebsiteDomains
                    )
                    isLoading = false
                } catch {
                    print("Sync failed, using local timer: \(error)")
                    startLocalTimer()
                    isLoading = false
                }
            }
        } else {
            startLocalTimer()
            isLoading = false
        }
    }

    private func stopFocusSession() {
        // This should only be called for non-strict sessions
        // Strict sessions use the emergency exit flow
        if sessionIsStrict {
            // For strict mode, emergency exit is handled by strictModeActionButton
            return
        }

        // Normal session - show the end delay confirmation
        showingEndDelay = true
    }

    private func clearEmergencyExitPreview() {
        previewEmergencyExitFocusedTime = nil
        previewEmergencyExitRemainingTime = nil
    }

    private func performStopSession() {
        isLoading = true

        if localTimerActive {
            stopLocalTimer()
            isLoading = false
        } else {
            Task {
                do {
                    try await timerSyncManager.stopTimer(completed: false)
                } catch {
                    errorMessage = error.localizedDescription
                    showingError = true
                }
                isLoading = false
            }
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

    private func compactDuration(_ duration: TimeInterval) -> String {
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

    private func shouldOfferSessionReview(for session: FocusSession? = nil) -> Bool {
        guard !localPreferences.isMinimalModeEnabled else { return false }
        guard !sessionIsRuntimeProofTest else { return false }
        guard session?.modeName != runtimeProofTestModeName else { return false }
        return true
    }

    // MARK: - Local Timer (Fallback)

    private func startLocalTimer() {
        currentSessionId = UUID()

        localTimerActive = true
        localTimerStart = Date()
        localTimerEnd = Date().addingTimeInterval(selectedDuration)
        localTimerRemaining = selectedDuration
        sessionPlannedDuration = selectedDuration

        // Persist the session so a force-quit or crash cannot strand shields:
        // the next launch resumes this record or clears stale enforcement.
        persistLocalSessionRecord()

        // Start enforcement
        blockEnforcementManager.startEnforcement()

        // Start countdown
        startLocalCountdownTask()
    }

    private func startLocalCountdownTask() {
        localTimerTask = Task { @MainActor in
            while !Task.isCancelled && localTimerActive {
                if let end = localTimerEnd {
                    localTimerRemaining = max(0, end.timeIntervalSinceNow)

                    if localTimerRemaining <= 0 {
                        stopLocalTimer(completed: true)
                        break
                    }
                }
                try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            }
        }
    }

    private func persistLocalSessionRecord() {
        guard let start = localTimerStart, let end = localTimerEnd else { return }

        #if os(iOS)
        let appCount = blockEnforcementManager.localAppSelection.appCount
        #else
        let appCount = 0
        #endif

        let domains = activeSessionWebsiteDomains
        LocalSessionRecord(
            id: currentSessionId,
            startTime: start,
            endTime: end,
            plannedDurationSeconds: Int(sessionPlannedDuration),
            isStrict: sessionIsStrict || modeManager.selectedMode?.isStrictMode == true,
            modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : modeManager.selectedMode?.name,
            blockedWebsiteCount: domains.count,
            blockedAppCount: appCount,
            blockedWebsites: domains
        ).save()
    }

    /// Relaunch reconciliation for device-local sessions. A force-quit killed
    /// the countdown Task but left Screen Time shields applied with nothing to
    /// clear them. If the persisted session is still running, resume it; if it
    /// ended (or none exists), credit the finished session and sweep stale
    /// enforcement.
    private func reconcileLocalSessionAfterRelaunch() {
        guard !localTimerActive, !isTimerActive else { return }

        guard let record = LocalSessionRecord.load() else {
            blockEnforcementManager.clearStaleEnforcementAfterRelaunch()
            return
        }

        if record.hasEnded {
            let session = FocusSession(
                id: record.id,
                userId: supabaseManager.currentUserId ?? UUID(),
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
                isHardMode: record.isStrict
            )
            statsManager.recordSession(session)
            Task {
                await sessionSyncManager.saveSession(session)
            }

            LocalSessionRecord.clear()
            blockEnforcementManager.clearStaleEnforcementAfterRelaunch()
            return
        }

        // Still running: restore the countdown and reassert enforcement.
        currentSessionId = record.id
        localTimerActive = true
        localTimerStart = record.startTime
        localTimerEnd = record.endTime
        localTimerRemaining = max(0, record.endTime.timeIntervalSinceNow)
        sessionPlannedDuration = TimeInterval(record.plannedDurationSeconds)
        sessionIsStrict = record.isStrict
        blockEnforcementManager.startEnforcement()
        startLocalCountdownTask()
    }

    private func stopLocalTimer(completed: Bool = false) {
        let sessionId = currentSessionId

        // Record session to stats (local and cloud)
        if let startTime = localTimerStart {
            let actualDuration = Int(Date().timeIntervalSince(startTime))
            let blockedDomains = activeSessionWebsiteDomains

            #if os(iOS)
            let appCount = blockEnforcementManager.localAppSelection.appCount
            #else
            let appCount = 0
            #endif

            let session = FocusSession(
                id: sessionId,
                userId: supabaseManager.currentUserId ?? UUID(),
                deviceId: DeviceInfo.currentDeviceId,
                startTime: startTime,
                endTime: Date(),
                plannedDurationSeconds: Int(sessionPlannedDuration),
                actualDurationSeconds: actualDuration,
                wasCompleted: completed,
                blockedWebsiteCount: blockedDomains.count,
                blockedAppCount: appCount,
                blockedWebsites: blockedDomains,
                modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : modeManager.selectedMode?.name,
                isHardMode: sessionIsStrict || modeManager.selectedMode?.isStrictMode == true
            )

            // Record locally
            statsManager.recordSession(session)
            sessionForReview = session
            sessionIdsPromptedForReview.insert(session.id)

            // Sync to Supabase (for cross-device stats)
            Task {
                await sessionSyncManager.saveSession(session)
            }

        }
        localTimerActive = false
        localTimerStart = nil
        localTimerEnd = nil
        localTimerRemaining = 0
        localTimerTask?.cancel()
        localTimerTask = nil
        sessionIsStrict = false
        sessionIsRuntimeProofTest = false
        sessionPlannedDuration = 0
        LocalSessionRecord.clear()

        // Stop enforcement
        blockEnforcementManager.stopEnforcement()

        // Trigger post-session protection if enabled
        regretManager.startPostSessionProtection()

        // Show the calm session record after normal sessions.
        if shouldOfferSessionReview() {
            showingSessionReview = true
        }
    }

    private func presentSessionReviewIfNeeded(for session: FocusSession) {
        guard shouldOfferSessionReview(for: session) else { return }

        guard !sessionIdsPromptedForReview.contains(session.id) else { return }

        sessionIdsPromptedForReview.insert(session.id)
        sessionForReview = session
        showingSessionReview = true
    }

    // MARK: - Status Pills

    private var statusPills: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            statusPill(
                count: websiteSyncManager.blockedWebsites.count,
                label: "sites"
            ) {
                Image(systemName: ReFocusIconography.Website.policy)
                    .font(.system(size: 12))
                    .foregroundStyle(DesignSystem.Colors.accent)
            }

            #if os(iOS)
            statusPill(
                count: blockEnforcementManager.localAppSelection.appCount,
                label: "apps"
            ) {
                Image(systemName: ReFocusIconography.Setup.localApps)
                    .font(.system(size: 12))
                    .foregroundStyle(DesignSystem.Colors.accent)
            }
            #endif
        }
    }

    private func statusPill<Icon: View>(
        count: Int,
        label: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            icon()

            Text("\(count)")
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, DesignSystem.Spacing.xs)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private func statusPill(icon: String, count: Int, label: String) -> some View {
        statusPill(count: count, label: label) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(DesignSystem.Colors.accent)
        }
    }
}

private struct ReFocusFocusGlyph: View {
    enum Kind {
        case focusWindow
        case apps
        case websites
        case sync
        case duration
        case schedule
        case blocklist
        case commitment
        case setup
        case ready
        case repair
    }

    let kind: Kind
    let color: Color
    var size: CGFloat = 28

    var body: some View {
        Image(systemName: symbolName)
            .font(.system(size: size * 0.54, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    private var symbolName: String {
        switch kind {
        case .focusWindow:
            return "timer"
        case .apps:
            return ReFocusIconography.Setup.localApps
        case .websites:
            return ReFocusIconography.Website.policy
        case .sync:
            return ReFocusIconography.Website.policy
        case .duration:
            return "timer"
        case .schedule:
            return "calendar"
        case .blocklist:
            return "lock"
        case .commitment:
            return "lock.fill"
        case .setup:
            return "plus"
        case .ready:
            return "checkmark"
        case .repair:
            return "exclamationmark"
        }
    }
}

private struct SessionPreflightRow: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String
    let status: SessionPreflightStatus
    let actionTitle: String?
    let action: (() -> Void)?
}

private enum SessionPreflightStatus: Equatable {
    case ready
    case pending
    case setup
    case attention

    var label: String {
        switch self {
        case .ready:
            return "Set"
        case .pending:
            return "Saving"
        case .setup:
            return "Next"
        case .attention:
            return "Check"
        }
    }

    var color: Color {
        switch self {
        case .ready:
            return DesignSystem.Colors.success
        case .pending:
            return DesignSystem.Colors.info
        case .setup:
            return DesignSystem.Colors.brand
        case .attention:
            return DesignSystem.Colors.warning
        }
    }
}

// MARK: - Empty Protection Start Sheet

struct EmptyProtectionStartSheet: View {
    let onSetBlockers: () -> Void
    let onStartWithoutBlocking: () -> Void
    let onCancel: () -> Void

    var body: some View {
        #if os(iOS)
        sheetContent
            .presentationDetents([.height(352)])
            .presentationDragIndicator(.visible)
            .presentationBackground(DesignSystem.Colors.backgroundElevated)
        #else
        sheetContent
            .frame(width: 420)
            .background(DesignSystem.Colors.backgroundElevated)
        #endif
    }

    private var sheetContent: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    Text("Nothing will block yet")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Start a timer, or choose sites and apps first.")
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Button("Not now", action: onCancel)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .buttonStyle(.plain)
            }

            VStack(spacing: DesignSystem.Spacing.sm) {
                Button("Choose what to block", action: onSetBlockers)
                    .buttonStyle(.primary)

                Button("Timer only", action: onStartWithoutBlocking)
                    .buttonStyle(.secondary)
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .background(DesignSystem.Colors.backgroundElevated)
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
                    .frame(maxWidth: 620, alignment: .center)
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
                        onSave(editedMode)
                        dismiss()
                    }
                }
            }
            .familyActivityPicker(isPresented: $showingAppPicker, selection: Binding(
                get: { editedMode.appSelection ?? FamilyActivitySelection() },
                set: { editedMode.setAppSelection($0) }
            ))
            .tint(modeColor)
        }
        .presentationDetents([.large])
    }

    private var policySummary: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 6) {
                Text(editedMode.name)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)

                Text(editedMode.isStrictMode ? "Hard mode is on." : "Choose apps and sites.")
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
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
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
                showingAppPicker = true
            } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
                    appPolicyLeadingIcon

                    VStack(alignment: .leading, spacing: 3) {
                        Text(localScreenTimeTargetCount > 0 ? "Change apps" : "Choose apps")
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(localScreenTimeTargetCount > 0 ? "\(localScreenTimeTargetCount) selected. Deselect below." : "Only iPhone.")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
                .padding(DesignSystem.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                        .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(localScreenTimeTargetCount > 0 ? "Change \(localScreenTimeTargetCount) selected blockers. Deselect items below." : "Choose apps for this routine")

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
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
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
                .scaleEffect(0.94)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else if let token = categoryTokens.first {
            Label(token)
                .labelStyle(.iconOnly)
                .scaleEffect(0.94)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else if let token = appSelection.webDomainTokens.first {
            Label(token)
                .labelStyle(.iconOnly)
                .scaleEffect(0.94)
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
                detail: "Mac and iPhone."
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
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var appTokenRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                ForEach(Array(appTokens.prefix(12).enumerated()), id: \.offset) { _, token in
                    Label(token)
                        .labelStyle(.iconOnly)
                        .scaleEffect(0.92)
                        .frame(width: 46, height: 46)
                }

                ForEach(Array(categoryTokens.prefix(6).enumerated()), id: \.offset) { _, token in
                    Label(token)
                        .labelStyle(.iconOnly)
                        .scaleEffect(0.92)
                        .frame(width: 46, height: 46)
                }

                if localScreenTimeTargetCount > 18 {
                    Text("+\(localScreenTimeTargetCount - 18)")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .padding(.horizontal, 4)
                        .frame(height: 46)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .padding(.vertical, 1)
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
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(canAddWebsite ? modeColor.opacity(0.35) : DesignSystem.Colors.border, lineWidth: 1)
        }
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
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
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
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .overlay {
            Capsule()
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private func emptyPolicyRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .frame(width: 40, height: 40)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.72))
        }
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
                            .fill(DesignSystem.Colors.backgroundElevated)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(domain)")
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.64))
        }
    }

    private func addWebsite() {
        let domain = newWebsite.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")

        if !domain.isEmpty && !editedMode.websiteDomains.contains(domain) {
            editedMode.websiteDomains.append(domain)
            newWebsite = ""
        }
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
        editedMode.websiteDomains.removeAll { $0 == domain }
    }
}
#endif

// MARK: - Blocking Preview View (Single Line, Tappable)

#if os(iOS)
struct BlockingPreviewView: View {
    let websites: [String]
    let appTokens: [ApplicationToken]
    let categoryTokens: [ActivityCategoryToken]
    var stateLabel: String = "Edit"
    var onTapApps: (() -> Void)? = nil
    var onTapSites: (() -> Void)? = nil
    var animateTrigger: UUID? = nil

    @State private var visibleCount: Int = 0
    @State private var iconScale: CGFloat = 1.0

    private var totalApps: Int {
        appTokens.count + categoryTokens.count
    }

    private var totalTargets: Int {
        totalApps + websites.count
    }

    private var actionLabel: String {
        totalTargets == 0 ? "Add" : stateLabel
    }

    private var summaryText: String {
        switch (totalApps, websites.count) {
        case (0, 0):
            return "Add apps or sites."
        case (0, let siteCount):
            return "\(siteCount) site\(siteCount == 1 ? "" : "s")"
        case (let appCount, 0):
            return "\(appCount) app\(appCount == 1 ? "" : "s")"
        case (let appCount, let siteCount):
            return "\(appCount) app\(appCount == 1 ? "" : "s"), \(siteCount) site\(siteCount == 1 ? "" : "s")"
        }
    }

    private let iconSize: CGFloat = 28
    var body: some View {
        Button(action: openPrimaryEditor) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                previewIconStack
                    .frame(width: 74, height: 34, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text("What blocks")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(summaryText)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(actionLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(totalTargets == 0 ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("What blocks. \(summaryText). \(actionLabel).")
        .onAppear {
            runRevealAnimation()
        }
        .onChange(of: animateTrigger) { _, _ in
            runRevealAnimation()
        }
    }

    private var previewIconStack: some View {
        Group {
            if totalTargets == 0 {
                ReFocusTargetSummaryMark(
                    kind: .blocklist,
                    count: totalTargets,
                    size: iconSize,
                    tint: DesignSystem.Colors.textTertiary
                )
            } else {
                HStack(spacing: 8) {
                    if let token = appTokens.first {
                        targetTokenIcon {
                            Label(token)
                                .labelStyle(.iconOnly)
                        }
                    } else if let token = categoryTokens.first {
                        targetTokenIcon {
                            Label(token)
                                .labelStyle(.iconOnly)
                        }
                    }

                    if let domain = websites.first {
                        WebsiteFavicon(domain: domain, size: iconSize, style: .bare)
                    }

                    previewOverflowBadge(
                        count: max(0, totalTargets - visibleTargetIconCount),
                        size: iconSize
                    )
                }
                .frame(height: iconSize)
                .accessibilityHidden(true)
            }
        }
        .scaleEffect(visibleCount > 0 ? iconScale : 0.94)
        .opacity(visibleCount > 0 || totalTargets == 0 ? 1 : 0.72)
    }

    private var visibleTargetIconCount: Int {
        let localAppIconCount = totalApps > 0 ? 1 : 0
        let websiteIconCount = websites.isEmpty ? 0 : 1
        return localAppIconCount + websiteIconCount
    }

    private func targetTokenIcon<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .labelStyle(.iconOnly)
            .scaleEffect(0.96)
            .frame(width: iconSize, height: iconSize)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func previewOverflowBadge(count: Int, size: CGFloat) -> some View {
        if count > 0 {
            Text("+\(count)")
                .font(.system(size: max(8, size * 0.24), weight: .semibold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 3)
                .frame(height: size)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func openPrimaryEditor() {
        if totalApps > 0 {
            onTapApps?()
            return
        }

        if !websites.isEmpty {
            onTapSites?()
            return
        }

        if let onTapApps {
            onTapApps()
        } else {
            onTapSites?()
        }
    }

    private func runRevealAnimation() {
        // Reset
        visibleCount = 0
        iconScale = 0.9

        let maxIcons = max(min(3, totalApps), min(3, websites.count), 1)

        // Smooth fade-in with slight stagger
        for i in 0...maxIcons {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.06) {
                withAnimation(.easeOut(duration: 0.25)) {
                    visibleCount = i + 1
                    iconScale = 1.0
                }
            }
        }
    }
}
#else
struct BlockingPreviewView: View {
    let websites: [String]
    var stateLabel: String = "Edit"
    var onTapSites: (() -> Void)? = nil

    private var blockedApps: [BlockedMacApp] {
        MacAppBlocker.shared.blockedApps
    }

    private var appCount: Int {
        blockedApps.count
    }

    private var totalTargets: Int {
        appCount + websites.count
    }

    private var actionLabel: String {
        totalTargets == 0 ? "Add" : stateLabel
    }

    private var summaryText: String {
        switch (appCount, websites.count) {
        case (0, 0):
            return "Add apps or sites."
        case (0, let siteCount):
            return "\(siteCount) site\(siteCount == 1 ? "" : "s")"
        case (let appCount, 0):
            return "\(appCount) app\(appCount == 1 ? "" : "s")"
        case (let appCount, let siteCount):
            return "\(appCount) app\(appCount == 1 ? "" : "s"), \(siteCount) site\(siteCount == 1 ? "" : "s")"
        }
    }

    private let iconSize: CGFloat = 28

    var body: some View {
        Button {
            onTapSites?()
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                previewIconStack
                    .frame(width: 74, height: 34, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text("What blocks")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(summaryText)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(actionLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(totalTargets == 0 ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("What blocks. \(summaryText). \(actionLabel).")
    }

    private var previewIconStack: some View {
        Group {
            if totalTargets == 0 {
                ReFocusTargetSummaryMark(
                    kind: .blocklist,
                    count: totalTargets,
                    size: iconSize,
                    tint: DesignSystem.Colors.textTertiary
                )
            } else {
                HStack(spacing: 8) {
                    if let app = blockedApps.first {
                        MacAppIcon(app: app, size: iconSize, cornerRadius: max(6, iconSize * 0.22))
                    }

                    if let domain = websites.first {
                        WebsiteFavicon(domain: domain, size: iconSize, style: .bare)
                    }

                    previewOverflowBadge(
                        count: max(0, totalTargets - visibleTargetIconCount),
                        size: iconSize
                    )
                }
                .frame(height: iconSize)
                .accessibilityHidden(true)
            }
        }
    }

    private var visibleTargetIconCount: Int {
        let appIconCount = blockedApps.isEmpty ? 0 : 1
        let websiteIconCount = websites.isEmpty ? 0 : 1
        return appIconCount + websiteIconCount
    }

    @ViewBuilder
    private func previewOverflowBadge(count: Int, size: CGFloat) -> some View {
        if count > 0 {
            Text("+\(count)")
                .font(.system(size: max(8, size * 0.24), weight: .semibold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 3)
                .frame(height: size)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}
#endif

// MARK: - Mode Chip

struct ModeChip: View {
    let mode: FocusMode
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button {
            onTap()
        } label: {
            HStack(spacing: DesignSystem.Spacing.xs) {
                Image(systemName: mode.icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary)

                Text(mode.displayName)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)

                if mode.isStrictMode {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background {
                Capsule()
                    .fill(isSelected ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                Capsule()
                    .strokeBorder(isSelected ? DesignSystem.Colors.accent.opacity(0.34) : DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Schedule Pill View

    struct SchedulePillView: View {
        let schedule: FocusSchedule
        let isSelected: Bool
        let isActive: Bool
        let onTap: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            // Main pill - tappable to select
            Button {
                onTap()
            } label: {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    if isActive {
                        Circle()
                            .fill(DesignSystem.Colors.accent)
                            .frame(width: 6, height: 6)
                            .modifier(PulsingModifier())
                    } else {
                        Circle()
                            .fill(DesignSystem.Colors.textMuted)
                            .frame(width: 6, height: 6)
                    }

                    Text(schedule.name)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)

                    if schedule.isStrictMode {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.md)
                .frame(height: 38)
            }
            .buttonStyle(.plain)
        }
        .background {
            Capsule()
                .fill(isSelected ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            Capsule()
                .strokeBorder(isSelected ? DesignSystem.Colors.accent.opacity(0.34) : DesignSystem.Colors.border, lineWidth: 1)
        }
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

// MARK: - Pulsing Animation Modifier

struct PulsingModifier: ViewModifier {
    @State private var isPulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPulsing ? 1.2 : 1.0)
            .opacity(isPulsing ? 0.7 : 1.0)
            .animation(
                reduceMotion
                    ? nil
                    : .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                value: isPulsing
            )
            .onAppear {
                // Respect Reduce Motion: hold the resting state instead of an
                // infinite pulse when the user has asked the system to limit motion.
                isPulsing = !reduceMotion
            }
    }
}

#Preview {
    @Previewable @State var viewMode = "Timer"
    FocusSessionView(viewModeBinding: $viewMode)
        .environmentObject(SupabaseManager.shared)
        .environmentObject(TimerSyncManager.shared)
        .environmentObject(WebsiteSyncManager.shared)
        .environmentObject(BlockEnforcementManager.shared)
}
