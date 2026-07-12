#if os(iOS)
import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Start Focus Control (iOS 18+)

/// Control Center button to start a quick focus session
@available(iOS 18.0, *)
struct StartFocusControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.refocus.start-focus",
            provider: StartFocusValueProvider()
        ) { value in
            ControlWidgetButton(action: StartQuickFocusControlIntent()) {
                Label(value ? "Focusing" : "Focus", systemImage: "timer")
            }
        }
        .displayName("Start Focus")
        .description("Start a quick 25-minute focus session")
    }
}

@available(iOS 18.0, *)
struct StartFocusValueProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        await MainActor.run {
            TimerSyncManager.shared.timerState?.isActive ?? false
        }
    }
}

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
                try await TimerSyncManager.shared.stopTimer(completed: false)
            } catch {
                await TimerSyncManager.shared.stopLocalTimer(completed: false)
            }
        } else {
            // Start a protected 25-minute session only when ReFocus has blockers to enforce.
            let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: 25)
            _ = result
        }

        return .result()
    }
}

// MARK: - Focus Timer Control (iOS 18+)

/// Control Center toggle showing focus status with timer
@available(iOS 18.0, *)
struct FocusTimerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.refocus.focus-timer",
            provider: FocusTimerValueProvider()
        ) { value in
            ControlWidgetToggle(isOn: value.isActive, action: ToggleFocusControlIntent()) {
                if value.isActive {
                    Label {
                        Text(value.remainingText)
                    } icon: {
                        Image(systemName: "timer")
                    }
                } else {
                    Label("Focus", systemImage: "timer")
                }
            }
        }
        .displayName("Focus Timer")
        .description("Toggle focus session with timer display")
    }
}

struct FocusTimerState {
    let isActive: Bool
    let remainingText: String

    static let inactive = FocusTimerState(isActive: false, remainingText: "Off")
}

@available(iOS 18.0, *)
struct FocusTimerValueProvider: ControlValueProvider {
    var previewValue: FocusTimerState { .inactive }

    func currentValue() async throws -> FocusTimerState {
        await MainActor.run {
            guard let state = TimerSyncManager.shared.timerState,
                  state.isActive,
                  let remaining = state.remainingTime else {
                return .inactive
            }

            let minutes = Int(remaining) / 60
            let seconds = Int(remaining) % 60
            let text = String(format: "%d:%02d", minutes, seconds)

            return FocusTimerState(isActive: true, remainingText: text)
        }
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
                try await TimerSyncManager.shared.stopTimer(completed: false)
            } catch {
                await TimerSyncManager.shared.stopLocalTimer(completed: false)
            }
        }

        return .result()
    }
}

// MARK: - Streak Display Control (iOS 18+)

/// Control Center display showing current streak
@available(iOS 18.0, *)
struct StreakDisplayControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.refocus.streak",
            provider: StreakValueProvider()
        ) { value in
            ControlWidgetButton(action: OpenAppIntent()) {
                Label {
                    Text("\(value) day streak")
                } icon: {
                    Image(systemName: "flame.fill")
                }
            }
            .tint(DesignSystem.Colors.info)
        }
        .displayName("Focus Streak")
        .description("View your current focus streak")
    }
}

@available(iOS 18.0, *)
struct StreakValueProvider: ControlValueProvider {
    var previewValue: Int { 7 }

    func currentValue() async throws -> Int {
        await MainActor.run {
            StatsManager.shared.currentStreak
        }
    }
}

@available(iOS 18.0, *)
struct OpenAppIntent: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Open ReFocus"
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

#endif
