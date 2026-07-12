import SwiftUI

#if DEBUG
struct ReFocusQALaunchRoute {
    let tab: String?
    let screen: String?
    let modal: String?

    var hasRoute: Bool {
        tab != nil || screen != nil || modal != nil
    }

    var usesConnectedDevicesPreview: Bool {
        [tab, screen, modal]
            .compactMap { $0?.lowercased() }
            .contains { value in
                switch value {
                case "connected-devices", "connected-devices-empty", "device-management", "settings-connected-devices",
                     "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check":
                    return true
                default:
                    return false
                }
            }
    }

    var usesPremiumSettingsPreview: Bool {
        [tab, screen, modal]
            .compactMap { $0?.lowercased() }
            .contains { value in
                switch value {
                case "premium-billing", "premium-settings", "subscription", "billing":
                    return true
                default:
                    return false
                }
            }
    }

    var usesForcedUnpaidPaywallPreview: Bool {
        [tab, screen, modal]
            .compactMap { $0?.lowercased() }
            .contains { value in
                switch value {
                case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid",
                     "websites-unpaid", "website-unpaid", "websites-empty-unpaid", "website-empty-unpaid":
                    return true
                default:
                    return false
                }
            }
    }

    static var current: ReFocusQALaunchRoute? {
        let environment = ProcessInfo.processInfo.environment
        let defaults = UserDefaults.standard

        let launchTab = environment["REFOCUS_QA_TAB"] ?? argumentValue(for: "--refocus-qa-tab")
        let launchScreen = environment["REFOCUS_QA_SCREEN"] ?? argumentValue(for: "--refocus-qa-screen")
        let launchModal = environment["REFOCUS_QA_MODAL"] ?? argumentValue(for: "--refocus-qa-modal")

        let route: ReFocusQALaunchRoute
        if launchTab != nil || launchScreen != nil || launchModal != nil {
            route = ReFocusQALaunchRoute(tab: launchTab, screen: launchScreen, modal: launchModal)
        } else {
            route = ReFocusQALaunchRoute(
                tab: defaults.string(forKey: "refocus.qa.tab"),
                screen: defaults.string(forKey: "refocus.qa.screen"),
                modal: defaults.string(forKey: "refocus.qa.modal")
            )
        }

        return route.hasRoute ? route : nil
    }

    private static func argumentValue(for option: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments

        for index in arguments.indices {
            let argument = arguments[index]

            if argument == option, arguments.indices.contains(index + 1) {
                return arguments[index + 1]
            }

            let assignmentPrefix = "\(option)="
            if argument.hasPrefix(assignmentPrefix) {
                return String(argument.dropFirst(assignmentPrefix.count))
            }
        }

        return nil
    }

    static func clearStoredRoute() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "refocus.qa.tab")
        defaults.removeObject(forKey: "refocus.qa.screen")
        defaults.removeObject(forKey: "refocus.qa.modal")
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingTab)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingScreen)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingModal)
        defaults.removeObject(forKey: PremiumManager.qaForceUnpaidPremiumAccessKey)
    }

    static func queueCurrentRouteForLaunch(
        selectIOSTab: (String?, String?, String?) -> Int?,
        selectMacSection: (String?, String?, String?) -> String?
    ) {
        guard let route = current else { return }

        let defaults = UserDefaults.standard
        defaults.set(true, forKey: "hasCompletedOnboarding")
        defaults.set(true, forKey: "macHasCompletedOnboarding")
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingTab)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingScreen)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingModal)

        if route.usesForcedUnpaidPaywallPreview {
            defaults.set(false, forKey: PremiumManager.qaPreviewPremiumAccessKey)
            defaults.set(true, forKey: PremiumManager.qaForceUnpaidPremiumAccessKey)
        } else {
            defaults.set(false, forKey: PremiumManager.qaForceUnpaidPremiumAccessKey)
        }

        if let tabIndex = selectIOSTab(route.tab, route.screen, route.modal) {
            defaults.set(tabIndex, forKey: "selectedTab")
        }

        if let section = selectMacSection(route.tab, route.screen, route.modal) {
            defaults.set(section, forKey: "macSelectedSection")
        }

        if let tab = route.tab {
            defaults.set(tab, forKey: ReFocusDeepLinkKey.pendingTab)
        }

        if let screen = route.screen {
            defaults.set(screen, forKey: ReFocusDeepLinkKey.pendingScreen)
        }

        if let modal = route.modal {
            defaults.set(modal, forKey: ReFocusDeepLinkKey.pendingModal)
        }
    }
}
#endif

struct ContentView: View {
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var timerSyncManager: TimerSyncManager

    var body: some View {
        Group {
            #if os(iOS)
            iOSContentView()
            #elseif os(macOS)
            MacContentView()
            #endif
        }
        .preferredColorScheme(.light)
    }
}

// MARK: - iOS Layout

#if os(iOS)
private enum BlocksRoute: Hashable {
    case apps
    case websites
}

private enum SettingsRoute: Hashable {
    case friends
    case family
}

struct iOSContentView: View {
    #if DEBUG
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    @StateObject private var modeManager = FocusModeManager.shared
    @StateObject private var scheduleManager = ScheduleManager.shared
    @AppStorage("selectedTab") private var selectedTab = 0
    @State private var blocksPath = NavigationPath()
    @State private var settingsPath = NavigationPath()
    @State private var showingOnboarding = false
    @State private var onboardingInitialStep = 0
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var syncSignInStartsInRecoveryPreview = false
    @State private var didApplyQALaunchNavigation = false
    #if DEBUG
    @State private var qaInlineModal: String?
    #endif
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("focusViewMode") private var focusViewMode: String = "Timer"

    /// App chrome stays on the action accent. Focus modes and schedules can have identity colors,
    /// but they should not repaint navigation or system controls.
    private var accentColor: Color {
        DesignSystem.Colors.accent
    }

    private var chromeAccentColor: Color {
        switch selectedTab {
        case 0, 1, 2, 3:
            return DesignSystem.Colors.accent
        default:
            return accentColor
        }
    }

