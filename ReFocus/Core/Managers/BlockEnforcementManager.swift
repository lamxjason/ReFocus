import Foundation
import Combine
#if os(iOS)
import FamilyControls
#endif

/// Coordinates platform-specific blocking enforcement
/// Listens to TimerSyncManager and WebsiteSyncManager for state changes
/// Supports accountability partner mode with cross-device sync
@MainActor
final class BlockEnforcementManager: ObservableObject {
    static let shared = BlockEnforcementManager()

    // MARK: - Published State

    @Published private(set) var isEnforcing: Bool = false
    @Published private(set) var enforcementError: Error?

    // MARK: - Platform-Specific Enforcers

    #if os(iOS)
    @Published var localAppSelection: LocalAppSelection = .empty
    @Published private(set) var isScreenTimeAuthorized: Bool = false
    private let screenTimeEnforcer = iOSBlockEnforcer()
    #elseif os(macOS)
    private let macAppBlocker = MacAppBlocker.shared
    private let networkExtensionManager = NetworkExtensionManager.shared
    #endif

    // MARK: - Private

    private var timerSyncManager: TimerSyncManager { .shared }
    private var websiteSyncManager: WebsiteSyncManager { .shared }
    private var accountabilityManager: AccountabilityManager { .shared }
    private var familyManager: FamilyManager { .shared }
    private var notifications: NotificationManager { .shared }

    private init() {
        setupObservers()
        loadLocalState()
    }

    // MARK: - Setup

    private func setupObservers() {
        // Listen to timer state changes
        timerSyncManager.onTimerActivated = { [weak self] state in
            Task { @MainActor in
                self?.handleTimerActivated(state)
            }
        }

        timerSyncManager.onTimerDeactivated = { [weak self] in
            Task { @MainActor in
                self?.handleTimerDeactivated()
            }
        }

        timerSyncManager.onTimerUpdated = { [weak self] state in
            Task { @MainActor in
                self?.handleTimerUpdated(state)
            }
        }

        // Listen to website changes
        websiteSyncManager.onWebsitesChanged = { [weak self] domains in
            Task { @MainActor in
                self?.handleWebsitesChanged(domains)
            }
        }

        // Listen to accountability state changes
        accountabilityManager.onAccountabilityActivated = { [weak self] in
            Task { @MainActor in
                self?.activateAccountability()
            }
        }

        accountabilityManager.onAccountabilityDeactivated = { [weak self] in
            Task { @MainActor in
                self?.deactivateAccountability()
            }
        }

        accountabilityManager.onUnlockApproved = { [weak self] _ in
            Task { @MainActor in
                self?.deactivateAccountability()
            }
        }

        // Listen to family plan lock changes
        familyManager.onFamilyLockActivated = { [weak self] lock in
            Task { @MainActor in
                self?.handleFamilyLockActivated(lock)
            }
        }

        familyManager.onFamilyLockDeactivated = { [weak self] in
            Task { @MainActor in
                self?.handleFamilyLockDeactivated()
            }
        }
    }

    private func loadLocalState() {
        #if os(iOS)
        localAppSelection = LocalAppSelection.load()
        screenTimeEnforcer.checkAuthorizationStatus()
        isScreenTimeAuthorized = screenTimeEnforcer.isAuthorized
        #endif
    }

    // MARK: - iOS Screen Time Authorization

    #if os(iOS)
    func requestScreenTimeAuthorization() async throws {
        try await screenTimeEnforcer.requestAuthorization()
        isScreenTimeAuthorized = screenTimeEnforcer.isAuthorized
    }

    func checkScreenTimeAuthorization() {
        screenTimeEnforcer.checkAuthorizationStatus()
        isScreenTimeAuthorized = screenTimeEnforcer.isAuthorized
    }
    #endif

    // MARK: - Timer Event Handlers

    private func handleTimerActivated(_ state: SharedTimerState) {
        applyTimerStatePolicy(state)
        startEnforcement()
    }

    private func handleTimerDeactivated() {
        clearTimerPolicy()
        stopEnforcementIfNoActiveBlockingContext()
        if isEnforcing {
            refreshSyncedWebsiteBlockingRules()
        }
    }

    private func handleTimerUpdated(_ state: SharedTimerState) {
        // Timer extended or modified, enforcement continues
    }

