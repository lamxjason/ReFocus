import AppIntents
import Foundation

private func intentDialog(_ message: String) -> IntentDialog {
    IntentDialog(stringLiteral: message)
}

// MARK: - Start Focus Session Intent

struct StartFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Focus Session"
    static let description = IntentDescription("Start a focus session to block distracting apps")
    
    @Parameter(title: "Duration (minutes)", default: 25)
    var duration: Int
    
    static var parameterSummary: some ParameterSummary {
        Summary("Start a \(\.$duration) minute focus session")
    }
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // Validate duration
        let validDuration = max(5, min(duration, 180))

        let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: validDuration)
        guard result.didStart else {
            return .result(dialog: intentDialog(result.refusalDialog))
        }
        
        return .result(dialog: "Starting a \(validDuration) minute focus session. Stay focused!")
    }
    
    static let openAppWhenRun: Bool = false
}

// MARK: - Stop Focus Session Intent

struct StopFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Stop Focus Session"
    static let description = IntentDescription("Stop the current focus session")
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let timerSync = await MainActor.run { TimerSyncManager.shared }

        // A locked strict session cannot be ended by an external quick-stop.
        // Send the user to the in-app emergency exit instead of silently
        // bypassing the commitment they set.
        if await MainActor.run(body: { timerSync.isActiveSessionStrictLocked }) {
            return .result(dialog: "Your strict session is locked. Open ReFocus to use the emergency exit.")
        }

        do {
            try await timerSync.stopTimer(reason: .shortcut)
        } catch {
            await timerSync.stopLocalTimer(reason: .shortcut)
        }

        return .result(dialog: "Focus session ended.")
    }
}

// MARK: - Check Streak Intent

struct CheckStreakIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Focus Streak"
    static let description = IntentDescription("Check your current focus streak")
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let stats = await MainActor.run { StatsManager.shared }
        let streak = await MainActor.run { stats.currentStreak }

        // Report the streak as a plain fact. No level/XP vanity metric — those
        // are a retired gamification surface (see PRODUCT_PRINCIPLES.md).
        if streak > 0 {
            let dayWord = streak == 1 ? "day" : "days"
            return .result(dialog: "You've focused \(streak) \(dayWord) in a row.")
        } else {
            return .result(dialog: "No active streak yet. Start a focus session to begin one.")
        }
    }
}

// MARK: - Focus Preset Intent (15, 25, 45 min presets)

struct QuickFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Focus"
    static let description = IntentDescription("Start Focus with a preset duration")
    
    @Parameter(title: "Duration")
    var preset: FocusDurationPreset
    
    static var parameterSummary: some ParameterSummary {
        Summary("Start a \(\.$preset) focus session")
    }
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: preset.minutes)
        guard result.didStart else {
            return .result(dialog: intentDialog(result.refusalDialog))
        }
        
        return .result(dialog: "Starting a \(preset.minutes) minute focus session!")
    }
}

enum FocusDurationPreset: String, AppEnum {
    case short = "short"
    case pomodoro = "pomodoro"
    case medium = "medium"
    case long = "long"
    
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Focus Duration"
    
    static let caseDisplayRepresentations: [FocusDurationPreset: DisplayRepresentation] = [
        .short: "15 minutes",
        .pomodoro: "25 minutes (Pomodoro)",
        .medium: "45 minutes",
        .long: "60 minutes"
    ]
    
    var minutes: Int {
        switch self {
        case .short: return 15
        case .pomodoro: return 25
        case .medium: return 45
        case .long: return 60
        }
    }
}

// MARK: - App Shortcuts Provider

struct ReFocusShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartFocusIntent(),
            phrases: [
                "Start focus in \(.applicationName)",
                "Start a focus session with \(.applicationName)",
                "Focus with \(.applicationName)",
                "Help me focus with \(.applicationName)"
            ],
            shortTitle: "Start Focus",
            systemImageName: "timer"
        )
        
        AppShortcut(
            intent: QuickFocusIntent(),
            phrases: [
                "Start preset focus with \(.applicationName)",
                "Start a timed focus in \(.applicationName)"
            ],
            shortTitle: "Focus",
            systemImageName: "play.circle"
        )
        
        AppShortcut(
            intent: StopFocusIntent(),
            phrases: [
                "Stop focus in \(.applicationName)",
                "End focus session with \(.applicationName)",
                "Stop focusing with \(.applicationName)"
            ],
            shortTitle: "Stop Focus",
            systemImageName: "stop.circle"
        )
        
        AppShortcut(
            intent: CheckStreakIntent(),
            phrases: [
                "Check my streak in \(.applicationName)",
                "What's my focus streak in \(.applicationName)",
                "How long is my streak in \(.applicationName)"
            ],
            shortTitle: "Check Streak",
            systemImageName: "flame"
        )
    }
}