    @ViewBuilder
    var body: some View {
        #if DEBUG
        if let qaInlineModal {
            qaInlineModalHost(qaInlineModal)
        } else {
            mainContent
        }
        #else
        mainContent
        #endif
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            #if os(iOS)
            ReFocusTabRail(selectedTab: $selectedTab) { tab in
                if tab == 0 {
                    focusViewMode = FocusViewMode.timer.rawValue
                }
            }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.xs)
                .padding(.bottom, DesignSystem.Spacing.xs)
                .background(
                    LinearGradient(
                        colors: [
                            DesignSystem.Colors.background.opacity(0.00),
                            DesignSystem.Colors.background.opacity(0.92),
                            DesignSystem.Colors.background
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                )
            #endif
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .tint(chromeAccentColor)
        .animation(.easeInOut(duration: 0.3), value: chromeAccentColor)
        .onAppear {
            resetFocusEntryToTimerIfNeeded()
            applyQALaunchNavigationIfNeeded()
            checkPermissions()
            consumePendingNavigationRequest()
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingFlowView(initialStep: onboardingInitialStep) {
                showingOnboarding = false
                hasCompletedOnboarding = true
                selectedTab = 1
            }
            .environmentObject(blockEnforcementManager)
            .id(onboardingInitialStep)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet(startsInSyncRecoveryForQA: syncSignInStartsInRecoveryPreview)
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case 0:
            NavigationStack {
                FocusSessionView(viewModeBinding: $focusViewMode)
            }
        case 1:
            NavigationStack(path: $blocksPath) {
                BlocksOverviewView()
                    .navigationDestination(for: BlocksRoute.self) { route in
                        switch route {
                        case .apps:
                            AppSelectionView()
                        case .websites:
                            WebsiteListView()
                        }
                    }
            }
        case 2:
            NavigationStack {
                StatsView()
            }
        case 3:
            NavigationStack(path: $settingsPath) {
                SettingsView()
                    .navigationDestination(for: SettingsRoute.self) { route in
                        switch route {
                        case .friends:
                            FriendsView()
                        case .family:
                            FamilyPlanView()
                        }
                    }
            }
        default:
            NavigationStack {
                FocusSessionView(viewModeBinding: $focusViewMode)
            }
        }
    }

    private func checkPermissions() {
        blockEnforcementManager.checkScreenTimeAuthorization()
        contentBlocker.checkBlockerStatus()

        #if DEBUG
        if didApplyQALaunchNavigation || hasPendingNavigationRequest() {
            return
        }
        #endif

        // Show onboarding if not completed and missing permissions
        if !hasCompletedOnboarding {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                onboardingInitialStep = 0
                showingOnboarding = true
            }
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        updateFocusModeForRoute(tab: tab, screen: screen, modal: modal)

        if let tabIndex = tabIndex(for: tab ?? screen ?? modal) {
            selectedTab = tabIndex
        }

        switch screen {
        case "focus-safari-off", "focus-saved-sites":
            prepareSavedSitesPreviewForQA()
            focusViewMode = FocusViewMode.timer.rawValue
            selectedTab = 0
        case "blocks-saved-sites", "blocks-real-icons", "blocks-target-icons":
            prepareSavedSitesPreviewForQA()
            selectedTab = 1
        case "activity-saved-sites", "stats-saved-sites", "activity-ready-targets":
            prepareSavedSitesPreviewForQA()
            selectedTab = 2
        case "apps":
            openBlocksRoute(.apps)
        case "websites":
            openBlocksRoute(.websites)
        case "websites-starter-lists", "website-starter-lists", "starter-lists":
            prepareStarterListsPreviewForQA()
            openBlocksRoute(.websites)
        case "websites-unpaid", "website-unpaid", "websites-empty-unpaid", "website-empty-unpaid":
            prepareUnpaidPaywallPreviewForQA()
            openBlocksRoute(.websites)
        case "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            prepareSyncRecoveryPreviewForQA()
            openBlocksRoute(.websites)
        case "onboarding", "setup":
            showOnboarding(step: 0)
        case "onboarding-sync", "setup-sync", "sync-setup":
            showOnboarding(step: 1)
        case "onboarding-screen-time", "setup-screen-time", "screen-time-setup":
            showOnboarding(step: 2)
        case "onboarding-safari", "setup-safari", "safari-setup":
            showOnboarding(step: 3)
        case "first-session-setup-saved-sites", "onboarding-ready-saved-sites", "setup-ready-saved-sites":
            prepareSavedSitesPreviewForQA()
            showOnboarding(step: 4)
        case "onboarding-ready", "setup-ready", "ready-setup", "first-session-setup":
            showOnboarding(step: 4)
        case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid":
            prepareUnpaidPaywallPreviewForQA()
            showingPaywall = true
        case "paywall", "upgrade":
            showingPaywall = true
        case "sync", "signin", "sign-in":
            syncSignInStartsInRecoveryPreview = false
            openPaidSyncSignIn()
        case "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
            prepareSyncSignInRecoveryPreviewForQA()
            syncSignInStartsInRecoveryPreview = true
            showingSyncSignIn = true
        case "connected-devices-empty":
            prepareConnectedDevicesEmptyPreviewForQA()
            selectedTab = 3
        case "connected-devices", "device-management", "settings-connected-devices":
            prepareConnectedDevicesPreviewForQA()
            selectedTab = 3
        case "premium-billing", "premium-settings", "subscription", "billing":
            preparePremiumSettingsPreviewForQA()
            selectedTab = 3
        case "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check":
            prepareProtectionDiagnosticsPreviewForQA()
            selectedTab = 3
        case "friends":
            openSettingsRoute(.friends)
        case "family", "family-plan":
            openSettingsRoute(.family)
        default:
            break
        }

        switch modal {
        case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid":
            prepareUnpaidPaywallPreviewForQA()
            showingPaywall = true
        case "paywall", "upgrade":
            showingPaywall = true
        case "sync", "signin", "sign-in":
            syncSignInStartsInRecoveryPreview = false
            openPaidSyncSignIn()
        case "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
            prepareSyncSignInRecoveryPreviewForQA()
            syncSignInStartsInRecoveryPreview = true
            showingSyncSignIn = true
        default:
            break
        }
    }

    private func applyQALaunchNavigationIfNeeded() {
        #if DEBUG
        guard !didApplyQALaunchNavigation, let route = ReFocusQALaunchRoute.current else {
            return
        }

        didApplyQALaunchNavigation = true
        hasCompletedOnboarding = true
        ReFocusQALaunchRoute.clearStoredRoute()
        if !route.usesConnectedDevicesPreview {
            UserDefaults.standard.removeObject(forKey: "refocus.qa.connectedDevicesPreview")
        }
        if !route.usesPremiumSettingsPreview {
            UserDefaults.standard.removeObject(forKey: "refocus.qa.premiumSettingsPreview")
        }

        if let tabIndex = tabIndex(for: route.screen ?? route.tab ?? route.modal) {
            selectedTab = tabIndex
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            showingOnboarding = false
            deliverNavigationRequest(
                tab: route.tab,
                screen: route.screen,
                modal: route.modal,
                preferInlineRootModal: true
            )
        }

        if shouldReplayFocusNestedRequest(screen: route.screen, modal: route.modal) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                deliverNavigationRequest(
                    tab: route.tab,
                    screen: route.screen,
                    modal: route.modal,
                    preferInlineRootModal: true
                )
            }
        }
        #endif
    }

    private func openPaidSyncSignIn() {
        if PremiumManager.shared.isPremium {
            showingSyncSignIn = true
        } else {
            showingPaywall = true
        }
    }

    private func resetFocusEntryToTimerIfNeeded() {
        if selectedTab == 0 {
            focusViewMode = FocusViewMode.timer.rawValue
        }
    }

    private func updateFocusModeForRoute(tab: String?, screen: String?, modal: String?) {
        let route = screen ?? modal ?? tab

        if isExplicitScheduleRoute(route) {
            focusViewMode = FocusViewMode.schedule.rawValue
        } else if isTimerFirstFocusRoute(route) {
            focusViewMode = FocusViewMode.timer.rawValue
        }
    }

    private func isTimerFirstFocusRoute(_ route: String?) -> Bool {
        switch route {
        case "focus", "timer", "duration", "duration-picker", "durationpicker",
             "focus-safari-off", "focus-saved-sites",
             "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker",
             "new-mode", "add-mode", "mode-editor", "focus-mode-editor",
             "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist",
             "runtime-proof-test", "proof-test", "test-focus",
             "active-session", "start-session":
            return true
        default:
            return false
        }
    }

    private func isExplicitScheduleRoute(_ route: String?) -> Bool {
        switch route {
        case "schedule", "schedules", "schedule-list", "schedule-manager",
             "new-schedule", "add-schedule", "schedule-editor",
             "smart-scheduling", "smart-schedule", "schedule-insights":
            return true
        default:
            return false
        }
    }

    private func openBlocksRoute(_ route: BlocksRoute) {
        selectedTab = 1
        blocksPath = NavigationPath()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            blocksPath.append(route)
        }
    }

    private func prepareSyncRecoveryPreviewForQA() {
        #if DEBUG
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func prepareSavedSitesPreviewForQA() {
        #if DEBUG
        focusViewMode = FocusViewMode.timer.rawValue
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        #endif
    }

    private func prepareStarterListsPreviewForQA() {
        #if DEBUG
        WebsiteSyncManager.shared.seedEmptyWebsitesForConnectedDevicesQA()
        #endif
    }

    private func prepareSyncSignInRecoveryPreviewForQA() {
        #if DEBUG
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func prepareConnectedDevicesPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(true, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func prepareConnectedDevicesEmptyPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(true, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedEmptyWebsitesForConnectedDevicesQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func preparePremiumSettingsPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(false, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(true, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA(includePolicyMismatch: false)
        #endif
    }

    private func prepareUnpaidPaywallPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(false, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedForcedUnpaidAccessForQA()
        #endif
    }

    private func prepareProtectionDiagnosticsPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(true, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func showOnboarding(step: Int) {
        onboardingInitialStep = max(0, min(step, 4))
        showingOnboarding = true
    }

    private func openSettingsRoute(_ route: SettingsRoute) {
        selectedTab = 3
        settingsPath = NavigationPath()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            settingsPath.append(route)
        }
    }

    private func tabIndex(for value: String?) -> Int? {
        switch value {
        case "focus", "timer", "focus-safari-off", "focus-saved-sites", "schedule", "duration", "duration-picker", "mode", "modes", "focus-mode", "focus-modes", "new-mode", "add-mode", "mode-editor", "focus-mode-editor", "schedules", "schedule-list", "schedule-manager", "new-schedule", "add-schedule", "schedule-editor", "smart-scheduling", "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist", "runtime-proof-test", "proof-test", "test-focus", "active-session", "start-session", "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation", "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit", "session-review", "post-session-review", "review":
            return 0
        case "blocks", "protection", "apps", "websites", "websites-starter-lists", "website-starter-lists", "starter-lists", "websites-unpaid", "website-unpaid", "websites-empty-unpaid", "website-empty-unpaid", "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            return 1
        case "stats", "activity", "activity-saved-sites", "stats-saved-sites", "activity-ready-targets":
            return 2
        case "settings", "account", "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry", "connected-devices", "connected-devices-empty", "device-management", "settings-connected-devices", "premium-billing", "premium-settings", "subscription", "billing", "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check", "family", "family-plan", "friends", "hardmode", "hard-mode", "strict", "strict-mode", "regret", "regret-prevention", "regret-windows", "custom-regret-window":
            return 3
        default:
            return nil
        }
    }

    private func consumePendingNavigationRequest() {
        let defaults = UserDefaults.standard
        let tab = defaults.string(forKey: ReFocusDeepLinkKey.pendingTab)
        let screen = defaults.string(forKey: ReFocusDeepLinkKey.pendingScreen)
        let modal = defaults.string(forKey: ReFocusDeepLinkKey.pendingModal)

        guard tab != nil || screen != nil || modal != nil else {
            return
        }

        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingTab)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingScreen)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingModal)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            showingOnboarding = false
            deliverNavigationRequest(tab: tab, screen: screen, modal: modal)
        }

        if shouldReplayFocusNestedRequest(screen: screen, modal: modal) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                deliverNavigationRequest(tab: tab, screen: screen, modal: modal)
            }
        }
    }

    private func deliverNavigationRequest(
        tab: String?,
        screen: String?,
        modal: String?,
        preferInlineRootModal: Bool = false
    ) {
        #if DEBUG
        if preferInlineRootModal, horizontalSizeClass == .regular, isRootHandledModal(modal) {
            showingOnboarding = false
            showingPaywall = false
            showingSyncSignIn = false
            selectedTab = 0
            UserDefaults.standard.removeObject(forKey: "refocus.qa.connectedDevicesPreview")
            qaInlineModal = modal?.lowercased()
            return
        }
        #endif

        let notification = Notification(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: navigationUserInfo(tab: tab, screen: screen, modal: modal)
        )

        handleNavigationRequest(notification)
        if !isRootHandledModal(modal) {
            NotificationCenter.default.post(notification)
        }
    }

    private func navigationUserInfo(tab: String?, screen: String?, modal: String?) -> [AnyHashable: Any] {
        var userInfo: [AnyHashable: Any] = [:]
        if let tab { userInfo[ReFocusDeepLinkKey.tab] = tab }
        if let screen { userInfo[ReFocusDeepLinkKey.screen] = screen }
        if let modal { userInfo[ReFocusDeepLinkKey.modal] = modal }
        return userInfo
    }

    private func hasPendingNavigationRequest() -> Bool {
        let defaults = UserDefaults.standard
        return defaults.string(forKey: ReFocusDeepLinkKey.pendingTab) != nil ||
            defaults.string(forKey: ReFocusDeepLinkKey.pendingScreen) != nil ||
            defaults.string(forKey: ReFocusDeepLinkKey.pendingModal) != nil
    }

    private func isRootHandledModal(_ modal: String?) -> Bool {
        switch modal {
        case "paywall", "upgrade", "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid",
             "sync", "signin", "sign-in",
             "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
            return true
        default:
            return false
        }
    }

    #if DEBUG
    @ViewBuilder
    private func qaInlineModalHost(_ modal: String) -> some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            switch modal {
            case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid":
                PremiumPaywallView()
                    .onAppear {
                        prepareUnpaidPaywallPreviewForQA()
                    }
            case "paywall", "upgrade":
                PremiumPaywallView()
            case "sync", "signin", "sign-in", "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
                SyncSignInSheet(startsInSyncRecoveryForQA: modal.contains("recovery"))
            default:
                EmptyView()
            }
        }
    }
    #endif

    private func shouldReplayFocusNestedRequest(screen: String?, modal: String?) -> Bool {
        switch modal ?? screen {
        case "duration", "duration-picker", "durationpicker",
             "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker",
             "new-mode", "add-mode", "mode-editor", "focus-mode-editor",
             "schedule", "schedules", "schedule-list", "schedule-manager",
             "new-schedule", "add-schedule", "schedule-editor",
             "smart-scheduling", "smart-schedule", "schedule-insights",
             "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist",
             "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation",
             "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit",
             "session-review", "post-session-review", "review",
             "runtime-proof-test", "proof-test", "test-focus",
             "active-session", "start-session",
             "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check":
            return true
        default:
            return false
        }
    }
}