    private func handleWebsitesChanged(_ domains: Set<String>) {
        refreshSyncedWebsiteBlockingRules()
    }

    // MARK: - Enforcement Control

    func startEnforcement() {
        let wasEnforcing = isEnforcing
        enforcementError = nil

        #if os(iOS)
        // Fail closed on the app-shield path: only claim enforcement for the
        // Screen Time layer if applyBlocks actually succeeded. Website domains
        // enforce through the Safari content blocker (the start gate already
        // verified it is enabled), so a website-only session is still enforcing
        // even when Screen Time is unauthorized.
        let requestedWebsiteDomains = websiteSyncManager.domains
            .union(activeTimerWebsiteDomains)
            .union(activeScheduleWebsiteDomains)
        let hasWebsiteTargets = !requestedWebsiteDomains.isEmpty
        var screenTimeApplied = false
        do {
            try screenTimeEnforcer.applyBlocks(
                    apps: activeTimerAppSelection ?? localAppSelection.selection,
                websites: requestedWebsiteDomains
            )
            screenTimeApplied = true
        } catch {
            enforcementError = error
        }
        isEnforcing = screenTimeApplied || hasWebsiteTargets
        refreshSyncedWebsiteBlockingRules()
        #elseif os(macOS)
        let requestedWebsiteDomains = websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)
        let hasWebsiteTargets = !requestedWebsiteDomains.isEmpty
        let hasMacAppTargets = !macAppBlocker.blockedBundleIds.isEmpty

        if hasMacAppTargets && !wasEnforcing {
            macAppBlocker.startBlocking()
        }

        isEnforcing = hasMacAppTargets

        guard hasWebsiteTargets else { return }

        Task { @MainActor in
            let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)
            await networkExtensionManager.loadFilterConfiguration()

            let shouldKeepEnforcing = didEnableWebsites || hasMacAppTargets
            isEnforcing = shouldKeepEnforcing

