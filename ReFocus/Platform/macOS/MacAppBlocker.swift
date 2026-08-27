import Foundation

#if os(macOS)
import AppKit
import UserNotifications
import ApplicationServices

/// Manages app blocking on macOS using NSWorkspace observation
/// This is device-local blocking, not synced between devices
@MainActor
final class MacAppBlocker: ObservableObject {
    static let shared = MacAppBlocker()

    // MARK: - Published State

    @Published var isEnabled: Bool = false
    @Published var blockedBundleIds: Set<String> = []
    @Published private(set) var blockedApps: [BlockedMacApp] = []
    @Published private(set) var hasAccessibilityPermission: Bool = false
    /// Live terminate set. May include schedule-only IDs that are not saved.

    // MARK: - Private

    private var workspaceObserver: Any?
    private var lastTerminationSnapshot: MacAppTerminationSnapshot?
    private var activationObserver: Any?
    private var accessibilityPollTask: Task<Void, Never>?
    private var isRequestingAccessibilityGrant = false

    private init() {
        loadSavedState()
        checkAccessibilityPermission()
        startObservingApplicationActivation()
        refreshAccessibilityPolling()
    }

    // MARK: - Accessibility Permission

    /// Check if app has Accessibility permission (needed for force terminate)
    @discardableResult
    func checkAccessibilityPermission() -> Bool {
        let wasTrusted = hasAccessibilityPermission
        let isTrusted = AXIsProcessTrusted()
        hasAccessibilityPermission = isTrusted
        if MacAccessibilityTrustPlanner.shouldRefreshReceiptAfterTrustChange(
            wasTrusted: wasTrusted,
            isTrusted: isTrusted,
            isEnforcing: isEnabled
        ) {
            Task { await BlockEnforcementManager.shared.refreshActiveEnforcementReceipt() }
        }
        return isTrusted
    }

    /// Request Accessibility permission - triggers system dialog
    func requestAccessibilityPermission() {
        NSLog("🔐 requestAccessibilityPermission() called")

        // First, try the standard prompt approach
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options = [promptKey: true] as CFDictionary
        var result = AXIsProcessTrustedWithOptions(options)
        NSLog("🔐 AXIsProcessTrustedWithOptions returned: %@", result ? "YES" : "NO")

        // If that didn't work, try to actually USE an Accessibility API
        // This forces macOS to show the permission dialog
        if !result {
            NSLog("🔐 Attempting to use AX API to trigger permission dialog...")

            // Try to get the frontmost application - this requires Accessibility
            let systemWide = AXUIElementCreateSystemWide()
            var focusedApp: AnyObject?
            let error = AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &focusedApp)
            NSLog("🔐 AXUIElementCopyAttributeValue error code: %d", error.rawValue)

            // Check again after the API call
            result = AXIsProcessTrusted()
            NSLog("🔐 After AX API call, AXIsProcessTrusted: %@", result ? "YES" : "NO")
        }

