import Foundation
import WidgetKit

/// Manages data sharing between the main app and widgets via App Group
@MainActor
final class WidgetDataManager {
    static let shared = WidgetDataManager()
    
    private let appGroupId = "group.com.refocus.shared"
    private var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupId)
    }
    
    private init() {}
    
    // MARK: - Update Widget Data
    
    /// Update session state for active focus session
    func updateSessionState(isActive: Bool, endTime: Date?) {
        defaults?.set(isActive, forKey: WidgetSharedKeys.isSessionActive)
        if let endTime = endTime {
            defaults?.set(endTime, forKey: WidgetSharedKeys.sessionEndTime)
        } else {
            defaults?.removeObject(forKey: WidgetSharedKeys.sessionEndTime)
        }
        defaults?.set(
            isActive && TimerSyncManager.shared.isActiveSessionStrictLocked,
            forKey: WidgetSharedKeys.isSessionStrict
        )
        
        reloadWidgets()
    }
    
    /// Update streak and focus minutes after session completion (no XP/level).
    func updateStats(streak: Int, todayMinutes: Int, totalMinutes: Int) {
        defaults?.set(streak, forKey: WidgetSharedKeys.currentStreak)
        defaults?.removeObject(forKey: "widget_level")
        defaults?.set(todayMinutes, forKey: WidgetSharedKeys.todayFocusMinutes)
        defaults?.set(totalMinutes, forKey: WidgetSharedKeys.totalFocusMinutes)
        
        reloadWidgets()
    }
    
    // MARK: - Widget Refresh
    
    /// Request all widgets to reload their timelines
    func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
