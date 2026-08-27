import Foundation
import SwiftUI

/// Manages focus session statistics
@MainActor
final class StatsManager: ObservableObject {
    static let shared = StatsManager()

    // MARK: - Published Properties

    @Published var sessions: [FocusSession] = []
    @Published var currentStreak: Int = 0
    @Published var longestStreak: Int = 0
    @Published var streakFreezesAvailable: Int = 2  // Default 2 freezes
    @Published var streakFreezeUsedToday: Bool = false
    @Published var totalFocusTime: TimeInterval = 0
    @Published var weeklyGoal: TimeInterval = 5 * 60 * 60 // 5 hours default
    @Published var weeklyProgress: TimeInterval = 0

    // MARK: - Computed Stats

    var todaySessions: [FocusSession] {
        sessions.filter { Calendar.current.isDateInToday($0.startTime) }
    }

    var thisWeekSessions: [FocusSession] {
        let calendar = Calendar.current
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessions.filter { $0.startTime >= weekAgo }
    }

    var todayFocusTime: TimeInterval {
        todaySessions.reduce(0) { $0 + ($1.actualDurationSeconds.map { TimeInterval($0) } ?? 0) }
    }

    var completionRate: Double {
        guard !sessions.isEmpty else { return 0 }
        let completed = sessions.filter { $0.wasCompleted }.count
        return Double(completed) / Double(sessions.count)
    }

    // MARK: - Daily Stats for Charts

    func dailyStats(for days: Int = 7) -> [DailyStat] {
        let calendar = Calendar.current
        var stats: [DailyStat] = []

        for i in 0..<days {
            guard let date = calendar.date(byAdding: .day, value: -i, to: Date()) else { continue }
            let daySessions = sessions.filter { calendar.isDate($0.startTime, inSameDayAs: date) }
            let totalMinutes = daySessions.reduce(0) { $0 + ($1.actualDurationSeconds ?? 0) } / 60
            let completed = daySessions.filter { $0.wasCompleted }.count

            stats.append(DailyStat(
                date: date,
                focusMinutes: totalMinutes,
                sessionsCompleted: completed,
                sessionsTotal: daySessions.count
            ))
        }

        return stats.reversed()
    }

    // MARK: - Initialization

    private init() {
        loadData()
        calculateStats()
    }

    // MARK: - Session Recording

    func recordSession(_ session: FocusSession) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            // A server-finalized row replaces any earlier local projection of
            // the same session without counting its progress a second time.
            if session.finalizedAt != nil {
                sessions[index] = session
                calculateStats()
                saveData()
            }
            return
        }

        sessions.append(session)

        calculateStats()
        saveData()
    }

    /// Merge authoritative cross-device history by stable session ID.
    /// This is deliberately quiet: the database already counted each
    /// finalization once, so a refresh must not award any client-side reward.
    func mergeServerSessions(_ serverSessions: [FocusSession]) {
        var changed = false
        for session in serverSessions {
            if let index = sessions.firstIndex(where: { $0.id == session.id }) {
                var incoming = session
                if incoming.enforcementOverallState == nil {
                    incoming = incoming.withEnforcementOverallState(
                        sessions[index].enforcementOverallState
                    )
                }
                if sessions[index].finalizedAt != incoming.finalizedAt ||
                    sessions[index].wasCompleted != incoming.wasCompleted ||
                    sessions[index].actualDurationSeconds != incoming.actualDurationSeconds ||
                    sessions[index].enforcementOverallState != incoming.enforcementOverallState {
                    sessions[index] = incoming
                    changed = true
                }
            } else {
                sessions.append(session)
                changed = true
            }
        }

        guard changed else { return }
        var seen: Set<UUID> = []
        sessions = sessions
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.startTime > $1.startTime }
        calculateStats()
        saveData()
    }

    // MARK: - Calculations

    private func calculateStats() {
        // Total focus time
        totalFocusTime = sessions.reduce(0) { $0 + ($1.actualDurationSeconds.map { TimeInterval($0) } ?? 0) }

        // Weekly progress
        weeklyProgress = thisWeekSessions.reduce(0) { $0 + ($1.actualDurationSeconds.map { TimeInterval($0) } ?? 0) }

        // Calculate streaks
        calculateStreaks()
    }

    private func calculateStreaks() {
        // Early exit if no sessions
        guard !sessions.isEmpty else {
            currentStreak = 0
            return
        }

        let calendar = Calendar.current
        var streak = 0
        var maxStreak = 0
        var currentDate = Date()
        var daysChecked = 0

        // Check consecutive days with completed sessions
        while daysChecked < 365 {
            daysChecked += 1

            let hasSession = sessions.contains { session in
                calendar.isDate(session.startTime, inSameDayAs: currentDate) && session.wasCompleted
            }

            if hasSession {
                streak += 1
                maxStreak = max(maxStreak, streak)
            } else if streak > 0 {
                // Allow one day gap for current streak
                if calendar.isDateInToday(currentDate) || calendar.isDateInYesterday(currentDate) {
                    // Continue checking
                } else {
                    break
                }
            } else {
                // No session and no streak started - exit
                break
            }

            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: currentDate) else { break }
            currentDate = previousDay
        }

        let previousStreak = currentStreak
        currentStreak = streak
        longestStreak = max(longestStreak, maxStreak)

        // Check for streak milestones
        let milestones = [7, 14, 30, 60, 100, 365]
        for milestone in milestones {
            if currentStreak >= milestone && previousStreak < milestone {
                NotificationManager.shared.sendStreakMilestoneNotification(streakDays: milestone)
                break
            }
        }
    }

    // MARK: - Persistence

    private func saveData() {
        if let encoded = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(encoded, forKey: "focusSessions")
        }
        UserDefaults.standard.set(longestStreak, forKey: "longestStreak")
        UserDefaults.standard.set(weeklyGoal, forKey: "weeklyGoal")
        UserDefaults.standard.set(streakFreezesAvailable, forKey: "streakFreezesAvailable")
        UserDefaults.standard.set(streakFreezeUsedToday, forKey: "streakFreezeUsedToday")

        // Update widget data
        let todayMinutes = todaySessions.reduce(0) { $0 + ($1.actualDurationSeconds ?? 0) } / 60
        let totalMinutes = Int(totalFocusTime / 60)
        WidgetDataManager.shared.updateStats(
            streak: currentStreak,
            todayMinutes: todayMinutes,
            totalMinutes: totalMinutes
        )
    }

    private func loadData() {
        if let data = UserDefaults.standard.data(forKey: "focusSessions"),
           let decoded = try? JSONDecoder().decode([FocusSession].self, from: data) {
            sessions = decoded
        }
        longestStreak = UserDefaults.standard.integer(forKey: "longestStreak")
        if UserDefaults.standard.double(forKey: "weeklyGoal") > 0 {
            weeklyGoal = UserDefaults.standard.double(forKey: "weeklyGoal")
        }
        // Load streak freezes - default to 2 if not set
        if UserDefaults.standard.object(forKey: "streakFreezesAvailable") != nil {
            streakFreezesAvailable = UserDefaults.standard.integer(forKey: "streakFreezesAvailable")
        }
        streakFreezeUsedToday = UserDefaults.standard.bool(forKey: "streakFreezeUsedToday")
    }
}

// MARK: - Supporting Types

struct DailyStat: Identifiable {
    let id = UUID()
    let date: Date
    let focusMinutes: Int
    let sessionsCompleted: Int
    let sessionsTotal: Int

    var dayName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
}