        isRequestingAccessibilityGrant = true
        refreshAccessibilityPolling()
    }

    private func startObservingApplicationActivation() {
        guard activationObserver == nil else { return }
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard MacAccessibilityTrustPlanner.shouldRecheckOnActivation() else { return }
            Task { @MainActor [weak self] in
                self?.checkAccessibilityPermission()
            }
        }
    }

    private func refreshAccessibilityPolling() {
        accessibilityPollTask?.cancel()
        guard MacAccessibilityTrustPlanner.shouldKeepPolling(
            isRequestingGrant: isRequestingAccessibilityGrant,
            isEnforcing: isEnabled
        ) else { return }

        accessibilityPollTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                guard MacAccessibilityTrustPlanner.shouldKeepPolling(
                    isRequestingGrant: self.isRequestingAccessibilityGrant,
                    isEnforcing: self.isEnabled
                ) else { return }
                try? await Task.sleep(nanoseconds: MacAccessibilityTrustPlanner.waitingPollNanoseconds)
                guard !Task.isCancelled else { return }
                let trusted = self.checkAccessibilityPermission()
                if trusted {
                    self.isRequestingAccessibilityGrant = false
                }
            }
        }
    }

    /// Open System Preferences to Accessibility pane
    func openAccessibilityPreferences() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Blocking Control

    private var enforcedBundleIds: Set<String> = []
    var enforcingBundleIds: Set<String> { enforcedBundleIds }

    func startBlocking() {
        startBlocking(enforcing: blockedBundleIds)
    }

    func startBlocking(enforcing ids: Set<String>) {
        let targets = Set(MacAppEnforcementUnionPlanner.normalized(Array(ids)))
        guard !targets.isEmpty else {
            stopBlocking()
            return
        }

        enforcedBundleIds = targets
        isEnabled = true

        // Start observing app launches
        if workspaceObserver == nil {
            workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didLaunchApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                // Extract data on main thread before passing to @MainActor method
                guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      let bundleId = app.bundleIdentifier else {
                    return
                }
                let appName = app.localizedName ?? bundleId
                Task { @MainActor [weak self] in
                    self?.handleAppLaunch(bundleId: bundleId, app: app, appName: appName)
                }
            }
        }

        // Terminate any currently running blocked apps
        terminateBlockedApps(bundleIds: enforcedBundleIds)
        refreshAccessibilityPolling()
        Task { await BlockEnforcementManager.shared.refreshActiveEnforcementReceipt() }
    }

    func stopBlocking() {
        isEnabled = false
        enforcedBundleIds = []

        if let observer = workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            workspaceObserver = nil
        }
        refreshAccessibilityPolling()
    }

    // MARK: - Privacy-Safe Enforcement Reporting

    func enforcementOutcome() -> LocalEnforcementLayerOutcome {
        checkAccessibilityPermission()
        let targetCount = isEnabled ? enforcedBundleIds.count : 0
        let honesty = MacAppEnforcementHonestyPolicy.decide(
            targetCount: targetCount,
            isEnabled: isEnabled,
            observerAttached: workspaceObserver != nil,
            hasAccessibilityPermission: hasAccessibilityPermission,
            snapshot: lastTerminationSnapshot
        )
        return LocalEnforcementLayerOutcome(
            targetCount: targetCount,
            state: honesty.state,
            reasonCode: honesty.reasonCode
        )
    }

    // MARK: - App Selection

    func addBlockedApp(_ app: BlockedMacApp) {
        guard !blockedBundleIds.contains(app.bundleId) else { return }
        blockedApps.append(app)
        blockedBundleIds.insert(app.bundleId)
        saveState()
        if isEnabled {
            enforcedBundleIds.insert(app.bundleId)
            terminateBlockedApps(bundleIds: enforcedBundleIds)
            Task { await BlockEnforcementManager.shared.refreshActiveEnforcementReceipt() }
        }
        Task { @MainActor in
            let domains = BlockerIdentityExpansionPlanner.domains(
                matchingMacBundleIds: [app.bundleId]
            )
            for domain in domains {
                _ = try? await WebsiteSyncManager.shared.addWebsite(domain)
            }
        }
    }

    func removeBlockedApp(_ app: BlockedMacApp) {
        blockedApps.removeAll { $0.bundleId == app.bundleId }
        blockedBundleIds.remove(app.bundleId)
        saveState()
    }

    func removeBlockedApp(bundleId: String) {
        blockedApps.removeAll { $0.bundleId == bundleId }
        blockedBundleIds.remove(bundleId)
        saveState()
    }

    func removeAllBlockedApps() -> Int {
        let clearedCount = blockedApps.count
        guard clearedCount > 0 else { return 0 }

        blockedApps.removeAll()
        blockedBundleIds.removeAll()
        saveState()
        BlockEnforcementManager.shared.reapplyMacUnionAfterSavedAppsCleared()

        return clearedCount
    }

    // MARK: - Private Methods

    private func handleAppLaunch(bundleId: String, app: NSRunningApplication, appName: String) {
        guard enforcedBundleIds.contains(bundleId) else {
            return
        }

        let result = terminateRunningApp(app)
        mergeTerminationSnapshot(
            MacAppTerminationSnapshot(
                attemptedCount: 1,
                stillRunningCount: result == .recordTerminated ? 0 : 1
            )
        )
        if BlockerIdentityHonestyPlanner.liveNotificationMayPost(
            didEnforce: result == .recordTerminated
        ) {
            showBlockedNotification(appName: appName, bundleId: bundleId)
        }
        Task { await BlockEnforcementManager.shared.refreshActiveEnforcementReceipt() }
    }

    private func terminateBlockedApps() {
        terminateBlockedApps(bundleIds: blockedBundleIds)
    }

    private func terminateBlockedApps(bundleIds: Set<String>) {
        let running = NSWorkspace.shared.runningApplications.filter { app in
            guard let bundleId = app.bundleIdentifier else { return false }
            return bundleIds.contains(bundleId)
        }

        var stillRunning = 0
        for app in running {
            if terminateRunningApp(app) != .recordTerminated {
                stillRunning += 1
            }
        }

        lastTerminationSnapshot = MacAppTerminationSnapshot(
            attemptedCount: running.count,
            stillRunningCount: stillRunning
        )
    }

    @discardableResult
    private func terminateRunningApp(_ app: NSRunningApplication) -> MacAppTerminationAction {
        var politeAttempted = false
        var forceAttempted = false
        checkAccessibilityPermission()

        for _ in 0..<4 {
            let action = MacAppTerminationPolicy.nextAction(
                isTerminated: app.isTerminated,
                politeAttempted: politeAttempted,
                forceAttempted: forceAttempted,
                hasAccessibilityPermission: hasAccessibilityPermission
            )
            switch action {
            case .politeTerminate:
                _ = app.terminate()
                politeAttempted = true
                Thread.sleep(forTimeInterval: 0.4)
            case .forceTerminate:
                _ = app.forceTerminate()
                forceAttempted = true
                Thread.sleep(forTimeInterval: 0.2)
            case .recordTerminated, .recordStillRunning:
                return action
            }
        }
        return app.isTerminated ? .recordTerminated : .recordStillRunning
    }

    private func mergeTerminationSnapshot(_ incoming: MacAppTerminationSnapshot) {
        guard let existing = lastTerminationSnapshot else {
            lastTerminationSnapshot = incoming
            return
        }
        lastTerminationSnapshot = MacAppTerminationSnapshot(
            attemptedCount: existing.attemptedCount + incoming.attemptedCount,
            stillRunningCount: max(existing.stillRunningCount, incoming.stillRunningCount)
        )
    }

    private func showBlockedNotification(appName: String, bundleId: String) {
        let content = UNMutableNotificationContent()
        content.title = BlockerIdentityHonestyPlanner.liveNotificationTitle(
            claimedTitle: "App Blocked",
            didEnforce: true,
            macBundleIds: [bundleId]
        )
        content.body = BlockerIdentityHonestyPlanner.liveNotificationBody(
            claimedBody: "\(appName) is blocked during this focus session.",
            didEnforce: true,
            macBundleIds: [bundleId]
        )
        content.sound = nil

        let request = UNNotificationRequest(
            identifier: "blocked-app-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    // MARK: - Persistence

    private static let storageKey = "macBlockedApps"

    private func saveState() {
        guard let data = try? JSONEncoder().encode(blockedApps) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }

    private func loadSavedState() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey),
              let apps = try? JSONDecoder().decode([BlockedMacApp].self, from: data) else {
            return
        }

        blockedApps = apps
        blockedBundleIds = Set(apps.map { $0.bundleId })
    }
}

// MARK: - BlockedMacApp Model

struct BlockedMacApp: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    let bundleId: String
    let name: String
    let iconData: Data?

    init(bundleId: String, name: String, iconData: Data? = nil) {
        self.id = UUID()
        self.bundleId = bundleId
        self.name = name
        self.iconData = iconData
    }
}
#endif
