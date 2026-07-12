import SwiftUI

#if os(macOS)
struct MacFocusView: View {
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var timerSyncManager: TimerSyncManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @ObservedObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    @ObservedObject private var modeManager = FocusModeManager.shared
    @ObservedObject private var sessionSyncManager = FocusSessionSyncManager.shared
    @StateObject private var scheduleManager = ScheduleManager.shared
    @StateObject private var localPreferences = LocalPreferencesManager.shared
    @StateObject private var hardModeManager = HardModeManager.shared
    private let statsManager = StatsManager.shared

    // View mode binding to sync with parent
    @Binding var viewModeString: String
    private var viewMode: ViewMode {
        ViewMode(rawValue: viewModeString) ?? .timer
    }

    init(viewModeBinding: Binding<String>) {
        self._viewModeString = viewModeBinding
    }

    @State private var selectedDuration: TimeInterval = 25 * 60
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var showingModesPicker = false
    @State private var showingScheduleList = false
    @State private var showingSmartSchedulingOnOpen = false
    @State private var showingEndDelay = false
    @State private var showingEndScheduleConfirmation = false
    @State private var showingEndScheduleDelay = false
    @State private var showingEmptyProtectionWarning = false
    @State private var isLoading = false
    @State private var isTurningOnMacBlocking = false
    @State private var showingStrictConfirmation = false
    @State private var pendingRuntimeProofTestStart = false
    @State private var sessionIsRuntimeProofTest = false

    private let runtimeProofTestDuration: TimeInterval = 60
    private let runtimeProofTestModeName = "Runtime Proof Test"

    enum ViewMode: String, CaseIterable {
        case timer = "Timer"
        case schedule = "Schedule"
    }

    // Local timer
    @State private var localTimerActive = false
    @State private var localTimerStart: Date?
    @State private var localTimerEnd: Date?
    @State private var localTimerRemaining: TimeInterval = 0
    @State private var localTimerTask: Task<Void, Never>?
    @State private var sessionIsStrict = false
    @State private var sessionPlannedDuration: TimeInterval = 0

    // Schedule selection
    @State private var selectedScheduleId: UUID?

    // Session review
    @State private var showingSessionReview = false
    @State private var sessionForReview: FocusSession?
    @State private var sessionIdsPromptedForReview: Set<UUID> = []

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

    private struct MacSetupAttention {
        let title: String
        let detail: String
        let icon: String
        let actionTitle: String
        let action: () -> Void
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()
                .allowsHitTesting(false)

            macFocusBackdrop
                .ignoresSafeArea()
                .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    macFocusHeader

