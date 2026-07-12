import Foundation
#if os(iOS)
import UIKit
import Intents
#endif

/// Manages integration with iOS system Focus modes
@MainActor
final class SystemFocusManager: ObservableObject {
    static let shared = SystemFocusManager()

    /// Whether the user has any system Focus mode active
    @Published private(set) var isSystemFocusActive: Bool = false

    /// The name of the current system Focus (if available)
    @Published private(set) var currentFocusName: String?

    #if os(iOS)
    /// Focus Status sharing permission without triggering a prompt.
    @Published private(set) var focusAuthorizationStatus: INFocusStatusAuthorizationStatus = .notDetermined
    #endif

    private init() {
        #if os(iOS)
        startMonitoring()
        #endif
    }

    // MARK: - Focus State Monitoring

    #if os(iOS)
    private func startMonitoring() {
        // Monitor for Focus state changes using Notification Center
        // iOS 15+ posts notifications when Focus state changes
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                if self?.isSyncWithSystemFocusEnabled == true {
                    self?.requestFocusStatusAuthorization()
                }
            }
        }
    }

    private func refreshFocusStateIfAuthorized() {
        if #available(iOS 15.0, *) {
            let focusCenter = INFocusStatusCenter.default
            focusAuthorizationStatus = focusCenter.authorizationStatus
            updateFocusStateFromAuthorization(focusAuthorizationStatus)
        }
    }

    func requestFocusStatusAuthorization() {
        if #available(iOS 15.0, *) {
            INFocusStatusCenter.default.requestAuthorization { [weak self] status in
                Task { @MainActor [weak self] in
                    self?.focusAuthorizationStatus = status
                    self?.updateFocusStateFromAuthorization(status)
                }
            }
        }
    }

    private func updateFocusStateFromAuthorization(_ status: INFocusStatusAuthorizationStatus) {
        guard status == .authorized else {
            isSystemFocusActive = false
            currentFocusName = nil
            return
        }

        let isFocused = INFocusStatusCenter.default.focusStatus.isFocused ?? false
        isSystemFocusActive = isFocused
        // Focus name is not directly available via public API
        currentFocusName = isFocused ? "Focus" : nil
    }
    #endif

    // MARK: - Integration Helpers

    var focusStatusSubtitle: String {
        #if os(iOS)
        switch focusAuthorizationStatus {
        case .notDetermined:
            return "Permission not requested"
        case .restricted:
            return "Unavailable"
        case .denied:
            return "Access denied"
        case .authorized:
            return isSystemFocusActive ? (currentFocusName ?? "Active") : "Not active"
        @unknown default:
            return "Unavailable"
        }
        #else
        return "Unavailable"
        #endif
    }

    /// Check if ReFocus should auto-block based on system Focus
    var shouldAutoBlock: Bool {
        isSystemFocusActive && UserDefaults.standard.bool(forKey: "syncWithSystemFocus")
    }

    /// Enable/disable sync with system Focus
    func setSyncWithSystemFocus(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: "syncWithSystemFocus")
        #if os(iOS)
        if enabled {
            requestFocusStatusAuthorization()
        } else {
            isSystemFocusActive = false
            currentFocusName = nil
        }
        #endif
    }

    /// Check if sync with system Focus is enabled
    var isSyncWithSystemFocusEnabled: Bool {
        UserDefaults.standard.bool(forKey: "syncWithSystemFocus")
    }
}
