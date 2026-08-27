import Foundation

#if os(iOS)
import FamilyControls
import ManagedSettings

/// Named stores for different blocking contexts
/// Most restrictive setting wins when multiple stores have shields
extension ManagedSettingsStore.Name {
    /// Timer-based blocking (manual sessions)
    nonisolated(unsafe) static let timer = Self("timer")
    /// Schedule-based blocking (automatic schedules)
    nonisolated(unsafe) static let schedule = Self("schedule")
    /// Regret prevention blocking
    nonisolated(unsafe) static let regretPrevention = Self("regretPrevention")
    /// Hard mode blocking (most restrictive)
    nonisolated(unsafe) static let hardMode = Self("hardMode")
    /// Accountability partner blocking (requires partner approval to unlock)
    nonisolated(unsafe) static let accountability = Self("accountability")
    /// Family plan lock — must survive timer teardown
    nonisolated(unsafe) static let familyLock = Self("familyLock")
    /// Focus Filter "blocking only" — must survive timer teardown
    nonisolated(unsafe) static let focusFilter = Self("focusFilter")
}

/// Manages Screen Time API enforcement on iOS
/// Uses multiple named ManagedSettingsStores for context-specific blocking
@MainActor
final class iOSBlockEnforcer: ObservableObject {

    // MARK: - Published State

    @Published private(set) var isAuthorized: Bool = false
    @Published private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    @Published private(set) var authorizationError: Error?
    @Published private(set) var activeStores: Set<ManagedSettingsStore.Name> = []

    // MARK: - ManagedSettings (Named Stores)

    /// Default store for backward compatibility
    private let defaultStore = ManagedSettingsStore()

    /// Timer session store
    private let timerStore = ManagedSettingsStore(named: .timer)

    /// Schedule-based store
    private let scheduleStore = ManagedSettingsStore(named: .schedule)

    /// Regret prevention store
    private let regretPreventionStore = ManagedSettingsStore(named: .regretPrevention)

    /// Hard mode store (most restrictive)
    private let hardModeStore = ManagedSettingsStore(named: .hardMode)

    /// Accountability partner store
    private let accountabilityStore = ManagedSettingsStore(named: .accountability)

    /// Family lock store
    private let familyLockStore = ManagedSettingsStore(named: .familyLock)

    /// Focus Filter blocking-only store
    private let focusFilterStore = ManagedSettingsStore(named: .focusFilter)

    init() {
        checkAuthorizationStatus()
    }

    // MARK: - Authorization

