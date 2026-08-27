import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

extension Notification.Name {
    static let refocusNavigationRequest = Notification.Name("refocusNavigationRequest")
}

enum ReFocusDeepLinkKey {
    static let tab = "tab"
    static let screen = "screen"
    static let modal = "modal"
    static let pendingTab = ReFocusNavigationQueue.pendingTabKey
    static let pendingScreen = ReFocusNavigationQueue.pendingScreenKey
    static let pendingModal = ReFocusNavigationQueue.pendingModalKey
}

@main
struct ReFocusApp: App {
    // MARK: - Managers

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var supabaseManager = SupabaseManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var timerSyncManager = TimerSyncManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @StateObject private var blockEnforcementManager = BlockEnforcementManager.shared
    @StateObject private var scheduleManager = ScheduleManager.shared
    #if os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    #endif

    init() {
        #if os(macOS)
        Self.disableMacWindowRestoration()
        #endif

        #if os(iOS)
        Self.configureTabBarAppearance()
        PhoneWatchConnectivityBridge.shared.start()
        #endif

        #if DEBUG
        ReFocusQALaunchRoute.queueCurrentRouteForLaunch(
            selectIOSTab: Self.iOSTabIndex(tab:screen:modal:),
            selectMacSection: Self.macSection(tab:screen:modal:)
        )
        #if os(macOS)
        Self.captureMacQASnapshotIfRequested()
        #endif
        #endif
    }

    #if os(macOS)
    private static func disableMacWindowRestoration() {
        // Stale SwiftUI restoration IDs can replay as nil windows and suppress the main scene.
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")
        UserDefaults.standard.set(true, forKey: "ApplePersistenceIgnoreState")
    }

