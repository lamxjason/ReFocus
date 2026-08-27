import Foundation

/// Next enabled schedule and overnight progress. In-window is current, not next.
public enum ScheduleNextPlanner {
    public struct Window: Equatable {
        public let id: String
        public let startMinutes: Int
        public let endMinutes: Int
        public let selectedWeekdays: Set<Int>

        public init(
            id: String,
            startMinutes: Int,
            endMinutes: Int,
            selectedWeekdays: Set<Int>
        ) {
            self.id = id
            self.startMinutes = startMinutes
            self.endMinutes = endMinutes
            self.selectedWeekdays = selectedWeekdays
        }
    }

    public static func next(
        windows: [Window],
        now: Date,
        calendar: Calendar = .current
    ) -> Window? {
        windows
            .compactMap { window -> (Window, Date)? in
                guard let start = nextStart(window, after: now, calendar: calendar) else {
                    return nil
                }
                return (window, start)
            }
            .min(by: { $0.1 < $1.1 })?
            .0
    }

    public static func nextStart(
        _ window: Window,
        after now: Date,
        calendar: Calendar = .current
    ) -> Date? {
        guard ScheduleWindowPlanner.isValid(
            startMinutes: window.startMinutes,
            endMinutes: window.endMinutes,
            hasDays: !window.selectedWeekdays.isEmpty
        ) else {
            return nil
        }
        if ScheduleWindowPlanner.contains(
            startMinutes: window.startMinutes,
            endMinutes: window.endMinutes,
            selectedWeekdays: window.selectedWeekdays,
            at: now,
            calendar: calendar
        ) {
            return nil
        }

        let startOfToday = calendar.startOfDay(for: now)
        for dayOffset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday) else {
                continue
            }
            let weekday = calendar.component(.weekday, from: day)
            guard window.selectedWeekdays.contains(weekday) else { continue }
            let hour = window.startMinutes / 60
            let minute = window.startMinutes % 60
            guard let start = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day),
                  start > now
            else {
                continue
            }
            return start
        }
        return nil
    }

    public static func secondsUntilNextStart(
        _ window: Window,
        now: Date,
        calendar: Calendar = .current
    ) -> TimeInterval? {
        guard let start = nextStart(window, after: now, calendar: calendar) else {
            return nil
        }
        return max(0, start.timeIntervalSince(now))
    }

    public static func progress(
        startMinutes: Int,
        endMinutes: Int,
        remainingSeconds: TimeInterval
    ) -> Double {
        let total = Double(
            ScheduleWindowPlanner.durationMinutes(
                startMinutes: startMinutes,
                endMinutes: endMinutes
            ) * 60
        )
        guard total > 0 else { return 0 }
        return min(1, max(0, 1 - remainingSeconds / total))
    }
}
