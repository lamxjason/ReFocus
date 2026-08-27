import AppIntents
import SwiftUI
import WidgetKit

/// Control Center surfaces read App Group state only. They open the app
/// through URL policy instead of touching main-app singletons.
@available(iOS 18.0, *)
struct StartFocusControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.refocus.start-focus",
            provider: AppGroupSessionActiveProvider()
        ) { isActive in
            ControlWidgetButton(action: WidgetOpenURLIntent(url: Self.url(isActive: isActive))) {
                Label(isActive ? "Focusing" : "Focus", systemImage: "timer")
            }
        }
        .displayName("Start Focus")
        .description("Start a quick 25-minute focus session")
    }

    private static func url(isActive: Bool) -> URL {
        if isActive {
            return URL(string: "refocus://open?screen=focus")!
        }
        return URL(string: "refocus://start?duration=25")!
    }
}

@available(iOS 18.0, *)
struct FocusTimerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.refocus.focus-timer",
            provider: AppGroupTimerStateProvider()
        ) { value in
            ControlWidgetButton(action: WidgetOpenURLIntent(url: value.actionURL)) {
                if value.isActive {
                    Label(value.remainingText, systemImage: "timer")
                } else {
                    Label("Focus", systemImage: "timer")
                }
            }
        }
        .displayName("Focus Timer")
        .description("Open the current focus session")
    }
}

@available(iOS 18.0, *)
struct StreakDisplayControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: "com.refocus.streak",
            provider: AppGroupStreakProvider()
        ) { streak in
            ControlWidgetButton(action: WidgetOpenURLIntent(url: URL(string: "refocus://open?screen=stats")!)) {
                Label("\(streak) day streak", systemImage: "flame")
            }
        }
        .displayName("Focus Streak")
        .description("View your current focus streak")
    }
}

@available(iOS 18.0, *)
struct AppGroupSessionActiveProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        WidgetData.load().isSessionActive
    }
}

struct WidgetTimerControlState {
    let isActive: Bool
    let remainingText: String
    let actionURL: URL

    static let inactive = WidgetTimerControlState(
        isActive: false,
        remainingText: "Off",
        actionURL: URL(string: "refocus://start?duration=25")!
    )
}

@available(iOS 18.0, *)
struct AppGroupTimerStateProvider: ControlValueProvider {
    var previewValue: WidgetTimerControlState { .inactive }

    func currentValue() async throws -> WidgetTimerControlState {
        let data = WidgetData.load()
        guard data.isSessionActive else { return .inactive }
        let remaining: String
        if let end = data.sessionEndTime {
            let seconds = max(0, Int(end.timeIntervalSinceNow))
            remaining = String(format: "%d:%02d", seconds / 60, seconds % 60)
        } else {
            remaining = "Focusing"
        }
        let url = data.isSessionStrict
            ? URL(string: "refocus://open?screen=focus")!
            : URL(string: "refocus://open?screen=focus")!
        return WidgetTimerControlState(
            isActive: true,
            remainingText: remaining,
            actionURL: url
        )
    }
}

@available(iOS 18.0, *)
struct AppGroupStreakProvider: ControlValueProvider {
    var previewValue: Int { 0 }

    func currentValue() async throws -> Int {
        WidgetData.load().currentStreak
    }
}

@available(iOS 18.0, *)
struct WidgetOpenURLIntent: AppIntent {
    static var title: LocalizedStringResource = "Open ReFocus"
    static var openAppWhenRun: Bool = true

    @Parameter(title: "URL")
    var url: URL

    init() {
        self.url = URL(string: "refocus://open?screen=focus")!
    }

    init(url: URL) {
        self.url = url
    }

    func perform() async throws -> some IntentResult & OpensIntent {
        .result(opensIntent: OpenURLIntent(url))
    }
}
