import Foundation
import SwiftUI

/// Manages saved focus modes (presets)
@MainActor
final class FocusModeManager: ObservableObject {
    static let shared = FocusModeManager()

    // MARK: - Published State

    @Published var modes: [FocusMode] = []
    @Published var selectedModeId: UUID?

    // MARK: - Storage Keys

    private let modesKey = "savedFocusModes"
    private let selectedModeKey = "selectedFocusModeId"

    // MARK: - Init

    private init() {
        loadModes()
    }

    // MARK: - Computed

    var selectedMode: FocusMode? {
        guard let id = selectedModeId else { return modes.first }
        return modes.first { $0.id == id }
    }

    // MARK: - Mode Management

    func addMode(_ mode: FocusMode, syncToServer: Bool = true) {
        modes.append(mode)
        saveModes()

        if syncToServer && FocusModeSyncManager.shared.canAttemptPremiumSync {
            // Sync to server
            Task {
                do {
                    try await FocusModeSyncManager.shared.pushMode(mode)
                } catch {
                    Log.Sync.error("Failed to sync new focus mode", error: error)
                }
            }
        }
    }

    func updateMode(_ mode: FocusMode, syncToServer: Bool = true) {
        if let index = modes.firstIndex(where: { $0.id == mode.id }) {
            modes[index] = mode
            saveModes()

            if syncToServer && FocusModeSyncManager.shared.canAttemptPremiumSync {
                // Sync to server
                Task {
                    do {
                        try await FocusModeSyncManager.shared.updateMode(mode)
                    } catch {
                        Log.Sync.error("Failed to sync updated focus mode", error: error)
                    }
                }
            }
        }
    }

    func deleteMode(_ mode: FocusMode, syncToServer: Bool = true) {
        modes.removeAll { $0.id == mode.id }
        if selectedModeId == mode.id {
            selectedModeId = nil
        }
        saveModes()

        if syncToServer && FocusModeSyncManager.shared.canAttemptPremiumSync {
            // Sync to server
            Task {
                do {
                    try await FocusModeSyncManager.shared.deleteMode(mode)
                } catch {
                    Log.Sync.error("Failed to sync deleted focus mode", error: error)
                }
            }
        }
    }

    func upsertModeFromSync(_ mode: FocusMode) {
        if let index = modes.firstIndex(where: { $0.id == mode.id }) {
            modes[index] = mode
        } else {
            modes.append(mode)
        }
        saveModes()
    }

    func deleteModeFromSync(id: UUID) {
        modes.removeAll { $0.id == id }
        if selectedModeId == id {
            selectedModeId = nil
        }
        saveModes()
    }

    func selectMode(_ mode: FocusMode?) {
        selectedModeId = mode?.id
        UserDefaults.standard.set(selectedModeId?.uuidString, forKey: selectedModeKey)

        // Update last used
        if var mode = mode, let index = modes.firstIndex(where: { $0.id == mode.id }) {
            mode.lastUsedAt = Date()
            modes[index] = mode
            saveModes()
        }
    }

    func duplicateMode(_ mode: FocusMode) {
        var newMode = mode
        newMode.id = UUID()
        newMode.name = "\(mode.name) Copy"
        newMode.createdAt = Date()
        newMode.lastUsedAt = nil
        addMode(newMode)
    }

    func clearLocalAppSelections() -> Int {
        var clearedCount = 0

        #if os(iOS)
        for index in modes.indices {
            guard modes[index].appSelectionData != nil else { continue }
            var mode = modes[index]
            mode.appSelectionData = nil
            modes[index] = mode
            clearedCount += 1
        }

        if clearedCount > 0 {
            saveModes()
        }
        #endif

        return clearedCount
    }

    // MARK: - Persistence

    /// Cross-account safety: drop the previous account's modes and restore
    /// the default presets for the newly signed-in account.
    func resetForAccountChange() {
        modes = FocusMode.defaults
        selectedModeId = nil
        UserDefaults.standard.removeObject(forKey: selectedModeKey)
        saveModes()
    }

    private func saveModes() {
        do {
            let data = try JSONEncoder().encode(modes)
            UserDefaults.standard.set(data, forKey: modesKey)
        } catch {
            print("Failed to save focus modes: \(error)")
        }
    }

    private func loadModes() {
        // Load saved modes
        if let data = UserDefaults.standard.data(forKey: modesKey),
           let savedModes = try? JSONDecoder().decode([FocusMode].self, from: data) {
            modes = savedModes
        }

        // Add default modes if none exist
        if modes.isEmpty {
            modes = FocusMode.defaults
            saveModes()
        } else {
            // Migrate existing modes to add themeGradient if missing
            migrateModesWithGradients()
        }

        // Load selected mode
        if let idString = UserDefaults.standard.string(forKey: selectedModeKey),
           let id = UUID(uuidString: idString) {
            selectedModeId = id
        }
    }

    /// Migrate existing modes to use the new themeGradient system
    private func migrateModesWithGradients() {
        var needsSave = false

        for index in modes.indices {
            // Only migrate if themeGradient is nil
            guard modes[index].themeGradient == nil else { continue }

            // Map known default modes by name to their proper gradients
            let gradient: ThemeGradient?
            switch modes[index].name {
            case "Focus", "Quick Focus":
                gradient = .amber
            case "Deep work", "Deep Work":
                gradient = .violet
            case "Quiet hour", "Dream Session":
                gradient = .slate
            default:
                // For custom modes, derive gradient from color
                gradient = ThemeGradient.from(hex: modes[index].color)
            }

            modes[index].themeGradient = gradient
            needsSave = true
        }

        if needsSave {
            saveModes()
        }
    }

    // MARK: - Quick Create

    func createMode(
        name: String,
        icon: String = "timer",
        color: String = "DDE3F1",
        duration: TimeInterval,
        isStrictMode: Bool = false
    ) -> FocusMode {
        let mode = FocusMode(
            name: name,
            icon: icon,
            color: color,
            duration: duration,
            isStrictMode: isStrictMode
        )
        addMode(mode)
        return mode
    }
}
