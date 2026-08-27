import Foundation

/// Shared widget/Live Activity identity keys in the App Group.
enum WidgetSharedKeys {
    static let suiteName = "group.com.refocus.shared"
    static let currentStreak = "widget_currentStreak"
    static let totalFocusMinutes = "widget_totalFocusMinutes"
    static let isSessionActive = "widget_isSessionActive"
    static let sessionEndTime = "widget_sessionEndTime"
    static let todayFocusMinutes = "widget_todayFocusMinutes"
    static let isSessionStrict = "widget_isSessionStrict"
    static let liveActivityId = "liveActivity.currentActivityId"
}

/// Timeline dates for a home-screen widget that tracks a focus session.
enum WidgetSessionTimelinePlanner {
    /// Returns the snapshot date plus a session-end date when the session is
    /// still running, so the widget flips to idle at the real boundary.
    static func entryDates(now: Date, isSessionActive: Bool, sessionEndTime: Date?) -> [Date] {
        var dates = [now]
        if isSessionActive, let endTime = sessionEndTime, endTime > now {
            dates.append(endTime)
        }
        return dates
    }

    static func isActive(at date: Date, recordedActive: Bool, sessionEndTime: Date?) -> Bool {
        guard recordedActive else { return false }
        guard let sessionEndTime else { return true }
        return date < sessionEndTime
    }

    static func nextRefresh(now: Date, isSessionActive: Bool, sessionEndTime: Date?) -> Date {
        if isSessionActive, let sessionEndTime, sessionEndTime > now {
            return min(sessionEndTime, now.addingTimeInterval(5 * 60))
        }
        return now.addingTimeInterval(30 * 60)
    }
}

enum LiveActivityIdentityStore {
    static func persist(_ id: String, defaults: UserDefaults) {
        defaults.set(id, forKey: WidgetSharedKeys.liveActivityId)
    }

    static func load(from defaults: UserDefaults) -> String? {
        defaults.string(forKey: WidgetSharedKeys.liveActivityId)
    }

    static func clear(in defaults: UserDefaults) {
        defaults.removeObject(forKey: WidgetSharedKeys.liveActivityId)
    }
}
