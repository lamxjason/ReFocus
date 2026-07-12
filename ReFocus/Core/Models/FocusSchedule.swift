import Foundation
import SwiftUI
#if os(iOS)
import FamilyControls
#endif

/// Days of the week for scheduling
enum Weekday: Int, Codable, CaseIterable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    var shortName: String {
        switch self {
        case .sunday: return "Sun"
        case .monday: return "Mon"
        case .tuesday: return "Tue"
        case .wednesday: return "Wed"
        case .thursday: return "Thu"
        case .friday: return "Fri"
        case .saturday: return "Sat"
        }
    }

    var initial: String {
        switch self {
        case .sunday: return "S"
        case .monday: return "M"
        case .tuesday: return "T"
        case .wednesday: return "W"
        case .thursday: return "T"
        case .friday: return "F"
        case .saturday: return "S"
        }
    }

    static var weekdays: [Weekday] {
        [.monday, .tuesday, .wednesday, .thursday, .friday]
    }

    static var weekend: [Weekday] {
        [.saturday, .sunday]
    }
}

/// A recurring focus schedule
struct FocusSchedule: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var startTime: TimeComponents
    var endTime: TimeComponents
    var days: Set<Weekday>
    var isEnabled: Bool
    var isStrictMode: Bool
    var focusModeId: UUID?  // Legacy - prefer direct app selection
    var themeGradient: ThemeGradient

    // Direct app/website blocking (similar to FocusMode)
    var appSelectionData: Data?
    var websiteDomains: [String] = []

    #if os(iOS)
    /// Decoded app selection for iOS
    var appSelection: FamilyActivitySelection? {
        get {
            guard let data = appSelectionData else { return nil }
            return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        }
        set {
            appSelectionData = try? JSONEncoder().encode(newValue)
        }
    }

    /// Number of blocked apps
    var blockedAppsCount: Int {
        appSelection?.applicationTokens.count ?? 0
    }

    /// Number of blocked website categories
    var blockedCategoriesCount: Int {
        appSelection?.categoryTokens.count ?? 0
    }
    #else
    var blockedAppsCount: Int { 0 }
    var blockedCategoriesCount: Int { 0 }
    #endif

    /// Total blocked items for display
    var totalBlockedCount: Int {
        blockedAppsCount + websiteDomains.count
    }

    /// Convenience color accessor
    var primaryColor: Color {
        themeGradient.primaryColor
    }

    /// Rich gradient for backgrounds
    var gradient: LinearGradient {
        themeGradient.gradient
    }

    /// Subtle gradient for cards
    var cardGradient: LinearGradient {
        themeGradient.cardGradient
    }

    var isValid: Bool {
        !days.isEmpty && startTime < endTime
    }

    var daysDescription: String {
        if days == Set(Weekday.weekdays) {
            return "Weekdays"
        } else if days == Set(Weekday.weekend) {
            return "Weekend"
        } else if days == Set(Weekday.allCases) {
            return "Every day"
        } else {
            return days.sorted { $0.rawValue < $1.rawValue }
                .map { $0.shortName }
                .joined(separator: ", ")
        }
    }

    var timeRangeDescription: String {
        "\(startTime.formatted) - \(endTime.formatted)"
    }

    static let `default` = FocusSchedule(
        id: UUID(),
        name: "",
        startTime: TimeComponents(hour: 9, minute: 0),
        endTime: TimeComponents(hour: 17, minute: 0),
        days: Set(Weekday.weekdays),
        isEnabled: true,
        isStrictMode: false,
        focusModeId: nil,
        themeGradient: .violet,
        appSelectionData: nil,
        websiteDomains: []
    )

    /// Create a duplicate of this schedule with a new ID and modified name
    func duplicate() -> FocusSchedule {
        FocusSchedule(
            id: UUID(),
            name: "\(name) Copy",
            startTime: startTime,
            endTime: endTime,
            days: days,
            isEnabled: false,  // Start disabled
            isStrictMode: isStrictMode,
            focusModeId: focusModeId,
            themeGradient: themeGradient,
            appSelectionData: appSelectionData,
            websiteDomains: websiteDomains
        )
    }
}

