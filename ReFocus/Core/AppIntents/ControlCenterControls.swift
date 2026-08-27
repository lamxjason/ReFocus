#if os(iOS)
import AppIntents
import WidgetKit

// MARK: - Control Center start/stop intents (iOS 18+)

/// Live Control Center chrome is the widget bundle.
/// These main-app intents stay for Shortcuts / contracted start-stop fallback.
@available(iOS 18.0, *)
struct StartQuickFocusControlIntent: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Start Quick Focus"
    static let isDiscoverable = true

    func perform() async throws -> some IntentResult {
        let isActive = await MainActor.run {
            TimerSyncManager.shared.timerState?.isActive ?? false
        }

        if isActive {
            // A locked strict session cannot be ended from Control Center;
            // honor the commitment (in-app emergency exit is the only way out).
            let locked = await MainActor.run { TimerSyncManager.shared.isActiveSessionStrictLocked }
            if locked { return .result() }
            // Stop the current session
            do {
                try await TimerSyncManager.shared.stopTimer(reason: .controlCenter)
            } catch {
                await TimerSyncManager.shared.stopLocalTimer(reason: .controlCenter)
            }
        } else {
            // Start a protected 25-minute session only when ReFocus has blockers to enforce.
            let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: 25)
            _ = result
        }

        return .result()
    }
}

@available(iOS 18.0, *)
struct ToggleFocusControlIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Toggle Focus"

    @Parameter(title: "Focus Active")
    var value: Bool

    func perform() async throws -> some IntentResult {
        if value {
            let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: 25)
            _ = result
        } else {
            // A locked strict session cannot be ended from Control Center;
            // honor the commitment (in-app emergency exit is the only way out).
            let locked = await MainActor.run { TimerSyncManager.shared.isActiveSessionStrictLocked }
            if locked { return .result() }
            do {
                try await TimerSyncManager.shared.stopTimer(reason: .controlCenter)
            } catch {
                await TimerSyncManager.shared.stopLocalTimer(reason: .controlCenter)
            }
        }

        return .result()
    }
}

#endif
