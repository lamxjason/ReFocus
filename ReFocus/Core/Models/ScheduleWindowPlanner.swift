import Foundation

/// When a focus schedule is on, including windows that cross midnight.
///
/// Days are start-nights: Monday 23:00–06:00 covers Monday night and
/// Tuesday morning. Equal start and end is empty, not 24 hours.
public enum ScheduleWindowPlanner {
    public static func isValid(
        startMinutes: Int,
        endMinutes: Int,
        hasDays: Bool
    ) -> Bool {
        hasDays && startMinutes != endMinutes
    }

    public static func contains(
        startMinutes: Int,
        endMinutes: Int,
        selectedWeekdays: Set<Int>,
        at date: Date,
        calendar: Calendar = .current
    ) -> Bool {
        guard isValid(
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            hasDays: !selectedWeekdays.isEmpty
        ) else {
            return false
        }
        return selectedWeekdays.contains { weekday in
            ActiveBlockingWindowMatcher.contains(
                ActiveBlockingWindow(
                    id: "schedule-wd-\(weekday)",
                    weekdayRawValue: weekday,
                    startMinutes: startMinutes,
                    endMinutes: endMinutes
                ),
                at: date,
                calendar: calendar
            )
        }
    }

    public static func durationMinutes(startMinutes: Int, endMinutes: Int) -> Int {
        if startMinutes < endMinutes {
            return endMinutes - startMinutes
        }
        if startMinutes == endMinutes {
            return 0
        }
        return (24 * 60 - startMinutes) + endMinutes
    }

    public static func endDate(
        startMinutes: Int,
        endMinutes: Int,
        now: Date,
        calendar: Calendar = .current
    ) -> Date? {
        let nowMinutes = ActiveBlockingWindowMatcher.minutes(in: now, calendar: calendar)
        let endHour = endMinutes / 60
        let endMinute = endMinutes % 60
        let baseDay: Date
        if startMinutes > endMinutes, nowMinutes >= startMinutes {
            guard let tomorrow = calendar.date(
                byAdding: .day,
                value: 1,
                to: calendar.startOfDay(for: now)
            ) else {
                return nil
            }
            baseDay = tomorrow
        } else {
            baseDay = calendar.startOfDay(for: now)
        }
        return calendar.date(
            bySettingHour: endHour,
            minute: endMinute,
            second: 0,
            of: baseDay
        )
    }

    public static func remainingSeconds(
        startMinutes: Int,
        endMinutes: Int,
        selectedWeekdays: Set<Int>,
        now: Date,
        calendar: Calendar = .current
    ) -> TimeInterval? {
        guard contains(
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            selectedWeekdays: selectedWeekdays,
            at: now,
            calendar: calendar
        ) else {
            return nil
        }
        guard let end = endDate(
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            now: now,
            calendar: calendar
        ) else {
            return nil
        }
        return max(0, end.timeIntervalSince(now))
    }
}