/// Outcome-based templates that create real recurring schedule policies.
struct ScheduleStarterTemplate: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let themeGradient: ThemeGradient
    let startTime: TimeComponents
    let endTime: TimeComponents
    let days: [Weekday]
    let isStrictMode: Bool
    let websiteDomains: [String]

    var timeRangeLabel: String {
        "\(startTime.formatted) - \(endTime.formatted)"
    }

    var daysLabel: String {
        let daySet = Set(days)

        if daySet == Set(Weekday.weekdays) {
            return "Weekdays"
        } else if daySet == Set(Weekday.weekend) {
            return "Weekend"
        } else if daySet == Set(Weekday.allCases) {
            return "Every day"
        } else {
            return days
                .sorted { $0.rawValue < $1.rawValue }
                .map { $0.shortName }
                .joined(separator: ", ")
        }
    }

    var domainPreview: String {
        let preview = websiteDomains.prefix(3).joined(separator: ", ")
        let remaining = websiteDomains.count - min(websiteDomains.count, 3)
        return remaining > 0 ? "\(preview) +\(remaining)" : preview
    }

    func makeSchedule() -> FocusSchedule {
        FocusSchedule(
            id: UUID(),
            name: title,
            startTime: startTime,
            endTime: endTime,
            days: Set(days),
            isEnabled: true,
            isStrictMode: isStrictMode,
            focusModeId: nil,
            themeGradient: themeGradient,
            appSelectionData: nil,
            websiteDomains: websiteDomains
        )
    }

    static let starterTemplates: [ScheduleStarterTemplate] = [
        ScheduleStarterTemplate(
            id: "workday-deep-work",
            title: "Work hours",
            subtitle: "Keep mornings clear for real work.",
            icon: "calendar",
            themeGradient: .ocean,
            startTime: TimeComponents(hour: 9, minute: 0),
            endTime: TimeComponents(hour: 12, minute: 0),
            days: Weekday.weekdays,
            isStrictMode: true,
            websiteDomains: [
                "youtube.com",
                "reddit.com",
                "x.com",
                "tiktok.com",
                "discord.com"
            ]
        ),
        ScheduleStarterTemplate(
            id: "afternoon-admin-guard",
            title: "Afternoon",
            subtitle: "Keep errands and news out of the day.",
            icon: "tray.full.fill",
            themeGradient: .slate,
            startTime: TimeComponents(hour: 13, minute: 0),
            endTime: TimeComponents(hour: 17, minute: 0),
            days: Weekday.weekdays,
            isStrictMode: false,
            websiteDomains: [
                "amazon.com",
                "ebay.com",
                "cnn.com",
                "nytimes.com",
                "theverge.com"
            ]
        ),
        ScheduleStarterTemplate(
            id: "evening-shutdown",
            title: "Evening",
            subtitle: "Make late scrolling a choice.",
            icon: "moon.stars.fill",
            themeGradient: .rose,
            startTime: TimeComponents(hour: 20, minute: 0),
            endTime: TimeComponents(hour: 22, minute: 30),
            days: Weekday.allCases,
            isStrictMode: true,
            websiteDomains: [
                "youtube.com",
                "netflix.com",
                "twitch.tv",
                "hulu.com",
                "disneyplus.com"
            ]
        ),
        ScheduleStarterTemplate(
            id: "weekend-study-block",
            title: "Weekend study",
            subtitle: "Save a quiet block for learning.",
            icon: "book.closed.fill",
            themeGradient: .slate,
            startTime: TimeComponents(hour: 10, minute: 0),
            endTime: TimeComponents(hour: 12, minute: 0),
            days: Weekday.weekend,
            isStrictMode: false,
            websiteDomains: [
                "youtube.com",
                "instagram.com",
                "tiktok.com",
                "reddit.com",
                "netflix.com"
            ]
        )
    ]
}

/// Time components for scheduling (hour and minute only)
struct TimeComponents: Codable, Equatable, Hashable, Comparable {
    var hour: Int
    var minute: Int

    var formatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        return formatter.string(from: date)
    }

    var date: Date {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date()
    }

    var totalMinutes: Int {
        hour * 60 + minute
    }

    static func < (lhs: TimeComponents, rhs: TimeComponents) -> Bool {
        lhs.totalMinutes < rhs.totalMinutes
    }

    static func from(date: Date) -> TimeComponents {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return TimeComponents(hour: components.hour ?? 0, minute: components.minute ?? 0)
    }
}
