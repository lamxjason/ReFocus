import WidgetKit
import SwiftUI

/// Main widget bundle containing all ReFocus widgets
@main
struct ReFocusWidgetBundle: WidgetBundle {
    var body: some Widget {
        StreakWidget()
        FocusStatusWidget()
        QuickStartWidget()
        FocusLiveActivity()
        if #available(iOS 18.0, *) {
            StartFocusControl()
            FocusTimerControl()
            StreakDisplayControl()
        }
    }
}

// MARK: - Shared Data Provider

/// Shared data structure for widgets — calm progress only (no XP/level).
struct WidgetData {
    let currentStreak: Int
    let totalFocusMinutes: Int
    let isSessionActive: Bool
    let sessionEndTime: Date?
    let todayFocusMinutes: Int
    let isSessionStrict: Bool

    static let placeholder = WidgetData(
        currentStreak: 0,
        totalFocusMinutes: 0,
        isSessionActive: false,
        sessionEndTime: nil,
        todayFocusMinutes: 0,
        isSessionStrict: false
    )

    static func load() -> WidgetData {
        let defaults = UserDefaults(suiteName: "group.com.refocus.shared")
        let recordedActive = defaults?.bool(forKey: "widget_isSessionActive") ?? false
        let endTime = defaults?.object(forKey: "widget_sessionEndTime") as? Date
        let now = Date()
        let stillActive = recordedActive && (endTime == nil || now < endTime!)
        return WidgetData(
            currentStreak: defaults?.integer(forKey: "widget_currentStreak") ?? 0,
            totalFocusMinutes: defaults?.integer(forKey: "widget_totalFocusMinutes") ?? 0,
            isSessionActive: stillActive,
            sessionEndTime: endTime,
            todayFocusMinutes: defaults?.integer(forKey: "widget_todayFocusMinutes") ?? 0,
            isSessionStrict: defaults?.bool(forKey: "widget_isSessionStrict") ?? false
        )
    }
}

// MARK: - Widget Colors
// Hex mirrors of DesignSystem.Colors — widget target cannot import DesignSystem.

extension Color {
    static let widgetBackground = Color(widgetHex: 0x0B0C0F)
    static let widgetSurface = Color(widgetHex: 0x16171C)
    static let widgetCard = Color(widgetHex: 0x1C1D22)
    static let widgetAccent = Color(widgetHex: 0xF2F3F7)
    static let widgetTextPrimary = Color(widgetHex: 0xF2F3F7)
    static let widgetTextSecondary = Color(widgetHex: 0x9AA1AE)
    static let widgetTextTertiary = Color(widgetHex: 0x8B919E)
    static let widgetBorder = Color(widgetHex: 0x2E3038)
    static let widgetRingTrack = Color(widgetHex: 0x2A2C34)
    /// Quiet destructive — same calm “Leave early” tone as in-app / Live Activity.
    static let widgetLeaveEarly = Color(widgetHex: 0xC47884)
    /// Legacy alias kept neutral (no orange streak chrome).
    static let widgetStreak = Color(widgetHex: 0x9AA1AE)
}

private extension Color {
    init(widgetHex: UInt32) {
        self.init(
            red: Double((widgetHex >> 16) & 0xFF) / 255,
            green: Double((widgetHex >> 8) & 0xFF) / 255,
            blue: Double(widgetHex & 0xFF) / 255
        )
    }
}