            if didEnableWebsites {
                enforcementError = nil
                refreshSyncedWebsiteBlockingRules()
            } else {
                enforcementError = networkExtensionManager.error

                if !hasMacAppTargets {
                    networkExtensionManager.disableFilter()
                }
            }
        }
        #endif
    }

    /// Relaunch reconciliation: a force-quit mid-session leaves Screen Time
    /// shields applied while isEnforcing resets to false, so stopEnforcement's
    /// guard would never clear them — the user's apps stayed blocked forever.
    /// Called at launch when no persisted local session is still running; only
    /// touches the timer store, so active schedules and guard windows keep
    /// their own enforcement.
    func clearStaleEnforcementAfterRelaunch() {
        guard !isEnforcing else { return }

        refreshSyncedWebsiteBlockingRules()

        #if os(iOS)
        screenTimeEnforcer.removeAllBlocks()
        #elseif os(macOS)
        macAppBlocker.stopBlocking()
        networkExtensionManager.disableFilter()
        #endif
    }

    func stopEnforcement() {
        guard isEnforcing else { return }

        isEnforcing = false
        refreshSyncedWebsiteBlockingRules()

        #if os(iOS)
        screenTimeEnforcer.removeAllBlocks()
        #elseif os(macOS)
        macAppBlocker.stopBlocking()
        networkExtensionManager.disableFilter()
        #endif
    }

    private func stopEnforcementIfNoActiveBlockingContext() {
        guard !hasActiveBlockingContext else { return }
        stopEnforcement()
    }

    func refreshSyncedWebsiteBlockingRules() {
        #if os(iOS)
        Task {
            await SafariContentBlockerManager.shared.updateBlockedDomains(activeWebsiteDomains)
        }
        #elseif os(macOS)
        networkExtensionManager.updateBlockedDomains(macWebsitePolicyDomains, blockingIsActive: isEnforcing)
        #endif
    }

    private var activeWebsiteDomains: Set<String> {
        guard isEnforcing else { return [] }
        return websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)
    }

    #if os(macOS)
    private var macWebsitePolicyDomains: Set<String> {
        guard isEnforcing else { return websiteSyncManager.domains }
        return activeWebsiteDomains
    }
    #endif

    // MARK: - iOS App Selection

    #if os(iOS)
    func updateAppSelection(_ selection: LocalAppSelection) {
        localAppSelection = selection
        selection.save()

        // If currently enforcing, update the blocks
        if isEnforcing {
            do {
                try screenTimeEnforcer.applyBlocks(
                    apps: activeTimerAppSelection ?? selection.selection,
                    websites: activeWebsiteDomains
                )
            } catch {
                enforcementError = error
            }
        }
    }
    #endif

    // MARK: - macOS App Selection

    #if os(macOS)
    func updateMacAppSelection(_ bundleIds: Set<String>) {
        macAppBlocker.blockedBundleIds = bundleIds
    }

    var isMacAppBlockingEnabled: Bool {
        get { macAppBlocker.isEnabled }
        set {
            macAppBlocker.isEnabled = newValue
            // Synchronize actual blocking state with the flag
            if newValue && isEnforcing {
                macAppBlocker.startBlocking()
            } else if !newValue {
                macAppBlocker.stopBlocking()
            }
        }
    }
    #endif

    // MARK: - Regret Prevention Integration

    @Published private(set) var isRegretPreventionActive: Bool = false

    func activateRegretPrevention() {
        guard !isRegretPreventionActive else { return }
        isRegretPreventionActive = true

        if !isEnforcing {
            startEnforcement()
        }
    }

    func deactivateRegretPrevention() {
        guard isRegretPreventionActive else { return }
        isRegretPreventionActive = false

        stopEnforcementIfNoActiveBlockingContext()
    }

    // MARK: - Accountability Partner Integration

    @Published private(set) var isAccountabilityActive: Bool = false
    @Published private(set) var isFamilyLockActive: Bool = false
    @Published private(set) var isScheduleContextActive: Bool = false
    @Published private(set) var activeFamilyLock: AccountabilityLock?
    private var activeTimerWebsiteDomains: Set<String> = []
    private var activeScheduleWebsiteDomains: Set<String> = []
    #if os(iOS)
    private var activeTimerAppSelection: FamilyActivitySelection?
    #endif

    // MARK: - Timer Mode Policy

    func prepareTimerPolicy(mode: FocusMode?) {
        activeTimerWebsiteDomains = normalizedDomains(from: mode?.websiteDomains ?? [])
        #if os(iOS)
        activeTimerAppSelection = mode?.appSelection
        #endif
    }

    private func applyTimerStatePolicy(_ state: SharedTimerState) {
        activeTimerWebsiteDomains = normalizedDomains(from: state.activeWebsiteDomains)
        #if os(iOS)
        if state.lastModifiedBy != DeviceInfo.currentDeviceId {
            activeTimerAppSelection = nil
        }
        #endif
    }

    private func clearTimerPolicy() {
        activeTimerWebsiteDomains = []
        #if os(iOS)
        activeTimerAppSelection = nil
        #endif
    }

    private func normalizedDomains(from domains: [String]) -> Set<String> {
        Set(domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })
    }

    /// Activate accountability blocking (syncs across devices)
    func activateAccountability() {
        guard !isAccountabilityActive else { return }
        isAccountabilityActive = true

        #if os(iOS)
        // Apply accountability-specific blocks on iOS
        do {
            try screenTimeEnforcer.applyAccountabilityBlocks(apps: localAppSelection.selection)
        } catch {
            enforcementError = error
        }

        if !isEnforcing {
            isEnforcing = true
        }

        refreshSyncedWebsiteBlockingRules()
        #elseif os(macOS)
        let requestedWebsiteDomains = websiteSyncManager.domains
        let hasWebsiteTargets = !requestedWebsiteDomains.isEmpty
        let hasMacAppTargets = !macAppBlocker.blockedBundleIds.isEmpty

        if hasMacAppTargets {
            macAppBlocker.startBlocking()
        }

        isEnforcing = hasMacAppTargets

        guard hasWebsiteTargets else {
            refreshSyncedWebsiteBlockingRules()
            return
        }

        Task { @MainActor in
            let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)
            await networkExtensionManager.loadFilterConfiguration()

            let shouldKeepEnforcing = didEnableWebsites || hasMacAppTargets
            isEnforcing = shouldKeepEnforcing

            if didEnableWebsites {
                enforcementError = nil
                refreshSyncedWebsiteBlockingRules()
            } else {
                enforcementError = networkExtensionManager.error

                if !hasMacAppTargets {
                    networkExtensionManager.disableFilter()
                }
            }
        }
        #endif
    }

    /// Deactivate accountability blocking (after partner approval)
    func deactivateAccountability() {
        guard isAccountabilityActive else { return }
        isAccountabilityActive = false

        #if os(iOS)
        screenTimeEnforcer.removeAccountabilityBlocks()
        #elseif os(macOS)
        // macOS accountability uses the same blockers as other contexts.
        #endif

        stopEnforcementIfNoActiveBlockingContext()
    }

    // MARK: - Schedule Integration

    func activateSchedule(_ schedule: FocusSchedule) {
        isScheduleContextActive = true
        activeScheduleWebsiteDomains = normalizedDomains(from: schedule.websiteDomains)

        #if os(iOS)
        if let appSelection = schedule.appSelection {
            do {
                try screenTimeEnforcer.applyScheduleBlocks(apps: appSelection)
            } catch {
                enforcementError = error
            }
        } else {
            screenTimeEnforcer.removeScheduleBlocks()
        }

        if !isEnforcing {
            isEnforcing = true
        }

        refreshSyncedWebsiteBlockingRules()
        #elseif os(macOS)
        let requestedWebsiteDomains = websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)
        let hasWebsiteTargets = !requestedWebsiteDomains.isEmpty
        let hasMacAppTargets = !macAppBlocker.blockedBundleIds.isEmpty

        if hasMacAppTargets {
            macAppBlocker.startBlocking()
        }

        isEnforcing = hasMacAppTargets

        guard hasWebsiteTargets else {
            refreshSyncedWebsiteBlockingRules()
            return
        }

        Task { @MainActor in
            let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)
            await networkExtensionManager.loadFilterConfiguration()

            let shouldKeepEnforcing = didEnableWebsites || hasMacAppTargets
            isEnforcing = shouldKeepEnforcing

            if didEnableWebsites {
                enforcementError = nil
                refreshSyncedWebsiteBlockingRules()
            } else {
                enforcementError = networkExtensionManager.error

                if !hasMacAppTargets {
                    networkExtensionManager.disableFilter()
                }
            }
        }
        #endif
    }

    func deactivateSchedule() {
        guard isScheduleContextActive else { return }

        isScheduleContextActive = false
        activeScheduleWebsiteDomains = []

        #if os(iOS)
        screenTimeEnforcer.removeScheduleBlocks()
        #elseif os(macOS)
        // macOS schedule blocking uses the same app/filter primitives as other contexts.
        #endif

        stopEnforcementIfNoActiveBlockingContext()
        if isEnforcing {
            refreshSyncedWebsiteBlockingRules()
        }
    }

    /// Check if any blocking context requires enforcement
    var hasActiveBlockingContext: Bool {
        (timerSyncManager.timerState?.isActive ?? false) ||
        isRegretPreventionActive ||
        isAccountabilityActive ||
        isFamilyLockActive ||
        isScheduleContextActive
    }

    // MARK: - Family Plan Lock Integration

    /// Handle family lock activation
    private func handleFamilyLockActivated(_ lock: AccountabilityLock) {
        guard !isFamilyLockActive else { return }
        isFamilyLockActive = true
        activeFamilyLock = lock

        // Start enforcement if not already enforcing
        if !isEnforcing {
            startEnforcement()
        }

        // Schedule expiration check
        if let expiresAt = lock.expiresAt {
            scheduleFamilyLockExpiration(at: expiresAt)
        }
    }

    /// Handle family lock deactivation
    private func handleFamilyLockDeactivated() {
        guard isFamilyLockActive else { return }
        isFamilyLockActive = false
        activeFamilyLock = nil

        // Notify user the lock has ended
        Task {
            await notifications.notifyLockExpired()
        }

        stopEnforcementIfNoActiveBlockingContext()
    }

    /// Schedule automatic deactivation when family lock expires
    private func scheduleFamilyLockExpiration(at date: Date) {
        let delay = max(0, date.timeIntervalSinceNow)
        Task {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if isFamilyLockActive, let lock = activeFamilyLock, lock.expiresAt ?? Date() <= Date() {
                handleFamilyLockDeactivated()
            }
        }
    }
}