    #if DEBUG
    private static func captureMacQASnapshotIfRequested() {
        guard let outputPath = macQASnapshotOutputPath else { return }
        writeMacQASnapshotMarker(outputPath: outputPath, state: "armed")

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.15) {
            writeMacQASnapshotMarker(outputPath: outputPath, state: "rendering")
            let width: CGFloat = 1180
            let height: CGFloat = 760
            let content: AnyView
            let qaRoute = ReFocusQALaunchRoute.current
            let snapshotTargets = [
                macQASnapshotScreen,
                qaRoute?.screen?.lowercased(),
                qaRoute?.modal?.lowercased()
            ]
            let requestsUnpaidPaywall = snapshotTargets.contains { target in
                switch target {
                case "paywall-unpaid", "upgrade-unpaid", "premium-unpaid", "subscription-unpaid":
                    return true
                default:
                    return false
                }
            }
            let requestsActivePaywall = snapshotTargets.contains { target in
                switch target {
                case "paywall", "upgrade", "premium-active", "subscription-active":
                    return true
                default:
                    return false
                }
            }
            let requestsConnectedDevices = snapshotTargets.contains { target in
                switch target {
                case "connected-devices", "device-management", "settings-connected-devices":
                    return true
                default:
                    return false
                }
            }
            let requestsSyncSignIn = snapshotTargets.contains { target in
                switch target {
                case "sync", "signin", "sign-in":
                    return true
                default:
                    return false
                }
            }
            let requestsSyncSignInRecovery = snapshotTargets.contains { target in
                switch target {
                case "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry":
                    return true
                default:
                    return false
                }
            }
            let requestedMenuBarPreview = snapshotTargets.compactMap {
                Self.macMenuBarPreviewState(for: $0)
            }.first

            if let requestedMenuBarPreview {
                content = AnyView(
                    ZStack {
                        DesignSystem.Colors.background

                        MacMenuBarPanel(previewState: requestedMenuBarPreview)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                            .shadow(color: Color.black.opacity(0.32), radius: 28, y: 14)
                    }
                    .preferredColorScheme(.dark)
                    .frame(width: width, height: height)
                )
            } else if requestsSyncSignIn || requestsSyncSignInRecovery {
                if requestsSyncSignInRecovery {
                    PremiumManager.shared.seedPreviewPremiumAccessForQA()
                    SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
                    WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
                    WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
                    DeviceRegistryManager.shared.seedPreviewDevicesForQA()
                } else {
                    PremiumManager.shared.seedForcedUnpaidAccessForQA()
                }

                content = AnyView(
                    ZStack {
                        DesignSystem.Colors.background

                        SyncSignInSheet(startsInSyncRecoveryForQA: requestsSyncSignInRecovery)
                            .frame(width: 460, height: 720)
                            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                    }
                    .preferredColorScheme(.dark)
                    .frame(width: width, height: height)
                )
            } else if requestsUnpaidPaywall {
                content = AnyView(
                    ZStack {
                        DesignSystem.Colors.background

                        PremiumPaywallView(rendersInlineForQASnapshot: true)
                            .frame(width: 430, height: 720)
                            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                    }
                    .preferredColorScheme(.dark)
                    .frame(width: width, height: height)
                )
            } else if requestsActivePaywall {
                PremiumManager.shared.seedPreviewPremiumAccessForQA()
                SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
                WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
                DeviceRegistryManager.shared.seedPreviewDevicesForQA(includePolicyMismatch: false)

                content = AnyView(
                    ZStack {
                        DesignSystem.Colors.background

                        PremiumPaywallView(rendersInlineForQASnapshot: true)
                            .frame(width: 430, height: 720)
                            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                    }
                    .preferredColorScheme(.dark)
                    .frame(width: width, height: height)
                )
            } else if let onboardingStep = Self.macOnboardingSnapshotRoute(for: macQASnapshotScreen) {
                content = AnyView(
                    ZStack {
                        DesignSystem.Colors.background
                        MacOnboardingView(
                            initialStep: onboardingStep.rawValue
                        ) { _ in }
                            .frame(width: 760, height: 620)
                    }
                    .preferredColorScheme(.dark)
                    .frame(width: width, height: height)
                )
            } else {
                if requestsConnectedDevices {
                    PremiumManager.shared.seedPreviewPremiumAccessForQA()
                    SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()
                    WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()
                    WebsiteSyncManager.shared.seedPreviewWebsiteSyncReceiptForQA()
                    DeviceRegistryManager.shared.seedPreviewDevicesForQA()
                }

                content = AnyView(
                    ContentView()
                        .environmentObject(SupabaseManager.shared)
                        .environmentObject(SyncCoordinator.shared)
                        .environmentObject(TimerSyncManager.shared)
                        .environmentObject(WebsiteSyncManager.shared)
                        .environmentObject(BlockEnforcementManager.shared)
                        .preferredColorScheme(.dark)
                        .frame(width: width, height: height)
                )
            }

            guard let pngData = hostingSnapshotPNGData(content: content, width: width, height: height)
                    ?? imageRendererPNGData(content: content, width: width, height: height) else {
                writeMacQASnapshotMarker(outputPath: outputPath, state: "empty-renderer")
                NSLog("ReFocus QA snapshot failed: renderer produced no PNG data")
                return
            }

            do {
                let outputURL = URL(fileURLWithPath: outputPath)
                try FileManager.default.createDirectory(
                    at: outputURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try pngData.write(to: outputURL, options: .atomic)
                writeMacQASnapshotMarker(outputPath: outputPath, state: "wrote")
                NSLog("ReFocus QA snapshot wrote \(outputPath)")
            } catch {
                writeMacQASnapshotMarker(outputPath: outputPath, state: "failed-\(error.localizedDescription)")
                NSLog("ReFocus QA snapshot failed: \(error.localizedDescription)")
            }
        }
    }

    private static func writeMacQASnapshotMarker(outputPath: String, state: String) {
        let markerURL = URL(fileURLWithPath: "\(outputPath).state")
        try? state.write(to: markerURL, atomically: true, encoding: .utf8)
    }

    @MainActor
    private static func hostingSnapshotPNGData<Content: View>(
        content: Content,
        width: CGFloat,
        height: CGFloat
    ) -> Data? {
        let hostingView = NSHostingView(rootView: content)
        let bounds = NSRect(x: 0, y: 0, width: width, height: height)
        hostingView.frame = bounds
        hostingView.setFrameSize(bounds.size)
        hostingView.layoutSubtreeIfNeeded()
        hostingView.displayIfNeeded()

        guard let bitmap = hostingView.bitmapImageRepForCachingDisplay(in: bounds) else {
            return nil
        }

        bitmap.size = bounds.size
        hostingView.cacheDisplay(in: bounds, to: bitmap)
        return bitmap.representation(using: .png, properties: [:])
    }