    /// Check current authorization status
    func checkAuthorizationStatus() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
        isAuthorized = authorizationStatus == .approved
    }

    /// Request Screen Time authorization
    func requestAuthorization() async throws {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorizationStatus = AuthorizationCenter.shared.authorizationStatus
            isAuthorized = authorizationStatus == .approved
            authorizationError = nil
        } catch {
            authorizationError = error
            authorizationStatus = AuthorizationCenter.shared.authorizationStatus
            isAuthorized = authorizationStatus == .approved
            throw error
        }
    }

    // MARK: - Block Enforcement (Default Store - Backward Compatibility)

    /// Apply blocks for the selected apps and websites using default store
    func applyBlocks(apps: FamilyActivitySelection, websites: Set<String>) throws {
        try applyBlocks(apps: apps, websites: websites, to: .timer)
    }

    /// Remove all blocks from default store
    func removeAllBlocks() {
        removeBlocks(from: .timer)
    }

    // MARK: - Context-Specific Blocking

    /// Apply blocks to a specific named store
    func applyBlocks(apps: FamilyActivitySelection, websites: Set<String>, to storeName: ManagedSettingsStore.Name) throws {
        guard isAuthorized else {
            throw iOSBlockEnforcerError.notAuthorized
        }

        let store = getStore(for: storeName)

        // Apply app blocks
        if !apps.applicationTokens.isEmpty {
            store.shield.applications = apps.applicationTokens
        } else {
            store.shield.applications = nil
        }

        // Apply category blocks
        if !apps.categoryTokens.isEmpty {
            store.shield.applicationCategories = .specific(apps.categoryTokens)
        } else {
            store.shield.applicationCategories = nil
        }

        // Apply website blocks from FamilyActivitySelection (device-specific tokens).
        // Clear when empty so a re-apply with no web tokens cannot leave stale
        // domain shields behind (apps/categories above already clear on empty).
        if !apps.webDomainTokens.isEmpty {
            store.shield.webDomains = apps.webDomainTokens
        } else {
            store.shield.webDomains = nil
        }

        let hasTokens = !apps.applicationTokens.isEmpty
            || !apps.categoryTokens.isEmpty
            || !apps.webDomainTokens.isEmpty
        if hasTokens {
            activeStores.insert(storeName)
        } else {
            activeStores.remove(storeName)
        }
    }

    /// Remove blocks from a specific named store
    func removeBlocks(from storeName: ManagedSettingsStore.Name) {
        let store = getStore(for: storeName)
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        activeStores.remove(storeName)
    }

    /// Apply schedule-based blocking
    func applyScheduleBlocks(apps: FamilyActivitySelection) throws {
        try applyBlocks(apps: apps, websites: [], to: .schedule)
    }

    /// Remove schedule blocks
    func removeScheduleBlocks() {
        removeBlocks(from: .schedule)
    }

    /// Apply regret prevention blocks
    func applyRegretPreventionBlocks(apps: FamilyActivitySelection) throws {
        try applyBlocks(apps: apps, websites: [], to: .regretPrevention)
    }

    /// Remove regret prevention blocks
    func removeRegretPreventionBlocks() {
        removeBlocks(from: .regretPrevention)
    }

    // MARK: - Accountability Partner Blocking

    /// Apply accountability blocks (requires partner approval to remove)
    func applyAccountabilityBlocks(apps: FamilyActivitySelection) throws {
        try applyBlocks(apps: apps, websites: [], to: .accountability)
    }

    /// Remove accountability blocks (after partner approval)
    func removeAccountabilityBlocks() {
        removeBlocks(from: .accountability)
    }

    func applyFamilyLockBlocks(apps: FamilyActivitySelection) throws {
        try applyBlocks(apps: apps, websites: [], to: .familyLock)
    }

    func removeFamilyLockBlocks() {
        removeBlocks(from: .familyLock)
    }

    func applyFocusFilterBlocks(apps: FamilyActivitySelection) throws {
        try applyBlocks(apps: apps, websites: [], to: .focusFilter)
    }

    func removeFocusFilterBlocks() {
        removeBlocks(from: .focusFilter)
    }

    // MARK: - Privacy-Safe Enforcement Reporting

    /// Reports only how many local app/category selections were requested and
    /// whether the timer store accepted them. Opaque Screen Time tokens never
    /// leave this manager.
    func timerEnforcementOutcome(
        for apps: FamilyActivitySelection
    ) -> LocalEnforcementLayerOutcome {
        checkAuthorizationStatus()
        let targetCount = apps.applicationTokens.count + apps.categoryTokens.count

        guard targetCount > 0 else {
            return .inactive()
        }
        guard isAuthorized else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .failed,
                reasonCode: .screenTimeDenied
            )
        }
        guard activeStores.contains(.timer) else {
            return LocalEnforcementLayerOutcome(
                targetCount: targetCount,
                state: .failed,
                reasonCode: .internalError
            )
        }

        return LocalEnforcementLayerOutcome(
            targetCount: targetCount,
            state: .active,
            reasonCode: .none
        )
    }

    func timerClearOutcome(
        previousTargetCount: Int
    ) -> LocalEnforcementLayerOutcome {
        guard !activeStores.contains(.timer) else {
            return LocalEnforcementLayerOutcome(
                targetCount: previousTargetCount,
                state: .failed,
                reasonCode: .internalError
            )
        }
        return .inactive(previousTargetCount: previousTargetCount)
    }

    // MARK: - Helper Methods

    private func getStore(for name: ManagedSettingsStore.Name) -> ManagedSettingsStore {
        switch name {
        case .timer:
            return timerStore
        case .schedule:
            return scheduleStore
        case .regretPrevention:
            return regretPreventionStore
        case .hardMode:
            return hardModeStore
        case .accountability:
            return accountabilityStore
        case .familyLock:
            return familyLockStore
        case .focusFilter:
            return focusFilterStore
        default:
            return defaultStore
        }
    }

    /// Check if any store is currently enforcing
    var isAnyStoreActive: Bool {
        !activeStores.isEmpty
    }

    func isStoreActive(_ name: ManagedSettingsStore.Name) -> Bool {
        activeStores.contains(name)
    }
}

// MARK: - Errors

enum iOSBlockEnforcerError: LocalizedError {
    case notAuthorized

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Screen Time authorization is required to block apps and websites."
        }
    }
}
#endif