private struct ReFocusTabRail: View {
    @Binding var selectedTab: Int
    var onSelect: (Int) -> Void = { _ in }

    private let items: [Item] = [
        Item(id: 0, title: "Focus", mark: .focus),
        Item(id: 1, title: "Blocks", mark: .blocks),
        Item(id: 2, title: "Activity", mark: .stats),
        Item(id: 3, title: "Settings", mark: .settings)
    ]

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xxs) {
            ForEach(items) { item in
                Button {
                    withAnimation(DesignSystem.Animation.spring) {
                        onSelect(item.id)
                        selectedTab = item.id
                    }
                } label: {
                    tabLabel(for: item)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(selectedTab == item.id ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.xs)
        .padding(.vertical, 6)
        .background {
            Capsule(style: .continuous)
                .fill(DesignSystem.Colors.backgroundCard)
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(DesignSystem.Colors.borderSubtle, lineWidth: 0.8)
                }
        }
        .shadow(color: Color.black.opacity(0.26), radius: 14, x: 0, y: 8)
    }

    private func tabLabel(for item: Item) -> some View {
        let isSelected = selectedTab == item.id

        return VStack(spacing: 3) {
            ReFocusTabMark(kind: item.mark, isSelected: isSelected, size: 23)

            Text(item.title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                .fontWeight(isSelected ? .semibold : .medium)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 50)
        .padding(.horizontal, 6)
        .contentShape(Capsule(style: .continuous))
    }

    private struct Item: Identifiable {
        let id: Int
        let title: String
        let mark: ReFocusTabMark.Kind
    }
}

// MARK: - Onboarding Flow

struct OnboardingFlowView: View {
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var supabaseManager = SupabaseManager.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @Environment(\.scenePhase) private var scenePhase
    let onComplete: () -> Void

    @State private var currentStep = 0
    @State private var isRequesting = false
    @State private var showingPaywall = false
    @State private var onboardingAppliedPresetPack: WebsitePresetPack?
    @State private var onboardingAppliedPresetDomainCount = 0
    @State private var onboardingAddingPresetPackID: String?

    private let totalSteps = 5
    private let stepTitles = ["Sites", "Mac and iPhone", "Apps", "Safari", "Start"]

    init(initialStep: Int = 0, onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
        _currentStep = State(initialValue: max(0, min(initialStep, 4)))
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                onboardingProgressHeader

                TabView(selection: $currentStep) {
                    welcomeStep.tag(0)
                    syncStep.tag(1)
                    screenTimeStep.tag(2)
                    safariStep.tag(3)
                    readyStep.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentStep)
            }
        }
        .interactiveDismissDisabled()
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .onChange(of: premiumManager.isPremium) { _, isPremium in
            if isPremium {
                withAnimation { currentStep = 2 }
            }
        }
        // Refresh Safari blocker status when the user returns from Settings —
        // otherwise the "Turn on Safari" steps never notice the toggle flipped.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                contentBlocker.checkBlockerStatus()
            }
        }
    }

    private var onboardingProgressHeader: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ReFocusBrandIcon(size: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text("Re:Focus")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                Text(onboardingHeaderTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            }

            Spacer()

            Text(onboardingHeaderSubtitle)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
        .padding(.horizontal, DesignSystem.Spacing.xl)
        .padding(.top, DesignSystem.Spacing.xl)
        .refocusReadablePage(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
    }

    private var onboardingHeaderTitle: String {
        switch currentStep {
        case 0:
            return "Sites"
        case 1:
            return "Plan"
        case 2:
            return "Apps"
        case 3:
            return "Safari"
        default:
            return "Start"
        }
    }

    private var onboardingHeaderSubtitle: String {
        switch currentStep {
        case 0:
            return "Add sites"
        case 1:
            return "Yearly plan"
        case 2:
            return blockEnforcementManager.isScreenTimeAuthorized ? "On" : "Optional"
        case 3:
            return contentBlocker.isEnabled ? "On" : "Turn on Safari"
        default:
            return hasAnyOnboardingBlockers ? "Start Focus" : "Choose"
        }
    }

    private func onboardingPage<Content: View, Actions: View>(
        eyebrow: String,
        title: String,
        subtitle: String,
        icon: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        HStack(spacing: DesignSystem.Spacing.sm) {
                            Image(systemName: icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .frame(width: 28, height: 28)
                                .background {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                                        .fill(DesignSystem.Colors.backgroundElevated)
                                }

                            Text(eyebrow)
                                .font(DesignSystem.Typography.captionMedium)
                                .foregroundStyle(DesignSystem.Colors.textMuted)
                        }

                        Text(title)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(subtitle)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, DesignSystem.Spacing.md)

                    content()
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.vertical, DesignSystem.Spacing.xl)
            }

            VStack(spacing: DesignSystem.Spacing.md) {
                actions()
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.bottom, DesignSystem.Spacing.xxl)
        }
        .refocusReadablePage(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
    }

    // MARK: - Welcome Step

    private var welcomeStep: some View {
        onboardingPage(
            eyebrow: "Start",
            title: "Add sites",
            subtitle: "Start with the sites you keep opening. You can add more later.",
            icon: ReFocusIconography.Setup.policyPlan
        ) {
            onboardingWebsitePresetPacksSection
        } actions: {
            Button {
                if websiteSyncManager.blockedWebsites.isEmpty {
                    finishOnboarding(tab: "blocks", screen: "websites")
                } else {
                    withAnimation { currentStep = 1 }
                }
            } label: {
                Text(websiteSyncManager.blockedWebsites.isEmpty ? "Add websites" : "Continue")
            }
            .buttonStyle(.primary)

            Button {
                withAnimation { currentStep = 1 }
            } label: {
                Text("Skip for now")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
        }
    }

    // MARK: - Sync Step

    private var syncStep: some View {
        onboardingPage(
            eyebrow: "Yearly plan",
            title: premiumManager.isPremium ? "Sign in once" : "Saved sites",
            subtitle: premiumManager.isPremium ? "Saved sites on Mac and iPhone." : "$99/year. Add sites once.",
            icon: ReFocusIconography.Setup.paidSync
        ) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                    ReFocusSharedListObject(size: 82, tone: premiumManager.isPremium ? .synced : .idle)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Annual")
                            .font(DesignSystem.Typography.headline)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(premiumManager.isPremium ? "Use one account." : "$99/year. Sites on Mac and iPhone.")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                Text("Apps stay on each device.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .setupCard()
        } actions: {
            Button {
                if premiumManager.isPremium {
                    withAnimation { currentStep = 2 }
                } else {
                    showingPaywall = true
                }
            } label: {
                Text(premiumManager.isPremium ? "Continue" : "See yearly plan")
            }
            .buttonStyle(.primary)

            if !premiumManager.isPremium {
                Button {
                    withAnimation { currentStep = 2 }
                } label: {
                    Text("Skip for now")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }
        }
    }

    private func setupRow(
        icon: String,
        title: String,
        detail: String,
        badge: String,
        badgeColor: Color = DesignSystem.Colors.accent
    ) -> some View {
        setupRow(
            title: title,
            detail: detail,
            badge: badge,
            badgeColor: badgeColor
        ) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
    }

    private func setupRow<IconContent: View>(
        title: String,
        detail: String,
        badge: String,
        badgeColor: Color = DesignSystem.Colors.accent,
        @ViewBuilder icon: () -> IconContent
    ) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            icon()
                .frame(width: 42, height: 30, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.sm) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: DesignSystem.Spacing.xs)

                    Text(badge)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                }

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Screen Time Step

    private var screenTimeStep: some View {
        onboardingPage(
            eyebrow: "iPhone apps",
            title: "Apps on iPhone",
            subtitle: "Websites work without app picks.",
            icon: ReFocusIconography.Setup.screenTime
        ) {
            VStack(spacing: DesignSystem.Spacing.sm) {
                setupRow(
                    icon: blockEnforcementManager.isScreenTimeAuthorized ? ReFocusIconography.Setup.platformProtection : ReFocusIconography.Setup.screenTime,
                    title: "Screen Time",
                    detail: blockEnforcementManager.isScreenTimeAuthorized ? "App blocking is on." : "Turn on only for app blocking.",
                    badge: blockEnforcementManager.isScreenTimeAuthorized ? "On" : "Optional",
                    badgeColor: blockEnforcementManager.isScreenTimeAuthorized ? DesignSystem.Colors.success : DesignSystem.Colors.accent
                )
                setupRow(
                    icon: ReFocusIconography.Setup.websitePolicy,
                    title: "Sites",
                    detail: "Saved sites do not need app picks.",
                    badge: "Separate"
                )
            }
            .setupCard()
        } actions: {
                if !blockEnforcementManager.isScreenTimeAuthorized {
                    Button {
                        requestScreenTime()
                    } label: {
                        if isRequesting {
                            ProgressView().tint(.white)
                        } else {
                            Text("Turn on Screen Time")
                        }
                    }
                    .buttonStyle(.primary)
                    .disabled(isRequesting)
                }

                Button {
                    withAnimation { currentStep = 3 }
                } label: {
                    Text(blockEnforcementManager.isScreenTimeAuthorized ? "Continue" : "Skip apps")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(blockEnforcementManager.isScreenTimeAuthorized ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
                }
        }
    }

    // MARK: - Safari Step

    private var safariStep: some View {
        onboardingPage(
            eyebrow: "Safari",
            title: contentBlocker.isEnabled ? "Safari is on" : "Turn on Safari",
            subtitle: contentBlocker.isEnabled ? "Saved sites can block during Focus." : "Enable ReFocus once to block saved sites.",
            icon: contentBlocker.isEnabled ? ReFocusIconography.Setup.platformProtection : ReFocusIconography.Setup.safari
        ) {
            VStack(spacing: DesignSystem.Spacing.sm) {
                setupRow(
                    icon: contentBlocker.isEnabled ? "checkmark.circle.fill" : "puzzlepiece.extension",
                    title: "Safari",
                    detail: contentBlocker.isEnabled ? "Saved sites can block during Focus." : "Settings > Apps > Safari > Extensions.",
                    badge: contentBlocker.isEnabled ? "On" : "Manual",
                    badgeColor: contentBlocker.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.accent
                )
                setupRow(
                    icon: ReFocusIconography.Setup.websitePolicy,
                    title: "Sites",
                    detail: "Saved on Mac and iPhone.",
                    badge: "Shared"
                )
            }
            .setupCard()
        } actions: {
            if contentBlocker.isEnabled {
                Button {
                    withAnimation { currentStep = 4 }
                } label: {
                    Text("Continue")
                }
                .buttonStyle(.primary)
            } else {
                Button {
                    // App-Prefs: is a private scheme (undeclared, so canOpenURL
                    // is always false — and declaring it risks App Store
                    // rejection). Open Settings honestly and let the row copy
                    // spell out the real path: Apps > Safari > Extensions.
                    if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(settingsURL)
                    }
                } label: {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "arrow.up.forward.app")
                        Text("Open Settings")
                    }
                }
                .buttonStyle(.primary)

                Button {
                    withAnimation { currentStep = 4 }
                } label: {
                    Text("Skip for now")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }
        }
        .onAppear {
            contentBlocker.checkBlockerStatus()
        }
    }

    private var onboardingWebsitePresetPacksSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Quick add")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Choose a starter list. Edit anytime.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let onboardingAppliedPresetPack {
                setupRow(
                    icon: "checkmark.circle.fill",
                    title: "\(onboardingAppliedPresetPack.title) saved",
                    detail: "\(onboardingAppliedPresetDomainCount) sites saved for Focus.",
                    badge: "Saved",
                    badgeColor: DesignSystem.Colors.success
                )
            }

            ForEach(Array(WebsitePresetPack.starterPacks.prefix(3))) { preset in
                onboardingPresetPackRow(preset)
            }
        }
        .setupCard()
    }

    private func onboardingPresetPackRow(_ preset: WebsitePresetPack) -> some View {
        let missingDomains = missingOnboardingDomains(for: preset)
        let isAddingThisPack = onboardingAddingPresetPackID == preset.id

        return HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 34)

            VStack(alignment: .leading, spacing: 4) {
                Text(preset.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(preset.subtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(preset.domains.count) sites")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                addOnboardingPresetPack(preset)
            } label: {
                if isAddingThisPack {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text(missingDomains.isEmpty ? "Added" : "Add")
                        .font(DesignSystem.Typography.captionMedium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(missingDomains.isEmpty || onboardingAddingPresetPackID != nil)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    // MARK: - Ready Step

    private var readyStep: some View {
        onboardingPage(
            eyebrow: onboardingReadyEyebrow,
            title: onboardingReadyPageTitle,
            subtitle: onboardingReadyPageSubtitle,
            icon: ReFocusIconography.Setup.runtimeProof
        ) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                    onboardingReadyHeroIcon

                    VStack(alignment: .leading, spacing: 4) {
                        Text(onboardingReadySummaryTitle)
                            .font(DesignSystem.Typography.headline)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(onboardingReadySummaryDetail)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }
                .padding(DesignSystem.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                }

                Text(onboardingReadySupportDetail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DesignSystem.Spacing.md)
            }
        } actions: {
            Button {
                runOnboardingReadyPrimaryAction()
            } label: {
                Text(onboardingReadyPrimaryActionTitle)
            }
            .buttonStyle(.primary)

            // Escape hatch: with saved sites but Safari still off, the primary
            // action loops back to the Safari step — without this, first-run
            // setup can never complete (dismiss is disabled). The main app
            // surfaces its own "Turn on Safari" recovery banner, so finishing
            // now is safe.
            if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled {
                Button {
                    finishOnboarding(tab: "focus")
                } label: {
                    Text("Skip for now")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }
        }
        .onAppear {
            contentBlocker.checkBlockerStatus()
        }
    }

    private var onboardingReadyTotal: Int { 5 }

    private var onboardingReadyCount: Int {
        var count = 0
        if blockEnforcementManager.isScreenTimeAuthorized { count += 1 }
        if hasLocalAppTargets { count += 1 }
        if !websiteSyncManager.blockedWebsites.isEmpty { count += 1 }
        if contentBlocker.isEnabled { count += 1 }
        if hasPaidDeviceSync { count += 1 }
        return count
    }

    private var onboardingReadyColor: Color {
        onboardingReadyCount == onboardingReadyTotal ? DesignSystem.Colors.success : DesignSystem.Colors.warning
    }

    private var onboardingReadyEyebrow: String {
        if !hasAnyOnboardingBlockers { return "Choose" }
        if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled { return "Next step" }
        return "Start"
    }

    private var onboardingReadyPageTitle: String {
        if !hasAnyOnboardingBlockers { return "Choose what to block" }
        if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled { return "Turn on Safari" }
        return "Start one focus"
    }

    private var onboardingReadyPageSubtitle: String {
        if !hasAnyOnboardingBlockers { return "Choose what to block." }
        if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled { return "So saved sites can block during Focus." }
        return "Start a short Focus."
    }

    private var hasLocalAppTargets: Bool {
        blockEnforcementManager.localAppSelection.hasSelections
    }

    private var hasAnyOnboardingBlockers: Bool {
        hasLocalAppTargets || !websiteSyncManager.blockedWebsites.isEmpty
    }

    private var onboardingBlockListTitle: String {
        if !hasAnyOnboardingBlockers { return "What blocks" }

        let appCount = blockEnforcementManager.localAppSelection.totalCount
        let siteCount = websiteSyncManager.blockedWebsites.count

        if appCount > 0 && siteCount > 0 {
            return "\(appCount + siteCount) blocker\(appCount + siteCount == 1 ? "" : "s")"
        }

        if appCount > 0 {
            return "\(appCount) app\(appCount == 1 ? "" : "s")"
        }

        return "\(siteCount) site\(siteCount == 1 ? "" : "s")"
    }

    private var onboardingBlockListDetail: String {
        if !hasAnyOnboardingBlockers {
            return "Choose what to block."
        }

        if hasLocalAppTargets && !websiteSyncManager.blockedWebsites.isEmpty {
            return "Selected for Focus."
        }

        if hasLocalAppTargets {
            return "Selected on iPhone."
        }

        return "Saved sites."
    }

    private var onboardingBlockListBadge: String {
        hasAnyOnboardingBlockers ? "Selected" : "Choose"
    }

    private var onboardingReadySummaryTitle: String {
        if !hasAnyOnboardingBlockers { return "Nothing selected" }
        return onboardingBlockListTitle
    }

    private var onboardingReadySummaryDetail: String {
        if !hasAnyOnboardingBlockers {
            return "Choose what to block."
        }

        if hasLocalAppTargets && websiteSyncManager.blockedWebsites.isEmpty {
            return "Start Focus on iPhone."
        }

        if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled {
            return "Turn on Safari first."
        }

        if !premiumManager.isPremium {
            return "Start here. Mac can wait."
        }

        if !hasPaidDeviceSync {
            return "Start here. Mac can wait."
        }

        return "Start Focus now."
    }

    private var onboardingReadySupportDetail: String {
        if !hasAnyOnboardingBlockers {
            return "Add sites or apps first."
        }

        if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled {
            return "Safari is the only setup left."
        }

        if !websiteSyncManager.blockedWebsites.isEmpty && !premiumManager.isPremium {
            return "Yearly plan adds Mac and iPhone."
        }

        if !hasPaidDeviceSync && !websiteSyncManager.blockedWebsites.isEmpty {
            return "Start here. Mac can wait."
        }

        return "Change sites and apps anytime."
    }

    @ViewBuilder
    private var onboardingReadyHeroIcon: some View {
        if hasAnyOnboardingBlockers {
            onboardingBlockListIcon(size: 34)
        } else {
            ReFocusBrandIcon(size: 52, style: .proof)
        }
    }

    @ViewBuilder
    private func onboardingBlockListIcon(size: CGFloat) -> some View {
        ReFocusTargetSummaryMark(
            kind: .blocklist,
            count: blockEnforcementManager.localAppSelection.totalCount + websiteSyncManager.blockedWebsites.count,
            size: size,
            tint: hasAnyOnboardingBlockers ? DesignSystem.Colors.brand : DesignSystem.Colors.textTertiary
        )
    }

    @ViewBuilder
    private var onboardingAppBlockingIcon: some View {
        if hasLocalAppTargets {
            ReFocusTargetSummaryMark(
                kind: .apps,
                count: blockEnforcementManager.localAppSelection.totalCount,
                size: 24,
                tint: DesignSystem.Colors.textTertiary
            )
        } else {
            Image(systemName: blockEnforcementManager.isScreenTimeAuthorized ? ReFocusIconography.Setup.platformProtection : ReFocusIconography.Setup.screenTime)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
    }

    private var hasPaidDeviceSync: Bool {
        premiumManager.isPremium &&
            supabaseManager.isAuthenticated &&
            deviceRegistry.currentDeviceIsRegistered &&
            deviceRegistry.hasRecentlySeenOtherDevice &&
            deviceRegistry.hasRecentWebsitePolicyMatch &&
            !deviceRegistry.hasRecentWebsitePolicyMismatch &&
            !websiteSyncManager.blockedWebsites.isEmpty
    }

    private var onboardingSyncReadinessDetail: String {
        if hasPaidDeviceSync {
            return "Saved sites on Mac and iPhone."
        }

        if !premiumManager.isPremium {
            return "$99/year. Sites on Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once."
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Save iPhone."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Update saved sites."
        }

        if deviceRegistry.hasOtherDevices {
            return "Open ReFocus on Mac to refresh."
        }

        return "Open ReFocus on Mac."
    }

    private var onboardingReadyPrimaryActionTitle: String {
        if !hasAnyOnboardingBlockers { return "Choose what to block" }

        if !websiteSyncManager.blockedWebsites.isEmpty {
            if !contentBlocker.isEnabled { return "Turn on Safari" }
        }

        return "Start Focus"
    }

    private var onboardingReadyNextDetail: String {
        if onboardingReadyCount == onboardingReadyTotal {
            return "Start Focus anytime."
        }

        if !hasAnyOnboardingBlockers {
            return "Choose what to block."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Start Focus anytime."
        }

        if !contentBlocker.isEnabled {
            return "Turn on Safari for saved sites."
        }

        if !premiumManager.isPremium {
            return "$99/year. Sites on Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated || !hasPaidDeviceSync {
            return "Sign in once."
        }

        return "Start Focus anytime."
    }

    // MARK: - Actions

    private func runOnboardingReadyPrimaryAction() {
        if !hasAnyOnboardingBlockers {
            finishOnboarding(tab: "blocks")
            return
        }

        if !websiteSyncManager.blockedWebsites.isEmpty {
            if !contentBlocker.isEnabled {
                withAnimation { currentStep = 3 }
                return
            }
        }

        finishOnboarding(tab: "focus", screen: "runtime-proof-test")
    }

    private func finishOnboarding(tab: String? = nil, screen: String? = nil) {
        onComplete()

        guard tab != nil || screen != nil else {
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: navigationUserInfo(tab: tab, screen: screen)
            )
        }
    }

    private func navigationUserInfo(tab: String?, screen: String?) -> [AnyHashable: Any] {
        var userInfo: [AnyHashable: Any] = [:]
        if let tab { userInfo[ReFocusDeepLinkKey.tab] = tab }
        if let screen { userInfo[ReFocusDeepLinkKey.screen] = screen }
        return userInfo
    }

    private func requestScreenTime() {
        isRequesting = true
        Task {
            do {
                try await blockEnforcementManager.requestScreenTimeAuthorization()
            } catch {
                print("Screen Time authorization failed: \(error)")
            }
            isRequesting = false
        }
    }

    private func addOnboardingPresetPack(_ preset: WebsitePresetPack) {
        let domainsToAdd = missingOnboardingDomains(for: preset)
        guard !domainsToAdd.isEmpty else { return }

        onboardingAddingPresetPackID = preset.id

        Task {
            for domain in domainsToAdd {
                _ = try? await websiteSyncManager.addWebsite(domain)
            }

            onboardingAppliedPresetPack = preset
            onboardingAppliedPresetDomainCount = domainsToAdd.count
            onboardingAddingPresetPackID = nil
        }
    }

    private func missingOnboardingDomains(for preset: WebsitePresetPack) -> [String] {
        let existingDomains = Set(websiteSyncManager.blockedWebsites.map(\.domain))
        return preset.domains.filter { !existingDomains.contains($0) }
    }

}

private extension View {
    func setupCard() -> some View {
        self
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
}
#endif

// MARK: - macOS Layout

#if os(macOS)
struct MacContentView: View {
    @State private var showingOnboarding = false
    @State private var onboardingInitialStep = 0
    @ObservedObject private var modeManager = FocusModeManager.shared
    @ObservedObject private var scheduleManager = ScheduleManager.shared
    @AppStorage("macFocusViewMode") private var focusViewMode: String = "Timer"
    @AppStorage("macHasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("macOnboardingInitialStepOverride") private var onboardingInitialStepOverride = -1
    @AppStorage("macSelectedSection") private var selectedSectionRaw: String = MacSection.focus.rawValue
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var syncSignInStartsInRecoveryPreview = false
    @State private var didApplyQALaunchNavigation = false

    enum MacSection: String, CaseIterable, Identifiable {
        case focus = "Focus"
        case apps = "Mac Apps"
        case websites = "Websites"
        case stats = "Activity"
        case settings = "Settings"

        var id: String { rawValue }

        var displayTitle: String {
            switch self {
            case .focus:
                return "Focus"
            case .apps:
                return "Apps"
            case .websites:
                return "Sites"
            case .stats:
                return "Activity"
            case .settings:
                return "Settings"
            }
        }
    }

    private var selectedSection: MacSection {
        get {
            if selectedSectionRaw == "Stats" { return .stats }
            if selectedSectionRaw == "Apps" { return .apps }
            if selectedSectionRaw == "Sites" || selectedSectionRaw == "Saved sites" { return .websites }
            return MacSection(rawValue: selectedSectionRaw) ?? .focus
        }
    }

    /// Mac chrome keeps one ReFocus accent; routines and schedules should not repaint navigation.
    private var accentColor: Color {
        DesignSystem.Colors.accent
    }

    var body: some View {
        HStack(spacing: 0) {
            // Custom sidebar (no NavigationSplitView overlay)
            VStack(spacing: 5) {
                ForEach(MacSection.allCases) { section in
                    SidebarButton(
                        section: section,
                        isSelected: selectedSection == section,
                        accentColor: accentColor
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if section == .focus {
                                focusViewMode = FocusViewMode.timer.rawValue
                            }
                            selectedSectionRaw = section.rawValue
                        }
                    }
                }
                Spacer()
            }
            .padding(.top, 14)
            .padding(.horizontal, 10)
            .frame(width: 220)
            .background(DesignSystem.Colors.backgroundSubtle)
            .animation(.easeInOut(duration: 0.2), value: accentColor)

            // Detail view
            Group {
                switch selectedSection {
                case .focus:
                    MacFocusView(viewModeBinding: $focusViewMode)
                case .apps:
                    MacAppsView()
                case .websites:
                    MacWebsitesView()
                case .stats:
                    StatsView()
                case .settings:
                    NavigationStack {
                        SettingsView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DesignSystem.Colors.background)
        }
        .tint(accentColor)
        .animation(.easeInOut(duration: 0.3), value: accentColor)
        .onAppear {
            resetFocusEntryToTimerIfNeeded()
            applyQALaunchNavigationIfNeeded()

            if (0..<4).contains(onboardingInitialStepOverride) {
                onboardingInitialStep = onboardingInitialStepOverride
                showingOnboarding = true
                onboardingInitialStepOverride = -1
                consumePendingNavigationRequest()
                return
            }

            let hasPendingNavigation = hasPendingNavigationRequest()

            if !hasCompletedOnboarding && !hasPendingNavigation {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onboardingInitialStep = 0
                    showingOnboarding = true
                }
            }
            consumePendingNavigationRequest()
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
        .sheet(isPresented: $showingOnboarding) {
            MacOnboardingView(initialStep: onboardingInitialStep) { targetSection in
                showingOnboarding = false
                hasCompletedOnboarding = true
                selectedSectionRaw = targetSection.rawValue
            }
            .id(onboardingInitialStep)
            .frame(width: 760, height: 620)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet(startsInSyncRecoveryForQA: syncSignInStartsInRecoveryPreview)
        }
    }

    private func applyQALaunchNavigationIfNeeded() {
        #if DEBUG
        guard !didApplyQALaunchNavigation, let route = ReFocusQALaunchRoute.current else {
            return
        }

        didApplyQALaunchNavigation = true
        hasCompletedOnboarding = true
        ReFocusQALaunchRoute.clearStoredRoute()
        if !route.usesConnectedDevicesPreview {
            UserDefaults.standard.removeObject(forKey: "refocus.qa.connectedDevicesPreview")
        }

        if let section = section(for: route.screen ?? route.tab ?? route.modal) {
            selectedSectionRaw = section.rawValue
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            let notification = Notification(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: route.tab as Any,
                    ReFocusDeepLinkKey.screen: route.screen as Any,
                    ReFocusDeepLinkKey.modal: route.modal as Any
                ]
            )

            handleNavigationRequest(notification)
            NotificationCenter.default.post(notification)
        }
        #endif
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        updateFocusModeForRoute(tab: tab, screen: screen, modal: modal)

        if let section = section(for: screen ?? tab ?? modal) {
            selectedSectionRaw = section.rawValue
        }

        switch screen {
        case "focus-safari-off", "focus-saved-sites":
            prepareSavedSitesPreviewForQA()
            focusViewMode = FocusViewMode.timer.rawValue
            selectedSectionRaw = MacSection.focus.rawValue
        case "onboarding", "setup":
            showOnboarding(step: 0)
        case "onboarding-sync", "setup-sync", "sync-setup":
            showOnboarding(step: 1)
        case "onboarding-apps", "setup-apps", "apps-setup":
            showOnboarding(step: 2)
        case "first-session-setup-saved-sites", "onboarding-ready-saved-sites", "setup-ready-saved-sites":
            prepareSavedSitesPreviewForQA()
            showOnboarding(step: 3)
        case "onboarding-ready", "setup-ready", "ready-setup", "first-session-setup":
            showOnboarding(step: 3)
        case "websites-starter-lists", "website-starter-lists", "starter-lists":
            prepareStarterListsPreviewForQA()
            selectedSectionRaw = MacSection.websites.rawValue
        case "websites-unpaid", "website-unpaid", "websites-empty-unpaid", "website-empty-unpaid":
            prepareUnpaidPaywallPreviewForQA()
            selectedSectionRaw = MacSection.websites.rawValue
        case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid":
            prepareUnpaidPaywallPreviewForQA()
            showingPaywall = true
        case "paywall", "upgrade":
            showingPaywall = true
        case "sync", "signin", "sign-in":
            syncSignInStartsInRecoveryPreview = false
            openPaidSyncSignIn()
        case "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
            prepareSyncSignInRecoveryPreviewForQA()
            syncSignInStartsInRecoveryPreview = true
            showingSyncSignIn = true
        case "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            prepareSyncRecoveryPreviewForQA()
        case "connected-devices-empty":
            prepareConnectedDevicesEmptyPreviewForQA()
        case "connected-devices", "device-management", "settings-connected-devices":
            prepareConnectedDevicesPreviewForQA()
        case "premium-billing", "premium-settings", "subscription", "billing":
            preparePremiumSettingsPreviewForQA()
        case "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check":
            prepareProtectionDiagnosticsPreviewForQA()
        default:
            break
        }

        switch modal {
        case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid":
            prepareUnpaidPaywallPreviewForQA()
            showingPaywall = true
        case "paywall", "upgrade":
            showingPaywall = true
        case "sync", "signin", "sign-in":
            syncSignInStartsInRecoveryPreview = false
            openPaidSyncSignIn()
        case "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
            prepareSyncSignInRecoveryPreviewForQA()
            syncSignInStartsInRecoveryPreview = true
            showingSyncSignIn = true
        default:
            break
        }
    }

    private func openPaidSyncSignIn() {
        if PremiumManager.shared.isPremium {
            showingSyncSignIn = true
        } else {
            showingPaywall = true
        }
    }

    private func resetFocusEntryToTimerIfNeeded() {
        if selectedSection == .focus {
            focusViewMode = FocusViewMode.timer.rawValue
        }
    }

    private func updateFocusModeForRoute(tab: String?, screen: String?, modal: String?) {
        let route = screen ?? modal ?? tab

        if isExplicitScheduleRoute(route) {
            focusViewMode = FocusViewMode.schedule.rawValue
        } else if isTimerFirstFocusRoute(route) {
            focusViewMode = FocusViewMode.timer.rawValue
        }
    }

    private func isTimerFirstFocusRoute(_ route: String?) -> Bool {
        switch route {
        case "focus", "timer", "duration", "duration-picker", "durationpicker",
             "focus-safari-off", "focus-saved-sites",
             "mode", "modes", "focus-mode", "focus-modes", "focusmodes", "mode-picker",
             "new-mode", "add-mode", "mode-editor", "focus-mode-editor",
             "blocking-editor", "block-editor", "mac-blocking-editor",
             "runtime-proof-test", "proof-test", "test-focus",
             "active-session", "start-session":
            return true
        default:
            return false
        }
    }

    private func isExplicitScheduleRoute(_ route: String?) -> Bool {
        switch route {
        case "schedule", "schedules", "schedule-list", "schedule-manager",
             "new-schedule", "add-schedule", "schedule-editor",
             "smart-scheduling", "smart-schedule", "schedule-insights":
            return true
        default:
            return false
        }
    }

    private func section(for value: String?) -> MacSection? {
        switch value {
        case "focus", "timer", "focus-safari-off", "focus-saved-sites", "schedule", "duration", "duration-picker", "mode", "modes", "focus-mode", "focus-modes", "new-mode", "add-mode", "mode-editor", "focus-mode-editor", "schedules", "schedule-list", "schedule-manager", "new-schedule", "add-schedule", "schedule-editor", "smart-scheduling", "blocking-editor", "block-editor", "mac-blocking-editor", "runtime-proof-test", "proof-test", "test-focus", "active-session", "start-session", "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation", "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit":
            return .focus
        case "blocks", "protection", "apps", "app-picker", "mac-app-picker":
            return .apps
        case "websites", "websites-starter-lists", "website-starter-lists", "starter-lists", "websites-unpaid", "website-unpaid", "websites-empty-unpaid", "website-empty-unpaid", "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            return .websites
        case "stats", "activity", "activity-saved-sites", "stats-saved-sites", "activity-ready-targets":
            return .stats
        case "settings", "account", "social", "accountability", "family", "family-plan", "friends", "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry", "connected-devices", "connected-devices-empty", "device-management", "settings-connected-devices", "premium-billing", "premium-settings", "subscription", "billing", "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid", "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check", "hardmode", "hard-mode", "strict", "strict-mode", "regret", "regret-prevention", "regret-windows", "custom-regret-window":
            return .settings
        default:
            return nil
        }
    }

    private func showOnboarding(step: Int) {
        onboardingInitialStep = max(0, min(step, 3))
        showingOnboarding = true
    }

    private func prepareSyncRecoveryPreviewForQA() {
        #if DEBUG
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func prepareSavedSitesPreviewForQA() {
        #if DEBUG
        focusViewMode = FocusViewMode.timer.rawValue
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        #endif
    }

    private func prepareStarterListsPreviewForQA() {
        #if DEBUG
        WebsiteSyncManager.shared.seedEmptyWebsitesForConnectedDevicesQA()
        #endif
    }

    private func prepareSyncSignInRecoveryPreviewForQA() {
        #if DEBUG
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func prepareConnectedDevicesPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(true, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func prepareConnectedDevicesEmptyPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(true, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedEmptyWebsitesForConnectedDevicesQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func preparePremiumSettingsPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(false, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(true, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA(includePolicyMismatch: false)
        #endif
    }

    private func prepareUnpaidPaywallPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(false, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedForcedUnpaidAccessForQA()
        #endif
    }

    private func prepareProtectionDiagnosticsPreviewForQA() {
        #if DEBUG
        UserDefaults.standard.set(true, forKey: "refocus.qa.connectedDevicesPreview")
        UserDefaults.standard.set(false, forKey: "refocus.qa.premiumSettingsPreview")
        PremiumManager.shared.seedPreviewPremiumAccessForQA()
        SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
        WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
        WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
        DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        #endif
    }

    private func consumePendingNavigationRequest() {
        let defaults = UserDefaults.standard
        let tab = defaults.string(forKey: ReFocusDeepLinkKey.pendingTab)
        let screen = defaults.string(forKey: ReFocusDeepLinkKey.pendingScreen)
        let modal = defaults.string(forKey: ReFocusDeepLinkKey.pendingModal)

        guard tab != nil || screen != nil || modal != nil else {
            return
        }

        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingTab)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingScreen)
        defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingModal)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            let notification = Notification(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: tab as Any,
                    ReFocusDeepLinkKey.screen: screen as Any,
                    ReFocusDeepLinkKey.modal: modal as Any
                ]
            )

            handleNavigationRequest(notification)
            NotificationCenter.default.post(notification)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: tab as Any,
                    ReFocusDeepLinkKey.screen: screen as Any,
                    ReFocusDeepLinkKey.modal: modal as Any
                ]
            )
        }
    }

    private func hasPendingNavigationRequest() -> Bool {
        let defaults = UserDefaults.standard
        return defaults.string(forKey: ReFocusDeepLinkKey.pendingTab) != nil
            || defaults.string(forKey: ReFocusDeepLinkKey.pendingScreen) != nil
            || defaults.string(forKey: ReFocusDeepLinkKey.pendingModal) != nil
    }
}

// MARK: - macOS Onboarding

struct MacOnboardingView: View {
    let initialStep: Int
    let onComplete: (MacContentView.MacSection) -> Void
    @State private var currentStep = 0
    @State private var showingPaywall = false
    @StateObject private var appBlocker = MacAppBlocker.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @State private var macOnboardingAppliedPresetPack: WebsitePresetPack?
    @State private var macOnboardingAppliedPresetDomainCount = 0
    @State private var macOnboardingAddingPresetPackID: String?

    private let totalSteps = 4
    private let stepTitles = ["Sites", "Mac and iPhone", "Apps", "Start"]

    init(initialStep: Int = 0, onComplete: @escaping (MacContentView.MacSection) -> Void) {
        let clampedStep = max(0, min(initialStep, 3))
        self.initialStep = clampedStep
        self.onComplete = onComplete
        _currentStep = State(initialValue: clampedStep)
    }

    var body: some View {
        HStack(spacing: 0) {
            setupSidebar

            Rectangle()
                .fill(DesignSystem.Colors.borderSubtle)
                .frame(width: 1)

            VStack(spacing: 0) {
                macProgressHeader

                Group {
                    switch currentStep {
                    case 0:
                        welcomeStep
                    case 1:
                        syncStep
                    case 2:
                        appsStep
                    default:
                        readyStep
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
        .background(DesignSystem.Colors.background)
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .onChange(of: premiumManager.isPremium) { _, isPremium in
            if isPremium {
                withAnimation { currentStep = 2 }
            }
        }
        .onChange(of: initialStep) { _, step in
            withAnimation(DesignSystem.Animation.standard) {
                currentStep = max(0, min(step, 3))
            }
        }
    }

    private var setupSidebar: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                ReFocusBrandIcon(size: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Re:Focus")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Mac and iPhone")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                setupSidebarItem(
                    icon: ReFocusIconography.Website.policy,
                    title: "Sites"
                )
                setupSidebarItem(
                    icon: ReFocusIconography.Setup.localApps,
                    title: "Apps"
                )
            }
            .padding(DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundSubtle)
            }

            Spacer()

            Text(stepTitles[currentStep])
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
        .padding(DesignSystem.Spacing.lg)
        .frame(width: 230, alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .leading)
        .background(DesignSystem.Colors.backgroundElevated)
    }

    private var macProgressHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(macOnboardingHeaderTitle)
                    .font(DesignSystem.Typography.headline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(macOnboardingHeaderSubtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer()
        }
        .padding(.horizontal, DesignSystem.Spacing.xl)
        .padding(.top, DesignSystem.Spacing.lg)
        .padding(.bottom, DesignSystem.Spacing.md)
    }

    private var macOnboardingHeaderTitle: String {
        switch currentStep {
        case 0:
            return "Sites"
        case 1:
            return "Plan"
        case 2:
            return "Apps"
        default:
            return "Start"
        }
    }

    private var macOnboardingHeaderSubtitle: String {
        switch currentStep {
        case 0:
            return "Add sites"
        case 1:
            return "Yearly plan"
        case 2:
            return "Optional"
        default:
            return "Start Focus"
        }
    }

    private var welcomeStep: some View {
        macOnboardingPage(
            eyebrow: "Start",
            title: "Add sites",
            subtitle: "Start with the sites you keep opening. You can add more later.",
            icon: ReFocusIconography.Setup.policyPlan
        ) {
            macOnboardingWebsitePresetPacksSection
        } actions: {
            primaryAction(hasWebsitePolicy ? "Continue" : "Add websites") {
                if hasWebsitePolicy {
                    withAnimation(DesignSystem.Animation.standard) { currentStep = 1 }
                } else {
                    onComplete(.websites)
                }
            }

            secondaryAction("Skip for now") {
                withAnimation(DesignSystem.Animation.standard) { currentStep = 1 }
            }
        }
    }

    private var syncStep: some View {
        macOnboardingPage(
            eyebrow: "Yearly plan",
            title: premiumManager.isPremium ? "Sign in once" : "Saved sites",
            subtitle: premiumManager.isPremium ? "Saved sites on Mac and iPhone." : "$99/year. Add sites once.",
            icon: ReFocusIconography.Setup.paidSync
        ) {
            VStack(spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                        ReFocusLinkMark(size: 54, tone: .idle)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Annual")
                                .font(DesignSystem.Typography.headline)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)

                            Text(premiumManager.isPremium ? "Use one account." : "$99/year. Sites on Mac and iPhone.")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)
                    }

                    Text("Apps stay on Mac.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .setupPanel()
            }
        } actions: {
            primaryAction(premiumManager.isPremium ? "Continue" : "See yearly plan") {
                if premiumManager.isPremium {
                    withAnimation(DesignSystem.Animation.standard) { currentStep = 2 }
                } else {
                    showingPaywall = true
                }
            }

            if !premiumManager.isPremium {
                secondaryAction("Skip for now") {
                    withAnimation(DesignSystem.Animation.standard) { currentStep = 2 }
                }
            }
        }
    }

    private var macOnboardingWebsitePresetPacksSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Quick add")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Choose a starter list. Edit anytime.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let macOnboardingAppliedPresetPack {
                setupRow(
                    icon: "checkmark.circle.fill",
                    title: "\(macOnboardingAppliedPresetPack.title) saved",
                    detail: "\(macOnboardingAppliedPresetDomainCount) sites saved for Focus.",
                    badge: "Saved",
                    badgeColor: DesignSystem.Colors.success
                )
            }

            ForEach(Array(WebsitePresetPack.starterPacks.prefix(3))) { preset in
                macOnboardingPresetPackRow(preset)
            }
        }
        .setupPanel()
    }

    private func macOnboardingPresetPackRow(_ preset: WebsitePresetPack) -> some View {
        let missingDomains = missingMacOnboardingDomains(for: preset)
        let isAddingThisPack = macOnboardingAddingPresetPackID == preset.id

        return HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 34)

            VStack(alignment: .leading, spacing: 4) {
                Text(preset.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(preset.subtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(preset.domains.count) sites")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                addMacOnboardingPresetPack(preset)
            } label: {
                if isAddingThisPack {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text(missingDomains.isEmpty ? "Added" : "Add")
                        .font(DesignSystem.Typography.captionMedium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(missingDomains.isEmpty || macOnboardingAddingPresetPackID != nil)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var appsStep: some View {
        macOnboardingPage(
            eyebrow: "Mac apps",
            title: "Apps on Mac",
            subtitle: "Websites work without app picks.",
            icon: ReFocusIconography.Setup.localApps
        ) {
            VStack(spacing: DesignSystem.Spacing.sm) {
                setupRow(
                    icon: appBlocker.hasAccessibilityPermission ? "checkmark.circle.fill" : "hand.raised.fill",
                    title: "Accessibility",
                    detail: appBlocker.hasAccessibilityPermission ? "App blocking is on." : "Turn on only for app blocking.",
                    badge: appBlocker.hasAccessibilityPermission ? "On" : "Optional",
                    badgeColor: appBlocker.hasAccessibilityPermission ? DesignSystem.Colors.success : DesignSystem.Colors.caution
                )
                setupRow(
                    icon: ReFocusIconography.Setup.websitePolicy,
                    title: "Sites",
                    detail: "Saved sites do not need app picks.",
                    badge: "Separate"
                )
            }
            .setupPanel()
        } actions: {
            primaryAction("Continue") {
                withAnimation(DesignSystem.Animation.standard) { currentStep = 3 }
            }

            secondaryAction("Skip apps") {
                withAnimation(DesignSystem.Animation.standard) { currentStep = 3 }
            }
        }
    }

    private var readyStep: some View {
        macOnboardingPage(
            eyebrow: macReadyEyebrow,
            title: macReadyPageTitle,
            subtitle: macReadyPageSubtitle,
            icon: ReFocusIconography.Setup.runtimeProof
        ) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                    macReadyHeroIcon

                    VStack(alignment: .leading, spacing: 4) {
                        Text(macReadySummaryTitle)
                            .font(DesignSystem.Typography.headline)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(macReadySummaryDetail)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }
                .padding(DesignSystem.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                }

                DisclosureGroup {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        setupRow(
                            title: macBlockListTitle,
                            detail: macBlockListDetail,
                            badge: macHasAnyBlockingTargets ? "Selected" : "Choose",
                            badgeColor: macHasAnyBlockingTargets ? DesignSystem.Colors.success : DesignSystem.Colors.accent
                        ) {
                            macBlockListIcon(size: 26)
                        }
                        setupRow(
                            icon: hasMacWebsiteFilter ? ReFocusIconography.Website.networkFilter : ReFocusIconography.Website.networkSetup,
                            title: "Mac",
                            detail: hasMacWebsiteFilter ? "Saved sites block during Focus." : (hasWebsitePolicy ? "Turn on Mac for saved sites." : "Needed only after you save sites."),
                            badge: hasMacWebsiteFilter ? "On" : (hasWebsitePolicy ? "Setup" : "Optional")
                        )
                        setupRow(
                            icon: ReFocusIconography.Setup.paidSync,
                            title: "Saved sites",
                            detail: macSyncReadinessDetail,
                            badge: macSyncReadinessBadge
                        )
                        setupRow(
                            title: "Mac app blocking",
                            detail: hasMacAppPermission
                                ? (hasMacAppPolicy ? "\(appBlocker.blockedApps.count) Mac app\(appBlocker.blockedApps.count == 1 ? "" : "s") selected." : "Accessibility is on. Apps can be added anytime.")
                                : "Accessibility is needed only for Mac app blocking.",
                            badge: hasMacAppPolicy ? "Selected" : (hasMacAppPermission ? "Optional" : "Local")
                        ) {
                            macAppBlockingIcon
                        }
                    }
                    .padding(.top, DesignSystem.Spacing.sm)
                } label: {
                    Text("What's included")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
                .tint(DesignSystem.Colors.textSecondary)
                .padding(DesignSystem.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundSubtle)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                }
            }
        } actions: {
            primaryAction(macReadyPrimaryActionTitle) {
                onComplete(macReadyTargetSection)
            }
        }
    }

    private var hasMacAppPermission: Bool {
        appBlocker.hasAccessibilityPermission
    }

    private var hasMacAppPolicy: Bool {
        !appBlocker.blockedApps.isEmpty
    }

    private var hasWebsitePolicy: Bool {
        !websiteSyncManager.blockedWebsites.isEmpty
    }

    private var macHasAnyBlockingTargets: Bool {
        hasWebsitePolicy || hasMacAppPolicy
    }

    private var hasMacWebsiteFilter: Bool {
        networkManager.isEnabled
    }

    private var hasPaidDeviceSync: Bool {
            premiumManager.isPremium &&
            deviceRegistry.currentDeviceIsRegistered &&
            deviceRegistry.hasRecentlySeenOtherDevice &&
            deviceRegistry.hasRecentWebsitePolicyMatch &&
            !deviceRegistry.hasRecentWebsitePolicyMismatch &&
            hasWebsitePolicy
    }

    private var macReadyTotal: Int {
        5
    }

    private var macReadyCount: Int {
        [
            hasMacAppPermission,
            hasMacAppPolicy,
            hasWebsitePolicy,
            hasMacWebsiteFilter,
            hasPaidDeviceSync
        ].filter { $0 }.count
    }

    private var macReadyEyebrow: String {
        if !macHasAnyBlockingTargets { return "Choose" }
        if hasWebsitePolicy && !hasMacWebsiteFilter { return "Next step" }
        return "Start"
    }

    private var macReadyPageTitle: String {
        if !macHasAnyBlockingTargets { return "Choose what to block" }
        if hasWebsitePolicy && !hasMacWebsiteFilter { return "Turn on Mac" }
        return "Start one focus"
    }

    private var macReadyPageSubtitle: String {
        if !macHasAnyBlockingTargets { return "Choose what to block." }
        if hasWebsitePolicy && !hasMacWebsiteFilter { return "So saved sites can block during Focus." }
        return "Start a short Focus."
    }

    private var macSyncReadinessDetail: String {
        if hasPaidDeviceSync {
            return "Saved sites on Mac and iPhone."
        }

        if premiumManager.isPremium && deviceRegistry.currentDeviceIsRegistered && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Update saved sites."
        }

        if premiumManager.isPremium && deviceRegistry.currentDeviceIsRegistered && deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on iPhone."
        }

        if premiumManager.isPremium && deviceRegistry.currentDeviceIsRegistered && deviceRegistry.hasOtherDevices {
            return "Open ReFocus on iPhone to refresh."
        }

        if premiumManager.isPremium && deviceRegistry.currentDeviceIsRegistered {
            return "Open ReFocus on iPhone."
        }

        if premiumManager.isPremium {
            return "Sign in once."
        }

        return "$99/year. Sites on Mac and iPhone."
    }

    private var macSyncReadinessBadge: String {
        if hasPaidDeviceSync { return "Saved" }

        if !premiumManager.isPremium { return "Plan" }

        if premiumManager.isPremium && deviceRegistry.currentDeviceIsRegistered && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Update"
        }

        if premiumManager.isPremium && deviceRegistry.currentDeviceIsRegistered {
            return "Open"
        }

        return "Sign in"
    }

    private var macReadyTargetSection: MacContentView.MacSection {
        if !macHasAnyBlockingTargets {
            return .websites
        }

        if hasMacAppPolicy && !hasMacAppPermission {
            return .apps
        }

        if !hasWebsitePolicy {
            return .focus
        }

        if !hasWebsitePolicy || !hasMacWebsiteFilter {
            return .websites
        }

        if !hasPaidDeviceSync {
            return .settings
        }

        return .focus
    }

    private var macReadyPrimaryActionTitle: String {
        if !macHasAnyBlockingTargets { return "Choose what to block" }

        switch macReadyTargetSection {
        case .apps:
            return hasMacAppPolicy ? "Turn on apps" : "Choose apps"
        case .websites:
            return "Open sites"
        case .settings:
            return premiumManager.isPremium ? "Update saved sites" : "See yearly plan"
        case .focus:
            return "Start Focus"
        case .stats:
            return "Continue"
        }
    }

    private var macReadyNextDetail: String {
        if !macHasAnyBlockingTargets {
            return "Choose what to block."
        }

        if hasMacAppPolicy && !hasMacAppPermission {
            return "Turn on Accessibility for selected apps."
        }

        if !hasWebsitePolicy {
            return "Start Focus anytime."
        }

        if !hasMacWebsiteFilter {
            return "Turn on Mac for saved sites."
        }

        if !premiumManager.isPremium {
            return "$99/year. Sites on Mac and iPhone."
        }

        if !hasPaidDeviceSync {
            return "Sign in once."
        }

        return "Start Focus anytime."
    }

    private var macReadySummaryTitle: String {
        if !macHasAnyBlockingTargets { return "Nothing selected" }
        return macBlockListTitle
    }

    private var macReadySummaryDetail: String {
        if !macHasAnyBlockingTargets {
            return "Choose what to block."
        }

        if hasMacAppPolicy && !hasWebsitePolicy {
            return hasMacAppPermission ? "Start Focus on Mac." : "Turn on Accessibility to block them."
        }

        if hasWebsitePolicy && !hasMacWebsiteFilter {
            return "Turn on Mac to block them."
        }

        if !premiumManager.isPremium {
            return "Start here. iPhone can wait."
        }

        if !hasPaidDeviceSync {
            return "Start here. iPhone can wait."
        }

        return "Start Focus now."
    }

    private var macBlockListTitle: String {
        if !macHasAnyBlockingTargets { return "What blocks" }

        let appCount = appBlocker.blockedApps.count
        let siteCount = websiteSyncManager.blockedWebsites.count

        if appCount > 0 && siteCount > 0 {
            return "\(appCount + siteCount) blocker\(appCount + siteCount == 1 ? "" : "s")"
        }

        if appCount > 0 {
            return "\(appCount) Mac app\(appCount == 1 ? "" : "s")"
        }

        return "\(siteCount) site\(siteCount == 1 ? "" : "s")"
    }

    private var macBlockListDetail: String {
        if !macHasAnyBlockingTargets {
            return "Choose what to block."
        }

        if hasMacAppPolicy && hasWebsitePolicy {
            return "Your block list for Focus."
        }

        if hasMacAppPolicy {
            return "Mac apps selected."
        }

        return "Saved sites."
    }

    @ViewBuilder
    private var macReadyHeroIcon: some View {
        if macHasAnyBlockingTargets {
            macBlockListIcon(size: 34)
        } else {
            ReFocusBrandIcon(size: 52, style: .proof)
        }
    }

    @ViewBuilder
    private func macBlockListIcon(size: CGFloat) -> some View {
        ReFocusTargetSummaryMark(
            kind: .blocklist,
            count: appBlocker.blockedApps.count + websiteSyncManager.blockedWebsites.count,
            size: size,
            tint: macHasAnyBlockingTargets ? DesignSystem.Colors.brand : DesignSystem.Colors.textTertiary
        )
    }

    @ViewBuilder
    private var macAppBlockingIcon: some View {
        if hasMacAppPolicy {
            ReFocusTargetSummaryMark(
                kind: .apps,
                count: appBlocker.blockedApps.count,
                size: 24,
                tint: DesignSystem.Colors.textTertiary
            )
        } else {
            Image(systemName: hasMacAppPermission ? "checkmark.circle.fill" : "hand.raised.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
    }

    private func addMacOnboardingPresetPack(_ preset: WebsitePresetPack) {
        let domainsToAdd = missingMacOnboardingDomains(for: preset)
        guard !domainsToAdd.isEmpty else { return }

        macOnboardingAddingPresetPackID = preset.id

        Task {
            for domain in domainsToAdd {
                _ = try? await websiteSyncManager.addWebsite(domain)
            }

            macOnboardingAppliedPresetPack = preset
            macOnboardingAppliedPresetDomainCount = domainsToAdd.count
            macOnboardingAddingPresetPackID = nil
        }
    }

    private func missingMacOnboardingDomains(for preset: WebsitePresetPack) -> [String] {
        let existingDomains = Set(websiteSyncManager.blockedWebsites.map(\.domain))
        return preset.domains.filter { !existingDomains.contains($0) }
    }

    private func macOnboardingPage<Content: View, Actions: View>(
        eyebrow: String,
        title: String,
        subtitle: String,
        icon: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        HStack(spacing: DesignSystem.Spacing.sm) {
                            Image(systemName: icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .frame(width: 28, height: 28)
                                .background {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                                        .fill(DesignSystem.Colors.backgroundElevated)
                                }

                            Text(eyebrow)
                                .font(DesignSystem.Typography.captionMedium)
                                .foregroundStyle(DesignSystem.Colors.textMuted)
                        }

                        Text(title)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(subtitle)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, DesignSystem.Spacing.sm)

                    content()
                }
                .padding(.horizontal, DesignSystem.Spacing.xl)
                .padding(.top, DesignSystem.Spacing.xs)
                .padding(.bottom, DesignSystem.Spacing.md)
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                actions()
            }
            .padding(.horizontal, DesignSystem.Spacing.xl)
            .padding(.top, DesignSystem.Spacing.md)
            .padding(.bottom, DesignSystem.Spacing.lg)
            .background(DesignSystem.Colors.background)
        }
    }

    private func sidebarStep(_ step: Int) -> some View {
        let isSelected = step == currentStep
        let isComplete = step < currentStep

        return Button {
            withAnimation(DesignSystem.Animation.standard) { currentStep = step }
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: isComplete ? "checkmark.circle.fill" : sidebarIcon(for: step))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isComplete ? DesignSystem.Colors.success : (isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary))
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(stepTitles[step])
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)

                    Text(sidebarDetail(for: step))
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                }

                Spacer()
            }
            .padding(.vertical, 10)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .fill(isSelected ? DesignSystem.Colors.backgroundCardHover : Color.clear)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .strokeBorder(isSelected ? DesignSystem.Colors.borderFocused : Color.clear, lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(stepTitles[step]) setup step")
    }

    private func setupRow(
        icon: String,
        title: String,
        detail: String,
        badge: String,
        badgeColor: Color = DesignSystem.Colors.accent
    ) -> some View {
        setupRow(
            title: title,
            detail: detail,
            badge: badge,
            badgeColor: badgeColor
        ) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
    }

    private func setupSidebarItem(icon: String, title: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .frame(width: 22, alignment: .center)
                .accessibilityHidden(true)

            Text(title)
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 8)
    }

    private func setupRow<IconContent: View>(
        title: String,
        detail: String,
        badge: String,
        badgeColor: Color = DesignSystem.Colors.accent,
        @ViewBuilder icon: () -> IconContent
    ) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            icon()
                .frame(width: 42, height: 30, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.sm) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: DesignSystem.Spacing.xs)

                    Text(badge)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                }

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func primaryAction(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Typography.button)
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(maxWidth: .infinity)
                .frame(height: DesignSystem.Sizes.buttonHeightSmall)
                .background(DesignSystem.Colors.accent)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.sm))
        }
        .buttonStyle(.plain)
    }

    private func secondaryAction(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
        .buttonStyle(.plain)
    }

    private func sidebarIcon(for step: Int) -> String {
        switch step {
        case 0:
            return ReFocusIconography.Setup.policyPlan
        case 1:
            return ReFocusIconography.Setup.paidSync
        case 2:
            return ReFocusIconography.Setup.localApps
        default:
            return ReFocusIconography.Setup.runtimeProof
        }
    }

    private func sidebarDetail(for step: Int) -> String {
        switch step {
        case 0:
            return "What blocks where"
        case 1:
            return "Mac and iPhone"
        case 2:
            return "Local apps"
        default:
            return "Apps"
        }
    }
}