    @MainActor
    private static func imageRendererPNGData<Content: View>(
        content: Content,
        width: CGFloat,
        height: CGFloat
    ) -> Data? {
        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(width: width, height: height)
        renderer.scale = 2

        guard let image = renderer.nsImage,
              let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData) else {
            return nil
        }

        return bitmap.representation(using: .png, properties: [:])
    }

    private static var macQASnapshotOutputPath: String? {
        let environment = ProcessInfo.processInfo.environment
        if let path = environment["REFOCUS_QA_SNAPSHOT"], !path.isEmpty {
            return path
        }

        let arguments = ProcessInfo.processInfo.arguments
        for index in arguments.indices {
            let argument = arguments[index]

            if argument == "--refocus-qa-snapshot",
               arguments.indices.contains(index + 1) {
                return arguments[index + 1]
            }

            let assignmentPrefix = "--refocus-qa-snapshot="
            if argument.hasPrefix(assignmentPrefix) {
                return String(argument.dropFirst(assignmentPrefix.count))
            }
        }

        return nil
    }

    private static func macOnboardingSnapshotRoute(
        for screen: String?
    ) -> OnboardingStep? {
        switch screen {
        case "onboarding", "setup",
             "onboarding-blockers", "setup-blockers", "onboarding-apps", "setup-apps", "apps-setup":
            return .blockers
        case "onboarding-permission", "setup-permission":
            return .permission
        default:
            return nil
        }
    }

    private static var macQASnapshotScreen: String? {
        let environment = ProcessInfo.processInfo.environment
        if let screen = environment["REFOCUS_QA_SCREEN"], !screen.isEmpty {
            return screen.lowercased()
        }

        let arguments = ProcessInfo.processInfo.arguments
        for index in arguments.indices {
            let argument = arguments[index]

            if argument == "--refocus-qa-screen",
               arguments.indices.contains(index + 1) {
                return arguments[index + 1].lowercased()
            }

            let assignmentPrefix = "--refocus-qa-screen="
            if argument.hasPrefix(assignmentPrefix) {
                return String(argument.dropFirst(assignmentPrefix.count)).lowercased()
            }
        }

        return nil
    }

    private static func macMenuBarPreviewState(for screen: String?) -> MacMenuBarPreviewState? {
        switch screen?.lowercased() {
        case "menu-bar-idle":
            return .idle
        case "menu-bar-active-soft":
            return .activeSoft
        case "menu-bar-active-strict":
            return .activeStrict
        case "menu-bar-setup-required":
            return .setupRequired
        default:
            return nil
        }
    }
    #endif
    #endif

    #if os(iOS)
    private static func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(DesignSystem.Colors.background)
        appearance.shadowColor = UIColor(DesignSystem.Colors.border)

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
        UITabBar.appearance().isTranslucent = false
    }
    #endif

    var body: some Scene {
        #if os(macOS)
        WindowGroup(id: "main") {
            appRoot
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 980, height: 680)
        .onChange(of: macAppBlocker.hasAccessibilityPermission) { _, newValue in
            print("🔐 Accessibility permission changed: \(newValue)")
        }

        MacMenuBarExtraScene()

        Settings {
            MacSettingsRootView()
                .environmentObject(supabaseManager)
                .environmentObject(syncCoordinator)
                .environmentObject(timerSyncManager)
                .environmentObject(websiteSyncManager)
                .environmentObject(blockEnforcementManager)
        }
        #else
        WindowGroup {
            appRoot
        }
        #endif
    }

    private var appRoot: some View {
        ContentView()
            .environmentObject(supabaseManager)
            .environmentObject(syncCoordinator)
            .environmentObject(timerSyncManager)
            .environmentObject(websiteSyncManager)
            .environmentObject(blockEnforcementManager)
            .task {
                scheduleManager.configure(with: blockEnforcementManager)
                await setupSync()
                timerSyncManager.reconcileLocalSessionAfterRelaunch()
                await LiveActivityManager.shared.reconcileWithLocalSession(
                    isSessionActive: timerSyncManager.timerState?.isActive == true,
                    endTime: timerSyncManager.timerState?.endTime,
                    modeName: timerSyncManager.timerState?.modeName ?? "Focus"
                )
            }
            .onChange(of: scenePhase) { _, phase in
                // Foreground snapshot: catch cloud truth missed while suspended
                // (realtime gaps, offline stop replay, remote deletes).
                guard phase == .active else { return }
                Task {
                    await PremiumManager.shared.checkPremiumStatus()
                    await SyncCoordinator.shared.recoverAfterForeground()
                }
            }
            #if os(macOS)
            .onAppear {
                // Trigger MacAppBlocker initialization and permission request on main thread
                NSLog("🔐 ContentView onAppear - triggering MacAppBlocker init")
                _ = MacAppBlocker.shared
                #if DEBUG
                Self.captureMacQASnapshotIfRequested()
                #endif
            }
            #endif
            .onOpenURL { url in
                handleDeepLink(url)
            }
    }

    // MARK: - Deep Link Handling

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "refocus" else { return }

        switch url.host {
        case "start":
            // Handle start focus from widget: refocus://start?duration=25
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let durationString = components.queryItems?.first(where: { $0.name == "duration" })?.value,
               let duration = Int(durationString) {
                Task { @MainActor in
                    let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: duration)
                    if !result.didStart {
                        openAppSurface(for: result.refusalReason)
                    }
                }
            }
        case "stop":
            Task { @MainActor in
                // The stop deep link backs the Live Activity End button and
                // widgets. A locked strict session must not be ended this way;
                // surface the in-app Focus screen (where the emergency exit
                // lives) instead of silently bypassing the commitment.
                if timerSyncManager.isActiveSessionStrictLocked {
                    openAppSurface(screen: "focus")
                    return
                }
                do {
                    try await timerSyncManager.stopTimer(reason: .deepLink)
                } catch {
                    await timerSyncManager.stopLocalTimer(reason: .deepLink)
                }
            }
        case "extend":
            // Handle extend from Live Activity: refocus://extend?minutes=5
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let minutesString = components.queryItems?.first(where: { $0.name == "minutes" })?.value,
               let minutes = Int(minutesString) {
                Task {
                    do {
                        try await timerSyncManager.extendTimer(by: TimeInterval(minutes * 60))
                    } catch {
                        await timerSyncManager.extendLocalTimer(by: TimeInterval(minutes * 60))
                    }
                }
            }
        case "family":
            // Could navigate to family view
            openAppSurface(screen: "family")
        case "open":
            openAppSurface(from: url)
        case "upgrade":
            openAppSurface(modal: "paywall")
        case "sync":
            openAppSurface(modal: "sync")
        default:
            break
        }
    }

    private func openAppSurface(from url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return
        }

        let queryItems = components.queryItems ?? []
        let tab = queryItems.first(where: { $0.name == ReFocusDeepLinkKey.tab })?.value
        let screen = queryItems.first(where: { $0.name == ReFocusDeepLinkKey.screen })?.value
        let modal = queryItems.first(where: { $0.name == ReFocusDeepLinkKey.modal })?.value
        openAppSurface(tab: tab, screen: screen, modal: modal)
    }

    private func openAppSurface(for refusalReason: FocusTimerStartPolicy.StartRefusalReason?) {
        switch refusalReason {
        case .noProtectionTargets, nil:
            openAppSurface(screen: "focus", modal: "blocking-editor")
        case .safariWebsiteBlockingOff:
            openAppSurface(screen: "websites")
        case .macWebsiteBlockingUnavailable:
            openAppSurface(screen: "protection-diagnostics")
        case .macWebsiteBlockingOff:
            openAppSurface(screen: "websites")
        case .macAccessibilityOff:
            openAppSurface(screen: "focus")
        }
    }

    private func openAppSurface(
        tab: String? = nil,
        screen: String? = nil,
        modal: String? = nil
    ) {
        let normalizedTab = tab?.lowercased()
        let normalizedScreen = screen?.lowercased()
        let normalizedModal = modal?.lowercased()

        if let selectedTab = Self.iOSTabIndex(tab: normalizedTab, screen: normalizedScreen, modal: normalizedModal) {
            UserDefaults.standard.set(selectedTab, forKey: "selectedTab")
        }

        if let selectedSection = Self.macSection(tab: normalizedTab, screen: normalizedScreen, modal: normalizedModal) {
            UserDefaults.standard.set(selectedSection, forKey: "macSelectedSection")
        }

        queueNavigationRequest(tab: normalizedTab, screen: normalizedScreen, modal: normalizedModal)

        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: Self.navigationUserInfo(
                tab: normalizedTab,
                screen: normalizedScreen,
                modal: normalizedModal
            )
        )
    }

    private static func navigationUserInfo(tab: String?, screen: String?, modal: String?) -> [AnyHashable: Any] {
        var userInfo: [AnyHashable: Any] = [:]
        if let tab { userInfo[ReFocusDeepLinkKey.tab] = tab }
        if let screen { userInfo[ReFocusDeepLinkKey.screen] = screen }
        if let modal { userInfo[ReFocusDeepLinkKey.modal] = modal }
        return userInfo
    }

    private func queueNavigationRequest(tab: String?, screen: String?, modal: String?) {
        let defaults = UserDefaults.standard

        if let tab {
            defaults.set(tab, forKey: ReFocusDeepLinkKey.pendingTab)
        }

        if let screen {
            defaults.set(screen, forKey: ReFocusDeepLinkKey.pendingScreen)
        }

        if let modal {
            defaults.set(modal, forKey: ReFocusDeepLinkKey.pendingModal)
        }
    }

    private static func iOSTabIndex(tab: String?, screen: String?, modal: String? = nil) -> Int? {
        switch screen ?? tab ?? modal {
        case "focus", "timer", "schedule", "duration", "duration-picker", "mode", "modes", "focus-mode", "focus-modes", "new-mode", "add-mode", "mode-editor", "focus-mode-editor", "schedules", "schedule-list", "schedule-manager", "new-schedule", "add-schedule", "schedule-editor", "smart-scheduling", "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist", "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation", "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit", "session-review", "post-session-review", "review":
            return 0
        case "blocks", "protection", "apps", "websites", "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            return 1
        case "stats", "activity":
            return 2
        case "settings", "account", "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry", "connected-devices", "device-management", "settings-connected-devices", "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check", "family", "family-plan", "friends", "hardmode", "hard-mode", "strict", "strict-mode", "regret", "regret-prevention", "regret-windows", "custom-regret-window":
            return 3
        default:
            return nil
        }
    }

    private static func macSection(tab: String?, screen: String?, modal: String? = nil) -> String? {
        switch screen ?? tab ?? modal {
        case "focus", "timer", "schedule", "mode", "modes", "focus-mode", "focus-modes", "new-mode", "add-mode", "mode-editor", "focus-mode-editor", "schedules", "schedule-list", "schedule-manager", "new-schedule", "add-schedule", "schedule-editor", "smart-scheduling", "blocking-editor", "block-editor", "quick-block-editor", "quick-blocklist", "blocklist", "end-session-delay", "end-delay", "end-session-confirmation", "stop-confirmation", "emergency-exit", "strict-exit", "paid-exit", "hard-mode-exit", "session-review", "post-session-review", "review", "mac-blocking-editor":
            return "Focus"
        case "apps", "app-picker", "mac-app-picker":
            return "Mac Apps"
        case "websites", "websites-sync-recovery", "website-sync-recovery", "sync-recovery":
            return "Websites"
        case "stats", "activity":
            return "Activity"
        case "social", "accountability", "family", "family-plan", "friends":
            return "Social"
        case "settings", "account", "sync-signin-recovery", "signin-sync-recovery", "post-signin-sync-retry", "connected-devices", "device-management", "settings-connected-devices", "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check", "hardmode", "hard-mode", "strict", "strict-mode", "regret", "regret-prevention", "regret-windows", "custom-regret-window":
            return "Settings"
        case "blocks", "protection":
            return "Mac Apps"
        default:
            return nil
        }
    }

    // MARK: - Setup

    private func setupSync() async {
        await PremiumManager.shared.checkPremiumStatus()

        let decision = PremiumEntitlementContinuityPolicy.launchDecision(
            classification: PremiumEntitlementContinuityPolicy.classify(
                PremiumManager.shared.entitlementState
            ),
            isPremium: PremiumManager.shared.isPremium,
            isSyncEnabled: supabaseManager.isSyncEnabled
        )

        switch decision {
        case .disableSync:
            await supabaseManager.disableSync()
        case .idle, .keepExisting:
            break
        case .tryBootstrap:
            do {
                try await supabaseManager.enableSync()
                try await syncCoordinator.bootstrapDeviceSync()
            } catch {
                Log.Auth.error("Auth error (app will work offline)", error: error)
            }
        }
    }

}
