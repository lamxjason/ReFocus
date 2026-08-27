import Foundation
import SwiftUI
import Combine

/// Manages Regret Prevention Mode - auto-activates blocking during high-regret time windows
@MainActor
final class RegretPreventionManager: ObservableObject {
    static let shared = RegretPreventionManager()

    // MARK: - Published State

    @Published var config: RegretPreventionConfig {
        didSet { saveConfig() }
    }

    /// Currently active protection (nil if none)
    @Published var activeProtection: ActiveProtection?

    /// Last failed apply. A matching window is not On now.
    @Published private(set) var lastApplyFailure: String?

    /// Device Activity could not start this guard time.
    @Published private(set) var lastBackgroundWhenFailure: String?

    /// Post-session protection end time (if active)
    @Published var postSessionEndTime: Date?

    // MARK: - Private

    private let configKey = "regretPreventionConfig"
    private var checkTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Types

    struct ActiveProtection: Equatable {
        let window: RegretWindow
        let activatedAt: Date
        let reason: ProtectionReason

        enum ProtectionReason: Equatable {
            case timeWindow
            case postSession(endTime: Date)
        }

        var message: String {
            window.message
        }

        var icon: String {
            window.type.icon
        }

        var remainingTime: TimeInterval? {
            switch reason {
            case .timeWindow:
                return nil  // Time windows don't have remaining time
            case .postSession(let endTime):
                return max(0, endTime.timeIntervalSinceNow)
            }
        }
    }

    // MARK: - Init

    private init() {
        self.config = Self.loadConfig()
        setupPeriodicCheck()
    }

    // MARK: - Core Methods

    /// Check if protection should be active and update state
    func checkProtection() {
        guard config.isEnabled else {
            deactivateProtection()
            return
        }

        // Check post-session protection first (highest priority)
        if let endTime = postSessionEndTime {
            if Date() < endTime {
                if let window = config.postSessionWindow {
                    activateProtection(
                        window: window,
                        reason: .postSession(endTime: endTime)
                    )
                    return
                }
            } else {
                // Post-session window expired
                postSessionEndTime = nil
            }
        }

        // Check time-based windows
        if let activeWindow = config.activeTimeWindow() {
            activateProtection(window: activeWindow, reason: .timeWindow)
            return
        }

        // No active protection needed
        deactivateProtection()
    }

    /// Start post-session protection
    func startPostSessionProtection() {
        guard config.isEnabled,
              let window = config.postSessionWindow,
              let duration = window.durationMinutes
        else { return }

        postSessionEndTime = Date().addingTimeInterval(TimeInterval(duration * 60))
        checkProtection()
    }

    // MARK: - Protection Activation

    private func activateProtection(window: RegretWindow, reason: ActiveProtection.ProtectionReason) {
        let newProtection = ActiveProtection(
            window: window,
            activatedAt: Date(),
            reason: reason
        )

        Task { @MainActor in
            let applied = await BlockEnforcementManager.shared.activateRegretPrevention()
            if applied {
                lastApplyFailure = nil
                if activeProtection != newProtection {
                    activeProtection = newProtection
                }
                Log.Blocking.info("Regret prevention activated: \(newProtection.window.name)")
            } else {
                lastApplyFailure = ContextApplyHonestyPlanner.refusedGuardCopy
                if activeProtection != nil {
                    activeProtection = nil
                }
            }
        }
    }

    private func deactivateProtection() {
        lastApplyFailure = nil
        if activeProtection != nil {
            activeProtection = nil
            notifyBlockingDeactivated()
        }
    }

    private func notifyBlockingDeactivated() {
        BlockEnforcementManager.shared.deactivateRegretPrevention()
        Log.Blocking.info("Regret prevention deactivated")
    }

    // MARK: - Periodic Check

