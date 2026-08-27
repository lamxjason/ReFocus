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
        .preferredColorScheme(.dark)
    }
}

// MARK: - iOS Layout

#if os(iOS)
enum BlocksRoute: Hashable {
    case apps
    case websites
}

enum SettingsRoute: Hashable {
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
    @AppStorage("selectedTab") private var selectedTabRawValue = AppDestination.focus.rawValue
    @State private var blocksPath = NavigationPath()
    @State private var settingsPath = NavigationPath()
    @State private var showingOnboarding = false
    @State private var onboardingInitialStep = OnboardingStep.blockers.rawValue
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var syncSignInStartsInRecoveryPreview = false
    @State private var didApplyQALaunchNavigation = false
    @State private var isReplayingNestedNavigation = false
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

    private var selectedDestination: AppDestination {
        get {
            AppDestination(rawValue: selectedTabRawValue) ?? .focus
        }
        nonmutating set {
            selectedTabRawValue = newValue.rawValue
        }
    }

    private var selectedDestinationBinding: Binding<AppDestination> {
        Binding<AppDestination>(
            get: { selectedDestination },
            set: { selectedDestination = $0 }
        )
    }

    private var chromeAccentColor: Color {
        switch selectedDestination {
        case .focus, .blocks, .activity, .settings:
            return DesignSystem.Colors.accent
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
        AdaptiveIOSAppShell(
            selectedDestination: selectedDestinationBinding,
            blocksPath: $blocksPath,
            settingsPath: $settingsPath,
            focusViewMode: $focusViewMode,
            onSelectFocus: {
                focusViewMode = FocusViewMode.timer.rawValue
            }
        )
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
            let step = OnboardingStep(rawValue: onboardingInitialStep) ?? .blockers
            OnboardingFlowView(
                initialStep: step.rawValue
            ) {
                showingOnboarding = false
                hasCompletedOnboarding = true
                selectedDestination = .focus
            }
            .environmentObject(blockEnforcementManager)
            .id("\(onboardingInitialStep)")
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet(startsInSyncRecoveryForQA: syncSignInStartsInRecoveryPreview)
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
                onboardingInitialStep = OnboardingStep.blockers.rawValue
                showingOnboarding = true
            }
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        updateFocusModeForRoute(tab: tab, screen: screen, modal: modal)

        if let destination = destination(for: tab ?? screen ?? modal) {
            selectedDestination = destination
        }

        switch screen {
        case "focus-safari-off", "focus-saved-sites":
            prepareSavedSitesPreviewForQA()
            focusViewMode = FocusViewMode.timer.rawValue
            selectedDestination = .focus
        case "blocks-saved-sites", "blocks-real-icons", "blocks-target-icons":
            prepareSavedSitesPreviewForQA()
            selectedDestination = .blocks
        case "activity-saved-sites", "stats-saved-sites", "activity-ready-targets":
            prepareSavedSitesPreviewForQA()
            selectedDestination = .activity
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
        case "onboarding", "setup",
             "onboarding-blockers", "setup-blockers":
            showOnboarding(step: .blockers)
        case "onboarding-permission", "setup-permission", "onboarding-screen-time", "setup-screen-time", "screen-time-setup", "onboarding-safari", "setup-safari", "safari-setup":
            showOnboarding(step: .permission)
        case "first-session-setup-saved-sites":
            prepareSavedSitesPreviewForQA()
            showOnboarding(step: .blockers)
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
            selectedDestination = .settings
        case "connected-devices", "device-management", "settings-connected-devices":
            prepareConnectedDevicesPreviewForQA()
            reinforceConnectedDevicesPreviewForQA()
            selectedDestination = .settings
        case "premium-billing", "premium-settings", "subscription", "billing":
            preparePremiumSettingsPreviewForQA()
            selectedDestination = .settings
        case "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check":
            prepareProtectionDiagnosticsPreviewForQA()
            selectedDestination = .settings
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

        replayNestedNavigationIfNeeded(tab: tab, screen: screen, modal: modal)
    }

    private func replayNestedNavigationIfNeeded(tab: String?, screen: String?, modal: String?) {
        guard !isReplayingNestedNavigation else { return }
        guard ReFocusNavigationQueue.shouldReplayAfterMount(screen: screen, modal: modal) else {
            return
        }

        _ = ReFocusNavigationQueue.dequeue()
        isReplayingNestedNavigation = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: navigationUserInfo(tab: tab, screen: screen, modal: modal)
            )
            isReplayingNestedNavigation = false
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

        if let destination = destination(for: route.screen ?? route.tab ?? route.modal) {
            selectedDestination = destination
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
        if selectedDestination == .focus {
            focusViewMode = FocusViewMode.timer.rawValue
        }
    }

    private func updateFocusModeForRoute(tab: String?, screen: String?, modal: String?) {
        let route = screen ?? modal ?? tab

        if isExplicitScheduleRoute(route) || isTimerFirstFocusRoute(route) {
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
        selectedDestination = .blocks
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

    private func reinforceConnectedDevicesPreviewForQA() {
        #if DEBUG
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
            WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
            WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
            DeviceRegistryManager.shared.seedPreviewDevicesForQA()
        }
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

    private func showOnboarding(step: OnboardingStep) {
        onboardingInitialStep = step.rawValue
        showingOnboarding = true
    }

    private func openSettingsRoute(_ route: SettingsRoute) {
        selectedDestination = .settings
        settingsPath = NavigationPath()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            settingsPath.append(route)
        }
    }

    private func destination(for value: String?) -> AppDestination? {
        switch value {
        case "focus", "timer", "focus-safari-off", "focus-saved-sites", "schedule", "duration", "duration-picker", "mode", "modes", "focus-mode", "focus-modes", "new-mode", "add-mode", "mode-editor", "focus-mode-editor", "schedules", "schedule-list", "schedule-manager", "new-schedule", "add-schedule", "schedule-editor", "smart-scheduling", "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist", "runtime-proof-test", "proof-test", "test-focus", "active-session", "start-session", "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation", "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit", "session-review", "post-session-review", "review":
            return .focus
        case "blocks", "protection", "apps", "websites", "websites-starter-lists", "website-starter-lists", "starter-lists", "websites-unpaid", "website-unpaid", "websites-empty-unpaid", "website-empty-unpaid", "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            return .blocks
        case "stats", "activity", "activity-saved-sites", "stats-saved-sites", "activity-ready-targets":
            return .activity
        case "settings", "account", "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry", "connected-devices", "connected-devices-empty", "device-management", "settings-connected-devices", "premium-billing", "premium-settings", "subscription", "billing", "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check", "family", "family-plan", "friends", "hardmode", "hard-mode", "strict", "strict-mode", "regret", "regret-prevention", "regret-windows", "custom-regret-window":
            return .settings
        default:
            return nil
        }
    }

    private func consumePendingNavigationRequest() {
        guard let request = ReFocusNavigationQueue.dequeue() else {
            return
        }
        let tab = request.tab
        let screen = request.screen
        let modal = request.modal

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
            selectedDestination = .focus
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
        return defaults.string(forKey: ReFocusNavigationQueue.pendingTabKey) != nil ||
            defaults.string(forKey: ReFocusNavigationQueue.pendingScreenKey) != nil ||
            defaults.string(forKey: ReFocusNavigationQueue.pendingModalKey) != nil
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

#endif

// MARK: - macOS Layout

#if os(macOS)
struct MacContentView: View {
    @State private var showingOnboarding = false
    @State private var onboardingInitialStep = OnboardingStep.blockers.rawValue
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
    @State private var isReplayingNestedNavigation = false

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

        var symbolName: String {
            switch self {
            case .focus:
                return "timer"
            case .apps:
                return "app.dashed"
            case .websites:
                return "globe"
            case .stats:
                return "chart.bar"
            case .settings:
                return "slider.horizontal.3"
            }
        }

        var keyboardShortcut: KeyEquivalent {
            switch self {
            case .focus:
                return "1"
            case .apps:
                return "2"
            case .websites:
                return "3"
            case .stats:
                return "4"
            case .settings:
                return "5"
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
            macSidebar
                .frame(width: 220)

            Rectangle()
                .fill(DesignSystem.Colors.borderSubtle)
                .frame(width: 1)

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
                    MacSettingsRootView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DesignSystem.Colors.background)
        }
        .frame(minWidth: 860, minHeight: 620)
        .background(DesignSystem.Colors.background)
        .tint(accentColor)
        .onAppear {
            resetFocusEntryToTimerIfNeeded()
            applyQALaunchNavigationIfNeeded()

            if let overrideStep = OnboardingStep(rawValue: onboardingInitialStepOverride) {
                onboardingInitialStep = overrideStep.rawValue
                showingOnboarding = true
                onboardingInitialStepOverride = -1
                consumePendingNavigationRequest()
                return
            }

            let hasPendingNavigation = hasPendingNavigationRequest()

            if !hasCompletedOnboarding && !hasPendingNavigation {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onboardingInitialStep = OnboardingStep.blockers.rawValue
                    showingOnboarding = true
                }
            }
            consumePendingNavigationRequest()
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
        .sheet(isPresented: $showingOnboarding) {
            let step = OnboardingStep(rawValue: onboardingInitialStep) ?? .blockers
            MacOnboardingView(
                initialStep: step.rawValue
            ) { targetSection in
                showingOnboarding = false
                hasCompletedOnboarding = true
                selectedSectionRaw = targetSection.rawValue
            }
            .id("\(onboardingInitialStep)")
            .frame(width: 760, height: 620)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet(startsInSyncRecoveryForQA: syncSignInStartsInRecoveryPreview)
        }
    }

    private var macSidebar: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Re:Focus")
                    .font(DesignSystem.Typography.headline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Focus across your devices.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .padding(.horizontal, DesignSystem.Spacing.xs)

            VStack(spacing: DesignSystem.Spacing.xxs) {
                ForEach(MacSection.allCases) { section in
                    macSidebarButton(section)
                }
            }

            Spacer(minLength: DesignSystem.Spacing.lg)

            Text("⌘1–5 to switch")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .padding(.horizontal, DesignSystem.Spacing.xs)
                .accessibilityHidden(true)
        }
        .padding(DesignSystem.Spacing.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(DesignSystem.Colors.backgroundElevated.ignoresSafeArea())
    }

    private func macSidebarButton(_ section: MacSection) -> some View {
        Button {
            if section == .focus {
                focusViewMode = FocusViewMode.timer.rawValue
            }
            selectedSectionRaw = section.rawValue
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: section.symbolName)
                    .font(.system(size: 15, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .frame(width: 22)

                Text(section.displayTitle)
                    .font(DesignSystem.Typography.bodyMedium)

                Spacer(minLength: DesignSystem.Spacing.sm)
            }
            .foregroundStyle(
                selectedSection == section
                    ? DesignSystem.Colors.textPrimary
                    : DesignSystem.Colors.textSecondary
            )
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background {
                if selectedSection == section {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.Colors.backgroundCardHover)
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                        }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .keyboardShortcut(section.keyboardShortcut, modifiers: [.command])
        .accessibilityLabel(section.displayTitle)
        .accessibilityAddTraits(selectedSection == section ? [.isSelected] : [])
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
        case "onboarding", "setup",
             "onboarding-blockers", "setup-blockers", "onboarding-apps", "setup-apps", "apps-setup":
            showOnboarding(step: .blockers)
        case "onboarding-permission", "setup-permission":
            showOnboarding(step: .permission)
        case "first-session-setup-saved-sites":
            prepareSavedSitesPreviewForQA()
            showOnboarding(step: .blockers)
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

        replayNestedNavigationIfNeeded(tab: tab, screen: screen, modal: modal)
    }

    private func replayNestedNavigationIfNeeded(tab: String?, screen: String?, modal: String?) {
        guard !isReplayingNestedNavigation else { return }
        guard ReFocusNavigationQueue.shouldReplayAfterMount(screen: screen, modal: modal) else {
            return
        }

        _ = ReFocusNavigationQueue.dequeue()
        isReplayingNestedNavigation = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: tab as Any,
                    ReFocusDeepLinkKey.screen: screen as Any,
                    ReFocusDeepLinkKey.modal: modal as Any
                ]
            )
            isReplayingNestedNavigation = false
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

        if isExplicitScheduleRoute(route) || isTimerFirstFocusRoute(route) {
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

    private func showOnboarding(step: OnboardingStep) {
        onboardingInitialStep = step.rawValue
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
        guard let request = ReFocusNavigationQueue.dequeue() else {
            return
        }
        let tab = request.tab
        let screen = request.screen
        let modal = request.modal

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
        return defaults.string(forKey: ReFocusNavigationQueue.pendingTabKey) != nil
            || defaults.string(forKey: ReFocusNavigationQueue.pendingScreenKey) != nil
            || defaults.string(forKey: ReFocusNavigationQueue.pendingModalKey) != nil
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
