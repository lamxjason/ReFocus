import Foundation

/// First-viewport copy for the schedule editor. Never claims a block is on.
enum ScheduleEditorCopyPlanner {
    static let subtitle = "Days, time, and blocks."

    static func title(isEditing: Bool) -> String {
        isEditing ? "Edit schedule" : "New schedule"
    }

    static func clockLabel(minutes: Int) -> String {
        let normalized = ((minutes % (24 * 60)) + (24 * 60)) % (24 * 60)
        let hour24 = normalized / 60
        let minute = normalized % 60
        let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
        let suffix = hour24 < 12 ? "AM" : "PM"
        return "\(hour12):\(String(format: "%02d", minute)) \(suffix)"
    }

    static func timeDetail(startMinutes: Int, endMinutes: Int) -> String {
        "\(clockLabel(minutes: startMinutes)) – \(clockLabel(minutes: endMinutes))"
    }

    enum DaysSummary: Equatable, Sendable {
        case none
        case weekdays
        case weekend
        case everyDay
        case custom(String)
    }

    static func daysSummary(
        isEmpty: Bool,
        isWeekdays: Bool,
        isWeekend: Bool,
        isEveryDay: Bool,
        customLabel: String
    ) -> DaysSummary {
        if isEmpty { return .none }
        if isWeekdays { return .weekdays }
        if isWeekend { return .weekend }
        if isEveryDay { return .everyDay }
        return .custom(customLabel)
    }

    static func daysDetail(_ summary: DaysSummary) -> String {
        switch summary {
        case .none: return "Choose days."
        case .weekdays: return "Weekdays"
        case .weekend: return "Weekend"
        case .everyDay: return "Every day"
        case .custom(let label): return label
        }
    }

    static func blocksDetail(appCount: Int, siteCount: Int) -> String {
        switch (appCount, siteCount) {
        case (0, 0):
            return "Choose apps or sites."
        case (let apps, 0):
            return apps == 1 ? "1 app" : "\(apps) apps"
        case (0, let sites):
            return sites == 1 ? "1 site" : "\(sites) sites"
        default:
            let apps = appCount == 1 ? "1 app" : "\(appCount) apps"
            let sites = siteCount == 1 ? "1 site" : "\(siteCount) sites"
            return "\(apps), \(sites)"
        }
    }

    static func automaticName(daysDetail: String, timeDetail: String) -> String {
        if daysDetail == Self.daysDetail(.none) {
            return timeDetail
        }
        return "\(daysDetail) · \(timeDetail)"
    }
}