    private func setupPeriodicCheck() {
        // Check every 30 seconds
        checkTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkProtection()
            }
        }

        // Initial check
        checkProtection()
        syncGuardWindowsWithDeviceActivity()
    }

    // MARK: - Computed Properties

    /// Whether any protection is currently active
    var isProtectionActive: Bool {
        activeProtection != nil
    }

    /// Drop a leftover record when the store no longer owns this Guard.
    func invalidateActiveProtection() {
        guard activeProtection != nil else { return }
        lastApplyFailure = ContextApplyHonestyPlanner.refusedGuardCopy
        activeProtection = nil
    }

    /// Get formatted remaining time for post-session protection
    var formattedPostSessionRemaining: String? {
        guard let remaining = activeProtection?.remainingTime, remaining > 0 else {
            return nil
        }

        let minutes = Int(remaining) / 60
        let seconds = Int(remaining) % 60

        if minutes > 0 {
            return "\(minutes)m \(seconds)s remaining"
        } else {
            return "\(seconds)s remaining"
        }
    }

    /// Message explaining current protection status
    var statusMessage: String {
        guard config.isEnabled else {
            return "Guard times are off"
        }

        if let protection = activeProtection {
            return protection.message
        }

        if let lastApplyFailure {
            return lastApplyFailure
        }

        if let lastBackgroundWhenFailure {
            return lastBackgroundWhenFailure
        }

        #if os(macOS)
        return MacBackgroundWhenPlanner.guardNeedsProcessCopy
        #endif

        // Check upcoming windows
        let enabledCount = config.enabledWindows.count
        if enabledCount > 0 {
            return "\(enabledCount) guard time\(enabledCount == 1 ? "" : "s") ready"
        }

        return "No guard times selected"
    }

    // MARK: - Persistence

    private static func loadConfig() -> RegretPreventionConfig {
        guard let data = UserDefaults.standard.data(forKey: "regretPreventionConfig"),
              let config = try? JSONDecoder().decode(RegretPreventionConfig.self, from: data)
        else {
            return RegretPreventionConfig()
        }
        return config
    }

    private var suppressGuardBackgroundSync = false

    private func saveConfig() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: configKey)
        }
        if !suppressGuardBackgroundSync {
            syncGuardWindowsWithDeviceActivity()
        }
    }

    func syncGuardWindowsWithDeviceActivity() {
        #if os(iOS)
        if config.isEnabled {
            let failed = DeviceActivityScheduler.shared.registerRegretWindows(
                config.windows,
                selectionTokens: SharedSelectionTokens(
                    selection: BlockEnforcementManager.shared.localAppSelection.selection
                )
            )
            if failed.isEmpty {
                lastBackgroundWhenFailure = nil
            } else {
                lastBackgroundWhenFailure = DeviceActivityBudgetPlanner.guardBackgroundWhenFailedCopy
                disableFailedGuardWindows(failed)
            }
        } else {
            DeviceActivityScheduler.shared.unregisterRegretWindows()
            lastBackgroundWhenFailure = nil
        }
        #endif
    }

    private func disableFailedGuardWindows(_ ids: [UUID]) {
        var next = config
        var changed = false
        for id in ids {
            guard var window = next.windows.first(where: { $0.id == id }), window.isEnabled else {
                continue
            }
            window.isEnabled = false
            next.updateWindow(window)
            changed = true
        }
        guard changed else { return }
        suppressGuardBackgroundSync = true
        config = next
        suppressGuardBackgroundSync = false
        checkProtection()
    }

    /// Reset to defaults
    func resetToDefaults() {
        config = RegretPreventionConfig()
        postSessionEndTime = nil
        checkProtection()
    }

    /// Cross-account safety: regret-window config lives under a global
    /// UserDefaults key, so a different signed-in account would inherit the
    /// previous account's guard windows (and any active protection).
    func clearLocalStateForAccountChange() {
        UserDefaults.standard.removeObject(forKey: configKey)
        resetToDefaults()
    }
}