                    if !isTimerActive && !scheduleManager.isScheduleActive && !scheduleManager.isOnBreak {
                        viewModeToggle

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

                    macDashboardColumns
                }
                .padding(.horizontal, DesignSystem.Spacing.xl)
                .padding(.top, DesignSystem.Spacing.xl)
                .padding(.bottom, DesignSystem.Spacing.xl + 28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(DesignSystem.Colors.accent)
        .animation(.easeInOut(duration: 0.3), value: viewMode)
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
        .sheet(isPresented: $showingScheduleList, onDismiss: {
            showingSmartSchedulingOnOpen = false
        }) {
            ScheduleListView(initiallyShowingSmartScheduling: showingSmartSchedulingOnOpen)
                .frame(minWidth: 500, minHeight: 600)
        }
        .sheet(isPresented: $showingModesPicker) {
            NavigationStack {
                FocusModesView()
            }
            .frame(minWidth: 500, minHeight: 600)
        }
        .sheet(isPresented: $showingEmptyProtectionWarning, onDismiss: cancelEmptyProtectionStart) {
            EmptyProtectionStartSheet(
                onSetBlockers: openEmptyProtectionBlockerSetup,
                onStartWithoutBlocking: startWithoutProtection,
                onCancel: cancelEmptyProtectionStart
            )
        }
        .confirmationDialog(
            "Start with Session Lock?",
            isPresented: $showingStrictConfirmation,
            titleVisibility: .visible
        ) {
            Button("Lock Session") {
                performStartSession(isStrict: true)
            }
            Button("Start Without Lock") {
                performStartSession(isStrict: false)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Session Lock prevents ending the session early. You won't be able to stop until the timer completes.")
        }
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
        .sheet(isPresented: $showingEndScheduleDelay) {
            EndSessionDelayView(
                onConfirm: {
                    showingEndScheduleDelay = false
                    scheduleManager.endScheduleEarly()
                },
                onCancel: {
                    showingEndScheduleDelay = false
                },
                modeColor: scheduleAccentColor
            )
            .frame(minWidth: 400, minHeight: 500)
        }
        .sheet(item: Binding(
            get: { scheduleManager.endedSchedule },
            set: { _ in scheduleManager.clearEndedSchedule() }
        )) { endedSchedule in
            ScheduleEndedView(
                schedule: endedSchedule,
                onResume: {
                    scheduleManager.resumeSchedule()
                },
                onTakeBreak: { duration in
                    // Start break mode - schedule will auto-resume when break ends
                    scheduleManager.startBreak(duration: duration, for: endedSchedule)
                    scheduleManager.clearEndedSchedule()
                },
                onDismiss: {
                    scheduleManager.clearEndedSchedule()
                }
            )
            .frame(minWidth: 450, minHeight: 400)
        }
        .sheet(isPresented: $showingSessionReview) {
            SessionReviewView(session: sessionForReview, modeColor: modeColor)
                .frame(minWidth: 400, minHeight: 500)
        }
        .onReceive(timerSyncManager.$lastFinalizedSession) { session in
            guard let session else { return }
            presentSessionReviewIfNeeded(for: session)
        }
        .sheet(isPresented: $showingEmergencyExit, onDismiss: clearEmergencyExitPreview) {
            EmergencyExitView(
                sessionId: currentSessionId,
                focusedTime: previewEmergencyExitFocusedTime ?? focusedTimeForEmergencyExit,
                remainingTime: previewEmergencyExitRemainingTime ?? localTimerRemaining,
                onConfirmExit: {
                    showingEmergencyExit = false
                    clearEmergencyExitPreview()
                    if localTimerActive {
                        stopLocalTimer()
                    }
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
        case "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker":
            viewModeString = ViewMode.timer.rawValue
            showingModesPicker = true
        case "new-mode", "add-mode", "mode-editor", "focus-mode-editor":
            viewModeString = ViewMode.timer.rawValue
            showingModesPicker = true
        case "schedule", "schedules", "schedule-list", "schedule-manager":
            viewModeString = ViewMode.schedule.rawValue
            showingScheduleList = true
        case "smart-scheduling", "smart-schedule", "schedule-insights":
            viewModeString = ViewMode.schedule.rawValue
            showingSmartSchedulingOnOpen = true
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

    // MARK: - Premium Desktop Console

    private var macDashboardColumns: some View {
        return VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            macHeroPanel

            if hasMacControlRailContent {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    macControlRail
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
        }
        .frame(maxWidth: 1040, alignment: .topLeading)
    }

    private var macFocusHeader: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.lg) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Focus")
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(macFocusHeaderSubtitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            Spacer()
        }
    }

    private var macFocusHeaderSubtitle: String {
        if macWebsiteBlockingNeedsSetupForActiveSites { return "Sites selected." }
        if hasTimerProtectionTargets { return "Blocks selected." }
        return "Choose what to block."
    }

    private var macSyncStatusButton: some View {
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
                Image(systemName: syncStatusIcon)
                    .font(.system(size: 12, weight: .semibold))

                Text(syncStatusTitle)
                    .font(DesignSystem.Typography.captionMedium)
            }
            .foregroundStyle(syncStatusDisplayColor)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 9)
            .background {
                Capsule()
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                Capsule()
                    .strokeBorder(syncStatusDisplayColor.opacity(0.22), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mac and iPhone: \(syncStatusTitle). Open help.")
    }

    private var blockTogetherStatusStrip: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            ReFocusLinkMark(size: 28, tone: .idle, kind: .devices)
                .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text("Blocking on Mac")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Mac: \(blockTogetherSitesStatus). iPhone: \(blockTogetherPhoneStatus).")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                openBlockTogetherNextAction()
            } label: {
                Text(blockTogetherPrimaryActionTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 13)
                    .frame(height: 30)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 10)
        .frame(maxWidth: 880, alignment: .leading)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            Capsule()
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func blockTogetherCompactRow(title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.brand)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(detail)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 10)
        .frame(height: 42)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func blockTogetherStatusPill(
        title: String,
        value: String,
        icon: String,
        tint: Color
    ) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)

            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            Text(value)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            Capsule()
                .strokeBorder(tint.opacity(0.2), lineWidth: 1)
        }
    }

    private var blockTogetherCard: some View {
        ReFocusTogetherSetupCard(
            title: "Saved sites",
            subtitle: "Saved sites on Mac and iPhone.",
            steps: macTogetherSetupSteps,
            primaryTitle: blockTogetherPrimaryActionTitle,
            primaryIcon: blockTogetherPrimaryActionIcon,
            footnote: "App blocking stays on Mac.",
            maxWidth: 880,
            primaryAction: openBlockTogetherNextAction
        )
    }

    private var macTogetherSetupSteps: [ReFocusTogetherSetupStep] {
        [
            ReFocusTogetherSetupStep(
                title: "Saved sites",
                detail: blockTogetherSitesDetail,
                status: blockTogetherSitesStatus,
                icon: ReFocusIconography.Website.policy,
                websiteDomains: websiteSyncManager.domains.sorted(),
                color: websiteSyncManager.blockedWebsites.isEmpty ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.brand,
                action: {
                    blockingEditorTab = .websites
                    showingBlockingEditor = true
                }
            ),
            ReFocusTogetherSetupStep(
                title: blockTogetherMacTitle,
                detail: blockTogetherMacAppsDetail,
                status: blockTogetherMacStatus,
                icon: blockTogetherMacIcon,
                color: networkManager.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning,
                action: networkManager.isEnabled ? refreshMacWebsiteProtectionStatus : { requestMacWebsiteBlockingSetup() }
            ),
            ReFocusTogetherSetupStep(
                title: "iPhone",
                detail: deviceRegistry.hasRecentWebsitePolicyMatch ? "Saved on Mac and iPhone." : "Open ReFocus on iPhone.",
                status: blockTogetherPhoneStatus,
                icon: ReFocusIconography.Website.iosPolicy,
                color: deviceRegistry.hasRecentWebsitePolicyMatch ? DesignSystem.Colors.success : DesignSystem.Colors.brand,
                action: {
                    if !premiumManager.isPremium {
                        showingPaywall = true
                    } else if !supabaseManager.isAuthenticated {
                        showingSyncSignIn = true
                    } else {
                        openProtectionDiagnostics()
                    }
                }
            )
        ]
    }

    private func blockTogetherStep(
        title: String,
        detail: String,
        status: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.brand)
                    .frame(width: 30, height: 30)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(DesignSystem.Colors.brand.opacity(0.10))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(detail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text(status)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.brand)
                    .lineLimit(1)
            }
            .padding(DesignSystem.Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
    }

    private var blockTogetherSitesDetail: String {
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites for Focus." }
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Chrome still opens." }
        if !networkManager.isEnabled { return "Turn on Mac to block sites." }
        if !premiumManager.isPremium { return "Saved on Mac. See plan for iPhone." }
        if !supabaseManager.isAuthenticated { return "Sign in to use on iPhone." }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Saved on Mac. Retry for iPhone." }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return "Saving sites." }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Open ReFocus on iPhone." }
        if deviceRegistry.hasRecentWebsitePolicyMatch { return "Saved sites on Mac and iPhone." }
        return "Open ReFocus on iPhone."
    }

    private var blockTogetherSitesStatus: String {
        websiteSyncManager.blockedWebsites.isEmpty ? "Add" : "Saved"
    }

    private var blockTogetherMacTitle: String {
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Set up Mac" }
        return networkManager.isEnabled ? "Mac is on" : "Turn on Mac"
    }

    private var blockTogetherMacAppsDetail: String {
        if networkManager.isEnabled {
            return "Saved sites block during Focus."
        }

        if macBlockingNeedsSignedBuild {
            return "Chrome still opens."
        }

        return "Turn on Mac to block sites."
    }

    private var blockTogetherMacIcon: String {
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }
        return networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : ReFocusIconography.Website.networkSetup
    }

    private var blockTogetherMacStatus: String {
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Set up" }
        return networkManager.isEnabled ? "On" : "Off"
    }

    private var blockTogetherPhoneStatus: String {
        if deviceRegistry.hasRecentWebsitePolicyMatch { return "Saved" }
        if deviceRegistry.hasRecentlySeenOtherDevice { return "Open" }
        return "Open"
    }

    private var blockTogetherPrimaryActionTitle: String {
        if !premiumManager.isPremium { return "See plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Set up Mac" }
        if !networkManager.isEnabled { return "Turn on Mac" }
        return viewMode == .schedule ? "Review Schedule" : "Start Focus"
    }

    private var blockTogetherPrimaryActionIcon: String {
        if !premiumManager.isPremium { return ReFocusIconography.Website.devicePair }
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if websiteSyncManager.blockedWebsites.isEmpty { return ReFocusIconography.Website.addDomain }
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }
        if !networkManager.isEnabled { return ReFocusIconography.Website.networkSetup }
        return ReFocusIconography.Website.focusStart
    }

    private func openBlockTogetherNextAction() {
        if !premiumManager.isPremium {
            showingPaywall = true
        } else if !supabaseManager.isAuthenticated {
            showingSyncSignIn = true
        } else if websiteSyncManager.blockedWebsites.isEmpty {
            blockingEditorTab = .websites
            showingBlockingEditor = true
        } else if !networkManager.isEnabled {
            requestMacWebsiteBlockingSetup()
        } else if viewMode == .schedule {
            showingScheduleList = true
        } else {
            startFocusSession()
        }
    }

    private func openMacWebsiteProtectionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func refreshMacWebsiteProtectionStatus() {
        Task {
            await networkManager.loadFilterConfiguration()
        }
    }

    private func openProtectionDiagnostics() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.screen: "protection-diagnostics"
            ]
        )
    }

    private var macHeroPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.xl) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    macHeroTitleRow

                    VStack(alignment: .leading, spacing: 6) {
                        Text(macHeroTimeString)
                            .font(.system(size: 68, weight: .light, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.62)

                        Text(macHeroStateTitle)
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundStyle(isTimerActive ? DesignSystem.Colors.info : DesignSystem.Colors.textPrimary)

                        Text(macHeroStateDetail)
                            .font(DesignSystem.Typography.callout)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    macProgressBar
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    macHeroAction
                        .frame(maxWidth: 260, alignment: .center)

                    if shouldShowMacHeroSyncSummary {
                        macHeroSyncSummary
                    }
                }
                .frame(width: 270, alignment: .center)
            }

            macMetricStrip
        }
        .padding(DesignSystem.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(
                    LinearGradient(
                        colors: [
                            DesignSystem.Colors.backgroundCard.opacity(0.94),
                            DesignSystem.Colors.backgroundSubtle.opacity(0.98)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 0.8)
        }
    }

    private var macHeroSyncSummary: some View {
        Button {
            openMacHeroSummaryAction()
        } label: {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: macHeroSyncSummaryIcon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(syncStatusDisplayColor)
                    .frame(width: 18)

                VStack(alignment: .leading, spacing: 2) {
                    Text(macHeroSyncSummaryTitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(macHeroSyncSummaryDetail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(macHeroSyncSummaryActionTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.72))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(macHeroSyncSummaryTitle). \(macHeroSyncSummaryDetail). \(macHeroSyncSummaryActionTitle).")
    }

    private var shouldShowMacHeroSyncSummary: Bool {
        !macWebsiteBlockingNeedsSetupForActiveSites
    }

    private func openMacHeroSummaryAction() {
        if macWebsiteBlockingNeedsSetupForActiveSites {
            requestMacWebsiteBlockingSetup(startFocusAfterSetup: false)
        } else {
            openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites)
        }
    }

    private var macHeroTitleRow: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            if viewMode == .timer {
                macHeroBlockIcon
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(heroTitle)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)

                Text(heroSubtitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
            }
            .layoutPriority(1)

            Spacer()

            if viewMode == .timer && !isTimerActive {
                Button {
                    selectedDuration = cycleDuration(after: selectedDuration)
                } label: {
                    HStack(spacing: 6) {
                        Text(shortDuration(selectedDuration))
                            .font(DesignSystem.Typography.captionMedium)
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .semibold))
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
        }
    }

    @ViewBuilder
    private var macHeroBlockIcon: some View {
        let apps = MacAppBlocker.shared.blockedApps
        let websites = activeBlockListWebsiteDomains

        if apps.isEmpty && websites.isEmpty {
            ReFocusSharedListObject(size: 52, tone: macSharedListTone)
        } else {
            macBlockListIconStack(apps: apps, websites: websites)
                .frame(width: 76, height: 44, alignment: .leading)
                .accessibilityHidden(true)
        }
    }

    private var macProgressBar: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            HStack {
                Text(macProgressTitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                Spacer()
                Text(macProgressValue)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(DesignSystem.Colors.backgroundElevated)
                    Capsule()
                        .fill(macProgressColor)
                        .frame(width: proxy.size.width * max(0.04, isTimerActive ? currentProgress : 1))
                }
            }
            .frame(height: 8)
        }
    }

    private var macMetricStrip: some View {
        let shouldShowDeviceMetric = premiumManager.isPremium && supabaseManager.isAuthenticated

        return HStack(spacing: DesignSystem.Spacing.xs) {
            macStatusRow(
                title: "Time",
                value: viewMode == .timer ? formatDuration(selectedDuration) : selectedScheduleDurationLabel,
                icon: "clock"
            )

            macStatusRow(
                title: "Blocks",
                value: activeBlockedTargetLabel,
                actionTitle: "Edit",
                action: { openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites) }
            ) {
                macMetricBlockIcon
            }

            if shouldShowDeviceMetric {
                macStatusRow(
                    title: syncMetricTitle,
                    value: syncStatusTitle,
                    icon: syncStatusIcon,
                    tint: syncStatusDisplayColor,
                    actionTitle: syncStatusActionTitle,
                    action: openProtectionDiagnostics
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func macStatusRow(
        title: String,
        value: String,
        icon: String,
        tint: Color = DesignSystem.Colors.textSecondary,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        macStatusRow(
            title: title,
            value: value,
            tint: tint,
            actionTitle: actionTitle,
            action: action
        ) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 18, height: 18)
        }
    }

    private func macStatusRow<Icon: View>(
        title: String,
        value: String,
        tint: Color = DesignSystem.Colors.textSecondary,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            icon()
                .frame(width: 42, height: 22, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)

                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            if let actionTitle, let action {
                Button(actionTitle) {
                    action()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.info)
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.72))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    @ViewBuilder
    private var macMetricBlockIcon: some View {
        ReFocusTargetSummaryMark(
            kind: .blocklist,
            count: activeBlockedAppCount + activeBlockedSiteCount,
            size: 20,
            tint: DesignSystem.Colors.textSecondary
        )
    }

    private var macProtectionPreflightPanel: some View {
        let firstAction = macPreflightRows.first { $0.status != .ready }

        return VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(firstAction?.title ?? "All set")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(firstAction?.detail ?? "All set.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                if let firstAction,
                   let actionTitle = firstAction.actionTitle,
                   let action = firstAction.action {
                    Button(actionTitle) {
                        action()
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .buttonStyle(.plain)
                }
            }

            DisclosureGroup {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    ForEach(macPreflightRows) { row in
                        macPreflightRow(row)
                    }
                }
                .padding(.top, DesignSystem.Spacing.xs)
            } label: {
                Text("Help")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .tint(DesignSystem.Colors.textSecondary)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.82))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Mac Focus. \(firstAction?.detail ?? macPreflightSummary)")
    }

    private func macPreflightRow(_ row: MacProtectionPreflightRow) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            macPreflightRowIcon(row)
                .frame(width: macPreflightRowIconWidth(for: row.icon), height: 28, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(row.title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(row.status.label)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                }

                Text(row.detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            if let actionTitle = row.actionTitle, let action = row.action {
                Button(actionTitle) {
                    action()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 7)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard.opacity(0.52))
        }
    }

    @ViewBuilder
    private func macPreflightRowIcon(_ row: MacProtectionPreflightRow) -> some View {
        switch row.icon {
        case .system(let name):
            Image(systemName: name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(row.status == .attention ? DesignSystem.Colors.warning : DesignSystem.Colors.textSecondary)
                .frame(width: 28, height: 28)

        case .blockList:
            macPreflightBlockListIconStack()

        case .apps:
            MacAppIconStack(
                apps: MacAppBlocker.shared.blockedApps,
                maxVisible: 2,
                size: 24,
                spacing: -7,
                cornerRadius: 6
            )

        case .websites:
            WebsiteFaviconStack(
                domains: activeSessionWebsiteDomains,
                maxVisible: 2,
                size: 24,
                spacing: -7,
                style: .compact
            )
        }
    }

    private func macPreflightRowIconWidth(for icon: MacProtectionPreflightIcon) -> CGFloat {
        icon.usesTargetIdentity ? 48 : 28
    }

    @ViewBuilder
    private func macPreflightBlockListIconStack() -> some View {
        let apps = MacAppBlocker.shared.blockedApps
        let websites = activeSessionWebsiteDomains

        HStack(spacing: -7) {
            if !apps.isEmpty {
                MacAppIconStack(
                    apps: apps,
                    maxVisible: websites.isEmpty ? 2 : 1,
                    size: 24,
                    spacing: -7,
                    cornerRadius: 6
                )
            }

            if !websites.isEmpty {
                WebsiteFaviconStack(
                    domains: websites,
                    maxVisible: apps.isEmpty ? 2 : 1,
                    size: 24,
                    spacing: -7,
                    style: .compact
                )
            }

            if apps.isEmpty && websites.isEmpty {
                ReFocusTargetMark(kind: .blocklist, size: 24, tint: DesignSystem.Colors.textTertiary)
            }
        }
        .accessibilityHidden(true)
    }

    private var macPreflightRows: [MacProtectionPreflightRow] {
        [
            macTargetPreflightRow,
            macAppPermissionPreflightRow,
            macWebsiteFilterPreflightRow,
            macDeviceSyncPreflightRow,
            macCommitmentPreflightRow
        ]
    }

    private var macTargetSummary: String {
        let appCount = activeBlockedAppCount
        let websiteCount = activeSessionWebsiteDomains.count

        if appCount > 0 && websiteCount > 0 {
            return "\(appCount) Mac app\(appCount == 1 ? "" : "s") and \(websiteCount) website\(websiteCount == 1 ? "" : "s") selected."
        }

        if appCount > 0 {
            return "\(appCount) Mac app\(appCount == 1 ? "" : "s") selected."
        }

        return "\(websiteCount) website\(websiteCount == 1 ? "" : "s") selected."
    }

    private var macTargetPreflightRow: MacProtectionPreflightRow {
        if hasTimerProtectionTargets {
            return MacProtectionPreflightRow(
                id: "targets",
                icon: .blockList,
                title: "What blocks",
                detail: macTargetSummary,
                status: .ready,
                actionTitle: "Edit",
                action: { openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites) }
            )
        }

        return MacProtectionPreflightRow(
            id: "targets",
            icon: "shield.slash",
            title: "Choose what to block",
            detail: "Choose what to block first.",
            status: .attention,
            actionTitle: "Choose",
            action: { openMacBlockingEditor(tab: .apps) }
        )
    }

    private var macAppPermissionPreflightRow: MacProtectionPreflightRow {
        guard activeBlockedAppCount > 0 else {
            return MacProtectionPreflightRow(
                id: "apps",
                icon: ReFocusIconography.Setup.localApps,
                title: "Apps",
                detail: activeSessionWebsiteDomains.isEmpty ? "Choose what to block first." : "Websites only.",
                status: activeSessionWebsiteDomains.isEmpty ? .attention : .ready,
                actionTitle: activeSessionWebsiteDomains.isEmpty ? "Choose" : "Edit",
                action: { openMacBlockingEditor(tab: .apps) }
            )
        }

        if MacAppBlocker.shared.hasAccessibilityPermission {
            return MacProtectionPreflightRow(
                id: "apps",
                icon: .apps,
                title: "Apps",
                detail: "Selected apps close during Focus.",
                status: .ready,
                actionTitle: "Edit",
                action: { openMacBlockingEditor(tab: .apps) }
            )
        }

        return MacProtectionPreflightRow(
            id: "apps",
            icon: .apps,
            title: "Apps",
            detail: "Allow Mac apps once.",
            status: .attention,
            actionTitle: "Grant",
            action: openAccessibilitySetup
        )
    }

    private var macWebsiteFilterPreflightRow: MacProtectionPreflightRow {
        let websiteCount = activeSessionWebsiteDomains.count
        guard websiteCount > 0 else {
            return MacProtectionPreflightRow(
                id: "websites",
                icon: "network",
                title: "Sites",
                detail: activeBlockedAppCount > 0 ? "Apps only." : "Add saved sites.",
                status: activeBlockedAppCount > 0 ? .ready : .attention,
                actionTitle: "Add",
                action: { openMacBlockingEditor(tab: .websites) }
            )
        }

        if websiteSyncManager.hasWebsiteSyncFailure {
            return MacProtectionPreflightRow(
                id: "websites",
                icon: .websites,
                title: "Sites",
                detail: "Saved here. Retry for iPhone.",
                status: .attention,
                actionTitle: "Retry",
                action: retryMacWebsitePolicySync
            )
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return MacProtectionPreflightRow(
                id: "websites",
                icon: .websites,
                title: "Sites",
                detail: "Saving sites.",
                status: .pending,
                actionTitle: "Save now",
                action: retryMacWebsitePolicySync
            )
        }

        if networkManager.isEnabled {
            return MacProtectionPreflightRow(
                id: "websites",
                icon: .websites,
                title: "Sites",
                detail: "\(websiteCount) site\(websiteCount == 1 ? "" : "s") will block during Focus.",
                status: .ready,
                actionTitle: "Edit",
                action: { openMacBlockingEditor(tab: .websites) }
            )
        }

        return MacProtectionPreflightRow(
            id: "websites",
            icon: .websites,
            title: "Sites",
            detail: macBlockingNeedsSignedBuild
                ? "Chrome still opens."
                : "Turn on Mac to block sites.",
            status: .attention,
            actionTitle: macBlockingNeedsSignedBuild
                ? "Set up Mac"
                : (isTurningOnMacBlocking ? "Turning on" : "Turn on Mac"),
            action: { requestMacWebsiteBlockingSetup() }
        )
    }

    private var macDeviceSyncPreflightRow: MacProtectionPreflightRow {
        if !premiumManager.isPremium {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: macWebsiteIdentityIcon(fallback: ReFocusIconography.Premium.deviceSync),
                title: "Sites",
                detail: "Saved sites on iPhone.",
                status: .attention,
                actionTitle: "See plan",
                action: { showingPaywall = true }
            )
        }

        if !supabaseManager.isAuthenticated {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: macWebsiteIdentityIcon(fallback: ReFocusIconography.Premium.accountNeeded),
                title: "Sites",
                detail: "Sign in for saved sites on iPhone.",
                status: .attention,
                actionTitle: "Sign in",
                action: { showingSyncSignIn = true }
            )
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: macWebsiteIdentityIcon(fallback: ReFocusIconography.Website.syncMismatch),
                title: "Sites",
                detail: "Saved here. Retry for iPhone.",
                status: .attention,
                actionTitle: "Retry",
                action: retryMacWebsitePolicySync
            )
        }

        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: macWebsiteIdentityIcon(fallback: ReFocusIconography.Website.syncPending),
                title: "Sites",
                detail: "Saving sites.",
                status: .pending,
                actionTitle: "Check",
                action: openProtectionDiagnostics
            )
        }

        if activeSessionWebsiteDomains.isEmpty {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: ReFocusIconography.Website.syncMatched,
                title: "Sites",
                detail: deviceRegistry.hasRecentlySeenOtherDevice ? "iPhone is set up. Add saved sites for Mac and iPhone." : "Open ReFocus on iPhone.",
                status: deviceRegistry.hasRecentlySeenOtherDevice ? .ready : .attention,
                actionTitle: "Check",
                action: openProtectionDiagnostics
            )
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: .websites,
                title: "Sites",
                detail: "Open ReFocus on iPhone.",
                status: .attention,
                actionTitle: "Update",
                action: openProtectionDiagnostics
            )
        }

        if deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: .websites,
                title: "Sites",
                detail: "Open ReFocus on iPhone.",
                status: .attention,
                actionTitle: "Verify",
                action: openProtectionDiagnostics
            )
        }

        if deviceRegistry.hasRecentWebsitePolicyMatch {
            return MacProtectionPreflightRow(
                id: "sync",
                icon: .websites,
                title: "Sites",
                detail: "Saved on Mac and iPhone.",
                status: .ready,
                actionTitle: "View",
                action: openProtectionDiagnostics
            )
        }

        return MacProtectionPreflightRow(
            id: "sync",
            icon: .websites,
            title: "Sites",
            detail: "Open ReFocus on iPhone.",
            status: .attention,
            actionTitle: "Open",
            action: openProtectionDiagnostics
        )
    }

    private func macWebsiteIdentityIcon(fallback: String) -> MacProtectionPreflightIcon {
        activeSessionWebsiteDomains.isEmpty ? .system(fallback) : .websites
    }

    private var macCommitmentPreflightRow: MacProtectionPreflightRow {
        let modeHasStrictMode = modeManager.selectedMode?.isStrictMode ?? false
        let strictWillApply = modeHasStrictMode || premiumManager.isStrictModeEnabled

        guard strictWillApply else {
            return MacProtectionPreflightRow(
                id: "lock",
                icon: "lock.open",
                title: "Ending early",
                detail: "You can end early after a short confirmation.",
                status: .ready,
                actionTitle: nil,
                action: nil
            )
        }

        if premiumManager.isPremium {
            return MacProtectionPreflightRow(
                id: "lock",
                icon: "lock.fill",
                title: "Ending early",
                detail: "Session Lock will protect this \(formatDuration(selectedDuration)) Mac focus block.",
                status: .ready,
                actionTitle: nil,
                action: nil
            )
        }

        return MacProtectionPreflightRow(
            id: "lock",
            icon: "lock.trianglebadge.exclamationmark",
            title: "Ending early",
            detail: "Session Lock is in the yearly plan.",
            status: .attention,
            actionTitle: "See plan",
            action: { showingPaywall = true }
        )
    }

    private var readyMacPreflightCount: Int {
        macPreflightRows.filter { $0.status == .ready }.count
    }

    private var macPreflightScoreColor: Color {
        readyMacPreflightCount == macPreflightRows.count ? DesignSystem.Colors.success : DesignSystem.Colors.warning
    }

    private var macPreflightSummary: String {
        if readyMacPreflightCount == macPreflightRows.count {
            return "All set."
        }
        return "One step before Focus."
    }

    private func openMacBlockingEditor(tab: BlockingEditorTab) {
        blockingEditorTab = tab
        showingBlockingEditor = true
    }

    private func openEmptyProtectionBlockerSetup() {
        showingEmptyProtectionWarning = false
        blockingEditorTab = .apps
        showingBlockingEditor = true
    }

    private func startWithoutProtection() {
        showingEmptyProtectionWarning = false
        startFocusSession(allowEmptyProtection: true)
    }

    private func cancelEmptyProtectionStart() {
        showingEmptyProtectionWarning = false
    }

    private func openAccessibilitySetup() {
        MacAppBlocker.shared.requestAccessibilityPermission()
        MacAppBlocker.shared.openAccessibilityPreferences()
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

        let didEnable = await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)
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

    private func openNetworkFilterSetup() {
        Task {
            await networkManager.loadFilterConfiguration()
        }

        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func retryMacWebsitePolicySync() {
        Task {
            try? await websiteSyncManager.retryPendingWebsiteMutations()
            _ = try? await syncCoordinator.bootstrapDeviceSync()
            await networkManager.loadFilterConfiguration()
        }
    }

    private var macControlRail: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            if scheduleManager.isOnBreak {
                scheduleBelowRingContent
            } else if viewMode == .timer {
                timerBelowRingContent
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewMode)
        .animation(.easeInOut(duration: 0.2), value: scheduleManager.isOnBreak)
    }

    private var hasMacControlRailContent: Bool {
        if scheduleManager.isOnBreak { return true }
        if viewMode == .timer {
            return isTimerActive || sessionIsStrict
        }
        return false
    }

    @ViewBuilder
    private var macHeroAction: some View {
        if scheduleManager.isOnBreak {
            Button {
                scheduleManager.endBreak()
            } label: {
                Text("Resume Schedule")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background {
                        Capsule()
                            .fill(.white.opacity(0.95))
                    }
            }
            .buttonStyle(.plain)
        } else if viewMode == .timer {
            actionButton
        } else {
            scheduleHeroAction
        }
    }

    private var scheduleHeroAction: some View {
        Button {
            showingScheduleList = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Text(scheduleManager.schedules.isEmpty ? "Create Schedule" : "Manage")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))

                Spacer(minLength: DesignSystem.Spacing.sm)

                Image(systemName: "calendar")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(DesignSystem.Colors.textPrimary)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .frame(height: 44)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
    }

    // Computed property for emergency exit focused time
    private var focusedTimeForEmergencyExit: TimeInterval {
        guard let start = localTimerStart else { return 0 }
        return Date().timeIntervalSince(start)
    }

    // Emergency exit availability status
    private var emergencyExitStatus: EmergencyExitStatus {
        guard sessionIsStrict, let startTime = localTimerStart else {
            return .notAvailable(reason: .requiresPro)
        }
        return hardModeManager.checkEmergencyExitAvailability(
            sessionStartTime: startTime,
            isPremiumUser: premiumManager.isPremium
        )
    }

    // MARK: - Computed Properties

    private var isTimerActive: Bool {
        localTimerActive || (timerSyncManager.timerState?.isActive ?? false)
    }

    private var modeColor: Color {
        if scheduleManager.isOnBreak {
            return DesignSystem.Colors.caution
        }
        return DesignSystem.Colors.brand
    }

    private var scheduleAccentColor: Color {
        DesignSystem.Colors.brand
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

    private var macHeroTimeString: String {
        if viewMode == .schedule {
            if scheduleManager.isOnBreak {
                return formatScheduleRemaining(scheduleManager.breakRemainingTime)
            }
            if scheduleManager.isScheduleActive {
                return formatScheduleRemaining(scheduleManager.liveRemainingTime)
            }
            if selectedSchedule?.id == scheduleManager.findNextEnabledSchedule()?.id,
               let timeUntil = scheduleManager.timeUntilNextSchedule {
                return formatTimeUntilSchedule(timeUntil)
            }
            return selectedScheduleDurationLabel
        }

        return remainingTimeString
    }

    private var macHeroStateTitle: String {
        if viewMode == .schedule {
            if scheduleManager.isOnBreak { return "Break" }
            if scheduleManager.isScheduleActive { return "On now" }
            if selectedSchedule == nil { return "No schedule" }
            return selectedSchedule?.id == scheduleManager.findNextEnabledSchedule()?.id ? "Next" : "Planned"
        }

        if isTimerActive {
            if activeBlockedSiteCount > 0 && !networkManager.isEnabled {
                return activeBlockedAppCount > 0 ? "Apps blocking" : "Timer running"
            }

            return activeBlockedAppCount + activeBlockedSiteCount > 0 ? "Blocking now" : "Timer only"
        }

        if macWebsiteBlockingNeedsSetupForActiveSites { return "Sites selected" }

        return hasTimerProtectionTargets ? "Start Focus" : "Choose what to block"
    }

    private var macHeroStateDetail: String {
        if viewMode == .schedule {
            if scheduleManager.isOnBreak {
                return "The schedule will resume automatically."
            }
            if scheduleManager.isScheduleActive {
                return "Distractions stay blocked until this ends."
            }
            if let schedule = selectedSchedule {
                return "\(schedule.daysDescription), \(schedule.timeRangeDescription)"
            }
            return "Create a recurring focus block."
        }

        if isTimerActive {
            return activeBlockedAppCount + activeBlockedSiteCount > 0
                ? "Blocking \(macHeroProtectionTargetText)."
                : "Timer running. Nothing is blocked."
        }

        if !hasTimerProtectionTargets {
            return "Choose apps or sites."
        }

        if activeBlockedSiteCount > 0 && !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return "Chrome still opens."
            }

            return "Turn on Mac before Focus can block sites."
        }

        if activeBlockedSiteCount > 0 && premiumManager.isPremium && supabaseManager.isAuthenticated {
            return "Saved on Mac and iPhone. Focus is off."
        }

        return "Start Focus anytime."
    }

    private var macHeroProtectionTargetText: String {
        let appText = activeBlockedAppCount == 1 ? "1 app" : "\(activeBlockedAppCount) apps"
        let siteText = activeBlockedSiteCount == 1 ? "a site" : "\(activeBlockedSiteCount) sites"

        if activeBlockedAppCount > 0 && activeBlockedSiteCount > 0 {
            return "\(appText) and \(siteText)"
        }

        if activeBlockedAppCount > 0 {
            return appText
        }

        return siteText
    }

    private var macProgressTitle: String {
        if isTimerActive { return "Session progress" }
        if viewMode == .schedule { return "Schedule window" }
        return "Session plan"
    }

    private var macProgressValue: String {
        if isTimerActive { return "\(Int(currentProgress * 100))%" }
        if viewMode == .schedule { return selectedScheduleTimeRangeLabel }
        return formatDuration(selectedDuration)
    }

    private var macProgressColor: Color {
        if scheduleManager.isOnBreak { return DesignSystem.Colors.caution }
        return DesignSystem.Colors.brand
    }

    private var selectedScheduleDurationLabel: String {
        guard let schedule = selectedSchedule else { return "none" }
        let minutes = max(0, schedule.endTime.totalMinutes - schedule.startTime.totalMinutes)
        return formatDuration(TimeInterval(minutes * 60))
    }

    private var selectedScheduleTimeRangeLabel: String {
        selectedSchedule?.timeRangeDescription ?? "none"
    }

    private var heroIcon: String {
        if scheduleManager.isOnBreak {
            return "cup.and.saucer.fill"
        }
        if viewMode == .schedule {
            return scheduleManager.activeSchedule?.isStrictMode == true ? "lock.fill" : "calendar"
        }
        return modeManager.selectedMode?.icon ?? "timer"
    }

    private var heroTitle: String {
        if scheduleManager.isOnBreak {
            return "Break"
        }
        if viewMode == .schedule {
            if let active = scheduleManager.activeSchedule {
                return active.name
            }
            if let selected = selectedSchedule {
                return selected.name
            }
            return "Schedule"
        }
        return modeManager.selectedMode?.displayName ?? "Focus"
    }

    private var heroSubtitle: String {
        if scheduleManager.isOnBreak {
            return "Schedule resumes automatically"
        }
        if viewMode == .schedule {
            if scheduleManager.isScheduleActive {
                return "Blocking until \(scheduleManager.activeSchedule?.endTime.formatted ?? "")"
            }
            if scheduleManager.schedules.isEmpty {
                return "Automate recurring focus windows"
            }
            return selectedSchedule?.id == scheduleManager.findNextEnabledSchedule()?.id ? "Next focus is set" : "Schedule set"
        }
        if isTimerActive {
            if activeBlockedSiteCount > 0 && !networkManager.isEnabled {
                if activeBlockedAppCount > 0 {
                    return sessionIsStrict ? "Apps locked" : "Apps are blocked"
                }

                return sessionIsStrict ? "Locked timer" : "Timer running"
            }

            return sessionIsStrict ? "Session locked" : "Distractions are blocked"
        }
        let count = activeBlockedAppCount + activeBlockedSiteCount
        if count == 0 { return "Choose sites or apps" }
        if macWebsiteBlockingNeedsSetupForActiveSites {
            return macHeroProtectionTargetText
        }
        if activeBlockedSiteCount > 0 && premiumManager.isPremium && supabaseManager.isAuthenticated {
            return "Saved sites on Mac and iPhone"
        }
        return "\(count) blocker\(count == 1 ? "" : "s") selected"
    }

    private var macSharedListTone: ReFocusLinkMark.Tone {
        if macSetupAttention != nil || (activeBlockedSiteCount > 0 && !networkManager.isEnabled) {
            return .warning
        }
        if activeBlockedAppCount > 0 || activeBlockedSiteCount > 0 {
            return .synced
        }
        return .idle
    }

    private var syncStatusTitle: String {
        if macWebsiteBlockingNeedsSetupForActiveSites { return "Saved sites" }
        if !premiumManager.isPremium { return "iPhone" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return "Saving" }
        if !activeSessionWebsiteDomains.isEmpty { return "Mac and iPhone" }
        return "Mac"
    }

    private var syncMetricTitle: String {
        if macWebsiteBlockingNeedsSetupForActiveSites { return "Mac" }
        if !premiumManager.isPremium { return "Device" }
        if !supabaseManager.isAuthenticated { return "Account" }
        return "iPhone"
    }

    private var syncStatusIcon: String {
        if macWebsiteBlockingNeedsSetupForActiveSites {
            return macBlockingNeedsSignedBuild ? ReFocusIconography.Website.diagnostics : ReFocusIconography.Website.networkSetup
        }
        if !premiumManager.isPremium { return ReFocusIconography.Premium.deviceSync }
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return ReFocusIconography.Website.syncPending }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch { return ReFocusIconography.Premium.deviceSync }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentWebsitePolicyMatch { return ReFocusIconography.Website.platformPrepared }
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.deviceSync }
        if syncCoordinator.syncStatus == .synced { return ReFocusIconography.Website.syncMatched }
        return ReFocusIconography.Website.localOnly
    }

    private var syncStatusColor: Color {
        if macWebsiteBlockingNeedsSetupForActiveSites { return DesignSystem.Colors.textSecondary }
        if !premiumManager.isPremium { return DesignSystem.Colors.accent }
        if !supabaseManager.isAuthenticated { return DesignSystem.Colors.caution }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return DesignSystem.Colors.warning }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return DesignSystem.Colors.accent }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentWebsitePolicyMismatch { return DesignSystem.Colors.warning }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch { return DesignSystem.Colors.warning }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentWebsitePolicyMatch { return DesignSystem.Colors.textSecondary }
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentlySeenOtherDevice { return DesignSystem.Colors.textSecondary }
        if syncCoordinator.syncStatus == .synced { return DesignSystem.Colors.textSecondary }
        return DesignSystem.Colors.textSecondary
    }

    private var syncStatusDisplayColor: Color {
        switch syncStatusTitle {
        case "Retry":
            return DesignSystem.Colors.warning
        default:
            return DesignSystem.Colors.textSecondary
        }
    }

    private var syncStatusActionTitle: String {
        if macWebsiteBlockingNeedsSetupForActiveSites {
            return macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on Mac"
        }

        switch syncStatusTitle {
        case "Retry":
            return "Retry"
        case "Sign in":
            return "Sign in"
        default:
            return "Check"
        }
    }

    private var syncStatusHelperText: String {
        if macWebsiteBlockingNeedsSetupForActiveSites {
            return macBlockingNeedsSignedBuild
                ? "Chrome still opens."
                : "Turn on Mac before testing."
        }
        if !premiumManager.isPremium {
            return "See plan for iPhone."
        }
        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple on Mac and iPhone."
        }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Saved on Mac. Retry for iPhone."
        }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting {
            return "Saving sites."
        }
        if !activeSessionWebsiteDomains.isEmpty && deviceRegistry.hasRecentWebsitePolicyMatch {
            return "Saved on Mac and iPhone."
        }
        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "iPhone is open. Apps stay on Mac."
        }
        return "Open ReFocus on iPhone."
    }

    private var macSetupHeroDetail: String {
        macBlockingNeedsSignedBuild
            ? "Chrome still opens until Mac is set up."
            : "Turn on Mac before Focus can block sites."
    }

    private var macHeroSyncSummaryTitle: String {
        if macWebsiteBlockingNeedsSetupForActiveSites { return "Sites" }
        if activeBlockedSiteCount > 0 { return "Website list" }
        if activeBlockedAppCount > 0 { return "Mac apps" }
        return "What blocks"
    }

    private var macHeroSyncSummaryIcon: String {
        if macWebsiteBlockingNeedsSetupForActiveSites { return syncStatusIcon }
        if activeBlockedSiteCount > 0 { return ReFocusIconography.Website.policy }
        if activeBlockedAppCount > 0 { return ReFocusIconography.Setup.localApps }
        return ReFocusIconography.Website.addDomain
    }

    private var macHeroSyncSummaryDetail: String {
        if macWebsiteBlockingNeedsSetupForActiveSites { return macSetupHeroDetail }
        if activeBlockedSiteCount > 0 && !premiumManager.isPremium {
            return macStartBlockingPhrase(activeText: "Blocking on Mac. See plan for iPhone.", inactiveText: "Start Focus to block here. See plan for iPhone.")
        }
        if activeBlockedSiteCount > 0 && !supabaseManager.isAuthenticated {
            return macStartBlockingPhrase(activeText: "Blocking on Mac. Sign in for iPhone.", inactiveText: "Start Focus to block here. Sign in for iPhone.")
        }
        if activeBlockedSiteCount > 0 && activeBlockedAppCount > 0 {
            return macStartBlockingPhrase(activeText: "Sites blocking. Apps stay on Mac.", inactiveText: "Start Focus to block here. Apps stay on Mac.")
        }
        if activeBlockedSiteCount > 0 {
            return macStartBlockingPhrase(activeText: "Blocking on Mac. Saved for iPhone.", inactiveText: "Start Focus to block here. Saved for iPhone.")
        }
        if activeBlockedAppCount > 0 { return "Apps stay on Mac." }
        return "Choose apps or sites."
    }

    private func macStartBlockingPhrase(activeText: String, inactiveText: String) -> String {
        isTimerActive ? activeText : inactiveText
    }

    private var macHeroSyncSummaryActionTitle: String {
        if macWebsiteBlockingNeedsSetupForActiveSites {
            return macBlockingNeedsSignedBuild ? "Set up" : "Turn on"
        }
        if hasTimerProtectionTargets { return "Edit" }
        return "Choose"
    }

    private var macWebsiteBlockingNeedsSetupForActiveSites: Bool {
        activeBlockedSiteCount > 0 && !networkManager.isEnabled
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

    private var activeBlockedTargetLabel: String {
        let count = activeBlockedAppCount + activeBlockedSiteCount
        return count == 0 ? "Choose" : "\(count) selected"
    }

    private var blockerSummaryText: String {
        let appText = activeBlockedAppCount == 1 ? "1 app" : "\(activeBlockedAppCount) apps"
        let siteText = activeBlockedSiteCount == 1 ? "a site" : "\(activeBlockedSiteCount) sites"

        if activeBlockedAppCount == 0 && activeBlockedSiteCount == 0 {
            return "No apps or websites selected yet."
        }

        if activeBlockedAppCount == 0 {
            return activeBlockedSiteCount == 1
                ? "Saved sites on Mac and iPhone."
                : "\(siteText). Saved sites on Mac and iPhone."
        }

        if activeBlockedSiteCount == 0 {
            return "\(appText). Choose apps on Mac."
        }

        return "\(appText), \(siteText)."
    }

    private var macSetupAttention: MacSetupAttention? {
        if activeBlockedAppCount + activeBlockedSiteCount == 0 {
            return MacSetupAttention(
                title: "Nothing to block yet",
                detail: "Add one app or website before you start.",
                icon: ReFocusIconography.Website.addDomain,
                actionTitle: "Add",
                action: { openMacBlockingEditor(tab: .websites) }
            )
        }

        if activeBlockedAppCount > 0 && !MacAppBlocker.shared.hasAccessibilityPermission {
            return MacSetupAttention(
                title: "Allow Mac apps",
                detail: "Turn on permission once so selected apps can close.",
                icon: "hand.raised.fill",
                actionTitle: "Allow",
                action: openAccessibilitySetup
            )
        }

        if activeBlockedSiteCount > 0 && !networkManager.isEnabled {
            return MacSetupAttention(
                title: macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on Mac",
                detail: macBlockingNeedsSignedBuild
                    ? "Chrome still opens."
                    : "Turn on Mac to block sites.",
                icon: macBlockingNeedsSignedBuild ? ReFocusIconography.Website.diagnostics : "network",
                actionTitle: macBlockingNeedsSignedBuild ? "Set up Mac" : (isTurningOnMacBlocking ? "Turning on" : "Turn on Mac"),
                action: { requestMacWebsiteBlockingSetup() }
            )
        }

        if activeBlockedSiteCount > 0 && !premiumManager.isPremium {
            return MacSetupAttention(
                title: "Mac and iPhone",
                detail: "Saved sites on Mac and iPhone.",
                icon: ReFocusIconography.Website.iosPolicy,
                actionTitle: "See plan",
                action: { showingPaywall = true }
            )
        }

        return nil
    }

    private var activeBlockedSiteCount: Int {
        if viewMode == .schedule {
            return (selectedSchedule ?? scheduleManager.activeSchedule)?.websiteDomains.count ?? 0
        }
        return activeSessionWebsiteDomains.count
    }

    private var activeBlockListWebsiteDomains: [String] {
        if viewMode == .schedule {
            return (selectedSchedule ?? scheduleManager.activeSchedule)?.websiteDomains ?? []
        }
        return activeSessionWebsiteDomains
    }

    private var activeBlockedAppCount: Int {
        MacAppBlocker.shared.blockedApps.count
    }

    private var macFocusBackdrop: some View {
        LinearGradient(
            colors: [
                Color.white.opacity(0.018),
                DesignSystem.Colors.background.opacity(0.0)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - View Mode Toggle

    private var viewModeToggle: some View {
        GeometryReader { geometry in
            let segmentWidth = (geometry.size.width - 8) / 2

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignSystem.Colors.backgroundSubtle)

                Capsule()
                    .fill(DesignSystem.Colors.accent)
                    .frame(width: segmentWidth)
                    .offset(x: viewMode == .timer ? 4 : segmentWidth + 4)
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: viewMode)

                HStack(spacing: 0) {
                    ForEach(ViewMode.allCases, id: \.rawValue) { mode in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModeString = mode.rawValue
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: mode == .timer ? "timer" : "calendar")
                                    .font(.system(size: 14, weight: .medium))

                                Text(mode.rawValue)
                                    .font(.system(size: 14, weight: .semibold))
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
        .frame(width: 260, height: 40)
    }

    // MARK: - Timer Ring Area

    private var timerRingArea: some View {
        ZStack {
            Circle()
                .stroke(DesignSystem.Colors.backgroundCard, lineWidth: 8)
                .frame(width: 240, height: 240)

            // Break mode always shows schedule content (with break state)
            if scheduleManager.isOnBreak {
                scheduleRingContent
            } else if viewMode == .timer {
                timerRingContent
            } else {
                scheduleRingContent
            }
        }
        .frame(width: 240, height: 240)
        .animation(.easeInOut(duration: 0.2), value: viewMode)
        .animation(.easeInOut(duration: 0.2), value: scheduleManager.isOnBreak)
    }

    private var timerRingContent: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: isTimerActive ? currentProgress : 1.0)
                .stroke(modeColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 240, height: 240)
                .rotationEffect(.degrees(-90))

            VStack(spacing: 4) {
                Text(remainingTimeString)
                    .font(.system(size: 56, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .contentTransition(.numericText())

                HStack(spacing: 4) {
                    if sessionIsStrict && isTimerActive {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(modeColor)
                    }

                    Text(isTimerActive ? (sessionIsStrict ? "Locked" : "Focusing") : "Set")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
        }
    }

    private var scheduleRingContent: some View {
        ZStack {
            // Break mode takes priority
            if scheduleManager.isOnBreak, let breakSchedule = scheduleManager.breakSchedule {
                let breakProgress = scheduleManager.breakDuration > 0
                    ? 1.0 - (scheduleManager.breakRemainingTime / scheduleManager.breakDuration)
                    : 0

                Circle()
                    .trim(from: 0, to: breakProgress)
                    .stroke(
                        DesignSystem.Colors.caution,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 240, height: 240)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 8) {
                    Text(formatScheduleRemaining(scheduleManager.breakRemainingTime))
                        .font(.system(size: 48, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .contentTransition(.numericText())

                    VStack(spacing: 4) {
                        HStack(spacing: 4) {
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(DesignSystem.Colors.caution)

                            Text("On break")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(DesignSystem.Colors.caution)
                        }

                        Text("from \(breakSchedule.name)")
                            .font(.system(size: 10))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }
                }
            } else if scheduleManager.isScheduleSkipped, let skipped = scheduleManager.skippedSchedule {
                // Schedule is paused/skipped
                VStack(spacing: 8) {
                    Image(systemName: "pause.circle")
                        .font(.system(size: 56, weight: .thin))
                        .foregroundStyle(DesignSystem.Colors.brand.opacity(0.70))

                    VStack(spacing: 4) {
                        Text("Paused")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.brand)

                        Text(skipped.name)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        if let remaining = scheduleManager.skipRemainingTime {
                            Text("Resumes in \(formatScheduleRemaining(remaining))")
                                .font(.system(size: 11))
                                .foregroundStyle(DesignSystem.Colors.textTertiary)
                        }
                    }
                }
            } else if let activeSchedule = scheduleManager.activeSchedule {
                Circle()
                    .trim(from: 0, to: scheduleProgress)
                    .stroke(DesignSystem.Colors.brand, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 240, height: 240)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 4) {
                    Text(formatScheduleRemaining(scheduleManager.liveRemainingTime))
                        .font(.system(size: 48, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    HStack(spacing: 4) {
                        Circle()
                            .fill(DesignSystem.Colors.success)
                            .frame(width: 8, height: 8)

                        if activeSchedule.isStrictMode {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(DesignSystem.Colors.brand)
                        }

                        Text("Active now")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.success)
                    }
                }
            } else if let nextSchedule = scheduleManager.findNextEnabledSchedule(),
                      let timeUntil = scheduleManager.timeUntilNextSchedule {
                VStack(spacing: 8) {
                    Text(formatTimeUntilSchedule(timeUntil))
                        .font(.system(size: 36, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    VStack(spacing: 2) {
                        Text("Until")
                            .font(.system(size: 11))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                        Text(nextSchedule.name)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                    }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "moon.stars")
                        .font(.system(size: 48, weight: .thin))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text("Free time")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
        }
    }

    // MARK: - Timer Below Ring Content

    private var timerBelowRingContent: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            if isTimerActive {
                blockingPreview
            }

            if isTimerActive && sessionIsStrict {
                strictModeActiveIndicator
            }
        }
    }

    // MARK: - Schedule Below Ring Content

    private var scheduleBelowRingContent: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            if scheduleManager.isOnBreak {
                // Break mode content
                breakBelowRingContent
            }
        }
    }

    private var schedulePlanPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(selectedSchedule == nil ? "Schedule" : "Next schedule")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(schedulePlanSubtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Button {
                    showingScheduleList = true
                } label: {
                    Text("Manage")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
            }

            if scheduleManager.schedules.isEmpty {
                scheduleEmptyRow
            } else {
                scheduleSummaryRow
            }

            scheduleActionButtons
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.82))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var schedulePlanSubtitle: String {
        if let schedule = selectedSchedule {
            return "Next: \(schedule.daysDescription), \(schedule.timeRangeDescription)."
        }
        return "Create an automatic focus block for the times that usually slip."
    }

    private var scheduleSummaryRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ReFocusTabMark(kind: .focus, isSelected: true, size: 30)
                .frame(width: 34, height: 34)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.xs)
                        .fill(scheduleAccentColor.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(selectedSchedule?.name ?? "No schedule selected")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(selectedScheduleSummary)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(selectedScheduleDurationLabel)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private var selectedScheduleSummary: String {
        guard let schedule = selectedSchedule else {
            return "Choose or create a schedule."
        }
        return "\(schedule.daysDescription), \(schedule.timeRangeDescription)"
    }

    private var scheduleEmptyRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ReFocusTabMark(kind: .focus, isSelected: false, size: 30)
                .frame(width: 34, height: 34)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.xs)
                        .fill(DesignSystem.Colors.brand.opacity(0.10))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text("No schedules yet")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Create one recurring focus window to make blocking automatic.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    // MARK: - Break Below Ring Content

    private var breakBelowRingContent: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            // Info text
            if scheduleManager.breakSchedule != nil {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    Text("Apps & websites unblocked")
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                    Text("Schedule will auto-resume when break ends")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                // Action buttons
                VStack(spacing: DesignSystem.Spacing.md) {
                    // End Break Early (resume schedule)
                    Text("End Break & Resume")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .frame(minWidth: 200)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.accent)
                        }
                        .contentShape(Capsule())
                        .onTapGesture {
                            scheduleManager.endBreak()
                        }

                    // Cancel break (don't resume)
                    Text("Cancel Break")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.backgroundCard)
                        }
                        .overlay {
                            Capsule()
                                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                        }
                        .contentShape(Capsule())
                        .onTapGesture {
                            scheduleManager.cancelBreak()
                        }
                }
            }
        }
    }

    // MARK: - Mode Selector

    private var modeSelector: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            macSetupRow(
                title: "Routine",
                detail: "\(modeManager.selectedMode?.displayName ?? "Focus") - \(formatDuration(selectedDuration))",
                icon: heroIcon,
                actionTitle: "Change",
                action: { showingModesPicker = true }
            )

            macSetupRow(
                title: "Blocks",
                detail: blockerSummaryText,
                icon: ReFocusIconography.Tab.blocks,
                actionTitle: "Edit",
                action: { openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites) }
            )

            if let attention = macSetupAttention {
                macSetupRow(
                    title: attention.title,
                    detail: attention.detail,
                    icon: attention.icon,
                    tint: DesignSystem.Colors.warning,
                    actionTitle: attention.actionTitle,
                    action: attention.action
                )
            }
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

    private func macSetupAttentionStrip(_ attention: MacSetupAttention) -> some View {
        Button(action: attention.action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: attention.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.warning)
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(attention.title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(attention.detail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(attention.actionTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .lineLimit(1)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(height: 50)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
    }

    private func macSetupRow(
        title: String,
        detail: String,
        icon: String,
        tint: Color = DesignSystem.Colors.textSecondary,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(detail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(actionTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(height: 48)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
    }

    private func macModeTile(_ mode: FocusMode) -> some View {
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
            .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textPrimary)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(height: 42)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isSelected ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(isSelected ? DesignSystem.Colors.accent.opacity(0.32) : DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Blocking Preview

    private var blockingPreview: some View {
        let websites = activeSessionWebsiteDomains
        let blockedApps = MacAppBlocker.shared.blockedApps

        return Button {
            openMacBlockingEditor(tab: preferredBlockingEditorTab(apps: blockedApps, websites: websites))
        } label: {
            macBlockListPreviewContent(
                apps: blockedApps,
                websites: websites,
                actionLabel: macBlockListActionLabel(apps: blockedApps, websites: websites, activeLabel: isTimerActive ? "On" : "Edit")
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("What blocks. \(macBlockListSummary(apps: blockedApps, websites: websites)). \(macBlockListActionLabel(apps: blockedApps, websites: websites, activeLabel: isTimerActive ? "On" : "Edit")).")
    }

    private func preferredBlockingEditorTab(apps: [BlockedMacApp], websites: [String]) -> BlockingEditorTab {
        if apps.isEmpty && !websites.isEmpty {
            return .websites
        }

        return .apps
    }

    private func macBlockListActionLabel(apps: [BlockedMacApp], websites: [String], activeLabel: String) -> String {
        apps.isEmpty && websites.isEmpty ? "Add" : activeLabel
    }

    private func macBlockListSummary(apps: [BlockedMacApp], websites: [String]) -> String {
        switch (apps.count, websites.count) {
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

    private func macBlockListPreviewContent(apps: [BlockedMacApp], websites: [String], actionLabel: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            macBlockListIconStack(apps: apps, websites: websites)
                .frame(width: 76, height: 34, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text("What blocks")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(macBlockListSummary(apps: apps, websites: websites))
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(actionLabel)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(apps.isEmpty && websites.isEmpty ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
                .lineLimit(1)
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
        .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.lg))
    }

    @ViewBuilder
    private func macBlockListIconStack(apps: [BlockedMacApp], websites: [String]) -> some View {
        let iconSize: CGFloat = 28
        let hasMixedTargets = !apps.isEmpty && !websites.isEmpty

        HStack(spacing: -8) {
            if !apps.isEmpty {
                MacAppIconStack(
                    apps: apps,
                    maxVisible: hasMixedTargets ? 1 : 3,
                    size: iconSize,
                    spacing: -8,
                    cornerRadius: 6,
                    showsExtraCount: false
                )
            }

            if !websites.isEmpty {
                WebsiteFaviconStack(
                    domains: websites,
                    maxVisible: hasMixedTargets ? 1 : 3,
                    size: iconSize,
                    spacing: -8,
                    style: .compact,
                    showsExtraCount: false
                )
            }

            if apps.isEmpty && websites.isEmpty {
                ReFocusTargetMark(kind: .blocklist, size: iconSize, tint: DesignSystem.Colors.textTertiary)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Schedule Selector

    private var scheduleSelector: some View {
        Button {
            showingScheduleList = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                ReFocusTabMark(kind: .focus, isSelected: true, size: 30)
                    .frame(width: 36, height: 36)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(DesignSystem.Colors.accent.opacity(0.10))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text(selectedSchedule?.name ?? "Choose a schedule")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(selectedScheduleSummary)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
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
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.82))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private func compactScheduleChip(
        _ title: String,
        isSelected: Bool,
        isActive: Bool,
        isStrict: Bool
    ) -> some View {
        HStack(spacing: 6) {
            Image(systemName: isActive ? "bolt.fill" : "calendar")
                .font(.system(size: 10, weight: .semibold))

            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            if isStrict {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .semibold))
            }
        }
        .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary)
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            Capsule()
                .strokeBorder(isSelected ? DesignSystem.Colors.accent.opacity(0.34) : DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var scheduleBlockingPreview: some View {
        let schedule = selectedSchedule ?? scheduleManager.activeSchedule
        let websites = schedule?.websiteDomains ?? []
        let blockedApps = MacAppBlocker.shared.blockedApps

        return Button {
            showingScheduleList = true
        } label: {
            macBlockListPreviewContent(
                apps: blockedApps,
                websites: websites,
                actionLabel: macBlockListActionLabel(apps: blockedApps, websites: websites, activeLabel: scheduleManager.isScheduleActive ? "On" : "Edit")
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("What blocks. \(macBlockListSummary(apps: blockedApps, websites: websites)). \(macBlockListActionLabel(apps: blockedApps, websites: websites, activeLabel: scheduleManager.isScheduleActive ? "On" : "Edit")).")
    }

    private var scheduleActionButtons: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            if scheduleManager.isScheduleSkipped, let skipped = scheduleManager.skippedSchedule {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    HStack(spacing: 6) {
                        Image(systemName: "pause.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(DesignSystem.Colors.brand)

                        if let remaining = scheduleManager.skipRemainingTime {
                            Text("\(skipped.name) paused - \(formatScheduleRemaining(remaining)) left")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        } else {
                            Text("\(skipped.name) is paused")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        }
                    }

                    Button {
                        scheduleManager.resumeSchedule()
                    } label: {
                        schedulePrimaryButtonLabel("Resume Schedule", color: DesignSystem.Colors.accent)
                    }
                    .buttonStyle(.plain)
                }
            } else if scheduleManager.isScheduleActive {
                if let activeSchedule = scheduleManager.activeSchedule, !activeSchedule.isStrictMode {
                    Button {
                        showingEndScheduleDelay = true
                    } label: {
                        schedulePrimaryButtonLabel("End Schedule Early", color: DesignSystem.Colors.negative, isProminent: false)
                    }
                    .buttonStyle(.plain)
                } else if let activeSchedule = scheduleManager.activeSchedule, activeSchedule.isStrictMode {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12))
                        Text("Locked until \(activeSchedule.endTime.formatted)")
                            .font(DesignSystem.Typography.caption)
                    }
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }

            if scheduleManager.schedules.isEmpty {
                Button {
                    showingScheduleList = true
                } label: {
                    schedulePrimaryButtonLabel("Create Schedule", color: DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func schedulePrimaryButtonLabel(_ title: String, color: Color, isProminent: Bool = true) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(isProminent ? DesignSystem.Colors.background : color)
            .frame(minWidth: 200)
            .padding(.horizontal, 32)
            .padding(.vertical, 14)
            .background {
                Capsule()
                    .fill(isProminent ? color : DesignSystem.Colors.backgroundElevated)
                    .overlay {
                        Capsule()
                            .strokeBorder(color.opacity(isProminent ? 0 : 0.30), lineWidth: 1)
                    }
            }
    }

    private var selectedSchedule: FocusSchedule? {
        if let id = selectedScheduleId {
            return scheduleManager.schedules.first { $0.id == id }
        }
        return scheduleManager.activeSchedule ??
            scheduleManager.findNextEnabledSchedule() ??
            scheduleManager.schedules.first(where: { $0.isEnabled }) ??
            scheduleManager.schedules.first
    }

    // MARK: - Strict Mode Indicator

    private var strictModeActiveIndicator: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            switch emergencyExitStatus {
            case .available(let focusedMinutes, _):
                // Show emergency exit option
                Button {
                    showingEmergencyExit = true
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
                switch reason {
                case .notEnoughCommitment(let remaining):
                    let minutes = Int(remaining / 60) + 1
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(DesignSystem.Colors.caution)

                        Text("Locked for \(minutes) more min")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.caution)
                    }
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.vertical, DesignSystem.Spacing.xs)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.caution.opacity(0.12))
                    }

                case .requiresPro, .fullyLocked:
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
            }
        }
    }

    // MARK: - Action Button

    private var actionButton: some View {
        Group {
            if isTimerActive {
                Button {
                    stopFocusSession()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: sessionIsStrict ? "lock.fill" : "stop.fill")
                            .font(.system(size: 14))
                        Text(sessionIsStrict ? "Locked" : "End Session")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(sessionIsStrict ? DesignSystem.Colors.background : DesignSystem.Colors.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background {
                        Capsule()
                            .fill(sessionIsStrict ? DesignSystem.Colors.textMuted : DesignSystem.Colors.backgroundCardHover)
                            .overlay {
                                Capsule()
                                    .strokeBorder(
                                        DesignSystem.Colors.negative.opacity(sessionIsStrict ? 0 : 0.28),
                                        lineWidth: 1
                                    )
                            }
                    }
                }
                .buttonStyle(.plain)
                .disabled(isLoading || sessionIsStrict)
                .opacity(sessionIsStrict ? 0.6 : 1.0)
            } else {
                Button {
                    handleFocusPrimaryAction()
                } label: {
                    HStack(spacing: 6) {
                        if premiumManager.isStrictModeEnabled {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 14))
                        }
                        Text(focusPrimaryActionTitle)
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(DesignSystem.Colors.background)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
                    }
                }
                .buttonStyle(.plain)
                .disabled(isLoading || isTurningOnMacBlocking)
            }
        }
    }

    private var needsMacWebsiteBlockingSetup: Bool {
        activeBlockedSiteCount > 0 && !networkManager.isEnabled
    }

    private var focusPrimaryActionTitle: String {
        if needsMacWebsiteBlockingSetup && macBlockingNeedsSignedBuild {
            return "Set up Mac"
        }

        if needsMacWebsiteBlockingSetup {
            return isTurningOnMacBlocking ? "Turning on" : "Turn on Mac"
        }

        return "Start Focus"
    }

    private func handleFocusPrimaryAction() {
        if needsMacWebsiteBlockingSetup {
            requestMacWebsiteBlockingSetup(startFocusAfterSetup: true)
            return
        }

        startFocusSession()
    }

    private var macBlockingNeedsSignedBuild: Bool {
        networkManager.activationFailureNeedsSignedBuild
    }

    // MARK: - Helper Functions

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
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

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
            return "\(days)d"
        } else if hours > 0 {
            if minutes > 0 {
                return "\(hours)h \(minutes)m"
            }
            return "\(hours)h"
        } else if minutes > 0 {
            return "\(minutes) min"
        }
        return "\(Int(seconds) % 60)s"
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

    private func shortDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        }
        if hours > 0 {
            return "\(hours)h"
        }
        return "\(minutes)m"
    }

    private func cycleDuration(after duration: TimeInterval) -> TimeInterval {
        let options: [TimeInterval] = [15, 25, 45, 60, 90].map { $0 * 60 }
        guard let index = options.firstIndex(of: duration) else {
            return 25 * 60
        }
        return options[(index + 1) % options.count]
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
        if !allowEmptyProtection && !hasTimerProtectionTargets {
            showingEmptyProtectionWarning = true
            return
        }

        if !allowEmptyProtection && needsMacWebsiteBlockingSetup {
            requestMacWebsiteBlockingSetup(startFocusAfterSetup: true)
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

    private func performStartSession(isStrict: Bool) {
        isLoading = true
        sessionIsStrict = isStrict
        let startingRuntimeProofTest = pendingRuntimeProofTestStart
        sessionIsRuntimeProofTest = startingRuntimeProofTest
        pendingRuntimeProofTestStart = false
        sessionPlannedDuration = selectedDuration
        currentSessionId = UUID()  // Generate new session ID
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
                        activeWebsiteDomains: activeModeWebsiteDomains
                    )
                    isLoading = false
                } catch {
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
        guard !sessionIsStrict else { return }

        showingEndDelay = true
    }

    private func performStopSession() {
        isLoading = true

        if localTimerActive {
            stopLocalTimer()
            isLoading = false
        } else {
            Task {
                try? await timerSyncManager.stopTimer(completed: false)
                isLoading = false
            }
        }
    }

    private func clearEmergencyExitPreview() {
        previewEmergencyExitFocusedTime = nil
        previewEmergencyExitRemainingTime = nil
    }

    private func startLocalTimer() {
        localTimerActive = true
        localTimerStart = Date()
        localTimerEnd = Date().addingTimeInterval(selectedDuration)
        localTimerRemaining = selectedDuration

        blockEnforcementManager.startEnforcement()

        localTimerTask = Task { @MainActor in
            while !Task.isCancelled && localTimerActive {
                if let end = localTimerEnd {
                    localTimerRemaining = max(0, end.timeIntervalSinceNow)

                    if localTimerRemaining <= 0 {
                        stopLocalTimer(completed: true)
                        break
                    }
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    private func stopLocalTimer(completed: Bool = false) {
        let actualDuration: TimeInterval
        if let start = localTimerStart {
            actualDuration = Date().timeIntervalSince(start)
        } else {
            actualDuration = sessionPlannedDuration - localTimerRemaining
        }

        let wasCompleted = completed

        let session = FocusSession(
            id: UUID(),
            userId: supabaseManager.currentUserId ?? UUID(),
            deviceId: DeviceInfo.currentDeviceId,
            startTime: localTimerStart ?? Date().addingTimeInterval(-actualDuration),
            endTime: Date(),
            plannedDurationSeconds: Int(sessionPlannedDuration),
            actualDurationSeconds: Int(actualDuration),
            wasCompleted: wasCompleted,
            blockedWebsiteCount: activeSessionWebsiteDomains.count,
            blockedAppCount: MacAppBlocker.shared.blockedBundleIds.count,
            blockedWebsites: activeSessionWebsiteDomains,
            modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : modeManager.selectedMode?.name,
            isHardMode: sessionIsStrict || modeManager.selectedMode?.isStrictMode == true
        )

        statsManager.recordSession(session)
        sessionForReview = session
        sessionIdsPromptedForReview.insert(session.id)

        Task {
            await sessionSyncManager.saveSession(session)
        }

        showingSessionReview = true

        localTimerActive = false
        localTimerStart = nil
        localTimerEnd = nil
        localTimerRemaining = 0
        localTimerTask?.cancel()
        localTimerTask = nil
        sessionIsStrict = false
        sessionIsRuntimeProofTest = false
        sessionPlannedDuration = 0

        blockEnforcementManager.stopEnforcement()
    }

    private func presentSessionReviewIfNeeded(for session: FocusSession) {
        guard !sessionIdsPromptedForReview.contains(session.id) else { return }

        sessionIdsPromptedForReview.insert(session.id)
        sessionForReview = session
        showingSessionReview = true
    }
}

private struct MacProtectionPreflightRow: Identifiable {
    let id: String
    let icon: MacProtectionPreflightIcon
    let title: String
    let detail: String
    let status: MacProtectionPreflightStatus
    let actionTitle: String?
    let action: (() -> Void)?

    init(
        id: String,
        icon: String,
        title: String,
        detail: String,
        status: MacProtectionPreflightStatus,
        actionTitle: String?,
        action: (() -> Void)?
    ) {
        self.init(
            id: id,
            icon: .system(icon),
            title: title,
            detail: detail,
            status: status,
            actionTitle: actionTitle,
            action: action
        )
    }

    init(
        id: String,
        icon: MacProtectionPreflightIcon,
        title: String,
        detail: String,
        status: MacProtectionPreflightStatus,
        actionTitle: String?,
        action: (() -> Void)?
    ) {
        self.id = id
        self.icon = icon
        self.title = title
        self.detail = detail
        self.status = status
        self.actionTitle = actionTitle
        self.action = action
    }
}

private enum MacProtectionPreflightIcon: Equatable {
    case system(String)
    case blockList
    case apps
    case websites

    var usesTargetIdentity: Bool {
        switch self {
        case .system:
            return false
        case .blockList, .apps, .websites:
            return true
        }
    }
}

private enum MacProtectionPreflightStatus: Equatable {
    case ready
    case pending
    case attention

    var label: String {
        switch self {
        case .ready:
            return "Set"
        case .pending:
            return "Saving"
        case .attention:
            return "Check"
        }
    }

    var color: Color {
        switch self {
        case .ready:
            return DesignSystem.Colors.success
        case .pending:
            return DesignSystem.Colors.accent
        case .attention:
            return DesignSystem.Colors.warning
        }
    }

    var displayColor: Color {
        switch self {
        case .ready:
            return DesignSystem.Colors.textMuted
        case .pending:
            return DesignSystem.Colors.textSecondary
        case .attention:
            return DesignSystem.Colors.textSecondary
        }
    }
}

// MARK: - Mode Pill Mac

struct ModePillMac: View {
    let mode: FocusMode
    let isSelected: Bool
    let onTap: () -> Void

    private var modeColor: Color {
        mode.primaryColor
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                Image(systemName: mode.icon)
                    .font(.system(size: 12, weight: .medium))

                Text(mode.displayName)
                    .font(.system(size: 13, weight: .semibold))

                if mode.isStrictMode {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10))
                }
            }
            .foregroundStyle(isSelected ? .white : DesignSystem.Colors.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    Capsule()
                        .fill(mode.modeGradient)
                } else {
                    Capsule()
                        .fill(DesignSystem.Colors.backgroundCard)
                        .overlay {
                            Capsule()
                                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                        }
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Schedule Ended View

struct ScheduleEndedView: View {
    let schedule: FocusSchedule
    let onResume: () -> Void
    let onTakeBreak: (TimeInterval) -> Void
    let onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedBreakDuration: TimeInterval = 5 * 60

    private let breakOptions: [(String, TimeInterval)] = [
        ("5 min", 5 * 60),
        ("10 min", 10 * 60),
        ("15 min", 15 * 60),
        ("30 min", 30 * 60)
    ]

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer()

                // Header
                VStack(spacing: DesignSystem.Spacing.md) {
                    Image(systemName: "pause.circle.fill")
                        .font(.system(size: 56, weight: .thin))
                        .foregroundStyle(DesignSystem.Colors.brand)

                    Text("Schedule Paused")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("\(schedule.name) has been paused until \(schedule.endTime.formatted)")
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }

                Spacer()

                // Options
                VStack(spacing: DesignSystem.Spacing.lg) {
                    // Resume button
                    Text("Resume Schedule")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .frame(maxWidth: 280)
                        .padding(.vertical, 14)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.accent)
                        }
                        .contentShape(Capsule())
                        .onTapGesture {
                            dismiss()
                            onResume()
                        }

                    // Take a break section
                    VStack(spacing: DesignSystem.Spacing.sm) {
                        Text("Or take a quick break")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                        HStack(spacing: DesignSystem.Spacing.sm) {
                            ForEach(breakOptions, id: \.1) { option in
                                Text(option.0)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(selectedBreakDuration == option.1 ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background {
                                        Capsule()
                                            .fill(selectedBreakDuration == option.1 ? DesignSystem.Colors.brand.opacity(0.13) : DesignSystem.Colors.backgroundCard)
                                    }
                                    .overlay {
                                        Capsule()
                                            .strokeBorder(selectedBreakDuration == option.1 ? DesignSystem.Colors.brand.opacity(0.28) : DesignSystem.Colors.border, lineWidth: 1)
                                    }
                                    .onTapGesture {
                                        selectedBreakDuration = option.1
                                    }
                            }
                        }

                        Text("Start Break")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.backgroundCard)
                            }
                            .overlay {
                                Capsule()
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                            .contentShape(Capsule())
                            .onTapGesture {
                                dismiss()
                                onTakeBreak(selectedBreakDuration)
                            }
                            .padding(.top, DesignSystem.Spacing.xs)
                    }

                    // Dismiss
                    Text("Dismiss")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .onTapGesture {
                            dismiss()
                            onDismiss()
                        }
                        .padding(.top, DesignSystem.Spacing.sm)
                }
                .padding(.bottom, DesignSystem.Spacing.xl)
            }
            .padding(DesignSystem.Spacing.lg)
        }
    }
}

// MARK: - Combined Blocking Editor Sheet

struct MacBlockingEditorSheet: View {
    @Binding var selectedTab: MacFocusView.BlockingEditorTab
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @ObservedObject private var appBlocker = MacAppBlocker.shared

    // App picker
    @State private var showingAppPicker = false

    // Website input
    @State private var newWebsite = ""
    @State private var isAddingWebsite = false
    @FocusState private var isWebsiteInputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: DesignSystem.Spacing.md) {
                blockEditorIconStack
                    .frame(width: 76, height: 36, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text("What blocks")
                        .font(DesignSystem.Typography.headline)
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
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.accent)
            }
            .padding(DesignSystem.Spacing.lg)

            Divider()
                .background(DesignSystem.Colors.border)

            // Single scrollable page with both sections
            ScrollView {
                VStack(spacing: DesignSystem.Spacing.xl) {
                    // Apps Section
                    appsSection

                    // Websites Section
                    websitesSection
                }
                .padding(DesignSystem.Spacing.lg)
            }
        }
        .frame(width: 500, height: 600)
        .background(DesignSystem.Colors.background)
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
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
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

                Text("Saved sites")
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
            .padding(DesignSystem.Spacing.sm)
            .background(DesignSystem.Colors.backgroundElevated)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))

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
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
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
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.72))
            }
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