private extension View {
    func setupPanel() -> some View {
        self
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
}

// MARK: - Sidebar Button Component

struct SidebarButton: View {
    let section: MacContentView.MacSection
    let isSelected: Bool
    let accentColor: Color
    let action: () -> Void
    
    @State private var isHovered = false
    private let selectionColor = DesignSystem.Colors.accent
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                sidebarMark
                    .frame(width: 23)

                Text(section.displayTitle)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)

                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 10)
            .padding(.horizontal, 11)
            .contentShape(Rectangle())
            .background {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        isSelected
                            ? DesignSystem.Colors.backgroundCardHover.opacity(0.74)
                            : (isHovered ? DesignSystem.Colors.backgroundCard.opacity(0.58) : Color.clear)
                    )
            }
            .overlay(alignment: .leading) {
                if isSelected {
                    Capsule(style: .continuous)
                        .fill(selectionColor)
                        .frame(width: 3, height: 22)
                        .padding(.leading, 1)
                }
            }
        }
        .buttonStyle(.plain)
        .help(section.displayTitle)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }

    @ViewBuilder
    private var sidebarMark: some View {
        let tint = isSelected ? selectionColor : DesignSystem.Colors.textSecondary

        switch section {
        case .focus:
            ReFocusTabMark(kind: .focus, isSelected: isSelected, size: 22)
        case .apps:
            ReFocusTargetMark(kind: .apps, size: 24, tint: tint)
        case .websites:
            ReFocusTargetMark(kind: .websites, size: 24, tint: tint)
        case .stats:
            ReFocusTabMark(kind: .stats, isSelected: isSelected, size: 22)
        case .settings:
            ReFocusTabMark(kind: .settings, isSelected: isSelected, size: 22)
        }
    }

}
#endif

#Preview {
    ContentView()
        .environmentObject(SupabaseManager.shared)
        .environmentObject(TimerSyncManager.shared)
        .environmentObject(WebsiteSyncManager.shared)
        .environmentObject(BlockEnforcementManager.shared)
}
