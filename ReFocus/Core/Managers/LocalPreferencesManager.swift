import Foundation
import SwiftUI

/// Manages local-only preferences that don't sync across devices
/// These are personal preferences about how the app behaves on this device
@MainActor
final class LocalPreferencesManager: ObservableObject {
    static let shared = LocalPreferencesManager()

    // MARK: - Published Properties

    /// When enabled, hides optional progress details and keeps the app tool-like.
    /// Reward popups, level celebrations, and companion gameplay stay disabled in every mode.
    /// When disabled, restores optional progress details without companion gameplay.
    @Published var isMinimalModeEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isMinimalModeEnabled, forKey: Keys.minimalMode)
        }
    }

    // MARK: - Private

    private enum Keys {
        static let minimalMode = "localPrefs.minimalMode"
    }

    // MARK: - Initialization

    private init() {
        // Load saved preferences with sensible defaults
        // Default to minimal mode ON for new users (calm by default)
        // This aligns with the North Star: "Using the app should feel like reclaiming control"
        if UserDefaults.standard.object(forKey: Keys.minimalMode) == nil {
            // New user - default to minimal mode for calm experience
            self.isMinimalModeEnabled = true
        } else {
            // Existing user - respect their saved preference
            self.isMinimalModeEnabled = UserDefaults.standard.bool(forKey: Keys.minimalMode)
        }
    }
}
