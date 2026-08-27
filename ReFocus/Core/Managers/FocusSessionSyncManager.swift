import Foundation
import Supabase

/// Manages syncing focus sessions to Supabase for cross-device stats
@MainActor
final class FocusSessionSyncManager: ObservableObject {
    static let shared = FocusSessionSyncManager()

    // MARK: - Published State

    @Published private(set) var syncedSessions: [FocusSession] = []
    @Published private(set) var isSyncing: Bool = false
    @Published private(set) var lastSyncError: String?
    @Published private(set) var lastSyncedAt: Date?

    // MARK: - Private

    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private let tableName = "focus_sessions"

    private init() {}

    /// Cross-account safety: drop the previous account's fetched session
    /// history so a different signed-in account doesn't see it.
    func clearLocalStateForAccountChange() {
        syncedSessions = []
        lastSyncError = nil
        lastSyncedAt = nil
    }

    // MARK: - Server-authored Session Reads

    /// Shared focus history is finalized by the atomic database functions.
    /// Clients only read it; they never insert or overwrite authoritative rows.
    func fetchSession(id: UUID) async -> FocusSession? {
        guard supabase.isAuthenticated,
              let userId = try? supabase.requireUserId() else {
            return nil
        }

        do {
            let rows: [FocusSession] = try await supabase.client
                .from(tableName)
                .select()
                .eq("user_id", value: userId.uuidString)
                .eq("id", value: id.uuidString)
                .limit(1)
                .execute()
                .value

            guard let session = rows.first else { return nil }
            cacheServerSessions([session])
            lastSyncedAt = Date()
            lastSyncError = nil
            return session
        } catch {
            lastSyncError = "Failed to read finalized session: \(error.localizedDescription)"
            print("FocusSessionSyncManager: Failed to read session - \(error)")
            return nil
        }
    }

    /// Fetch all sessions for the current user (across all devices)
    func fetchAllSessions() async {
        guard canUsePremiumSync else { return }

        isSyncing = true
        defer { isSyncing = false }

        do {
            let userId = try supabase.requireUserId()

            let sessions: [FocusSession] = try await supabase.client
                .from(tableName)
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("start_time", ascending: false)
                .limit(500) // Limit to recent 500 sessions
                .execute()
                .value

            syncedSessions = uniqueSessions(sessions)
            StatsManager.shared.mergeServerSessions(syncedSessions)
            lastSyncedAt = Date()
            lastSyncError = nil
        } catch {
            lastSyncError = "Failed to fetch sessions: \(error.localizedDescription)"
            print("FocusSessionSyncManager: Failed to fetch sessions - \(error)")
        }
    }

    // MARK: - Stats Aggregation

    /// Get total focus time across all synced sessions
    var totalFocusTime: TimeInterval {
        syncedSessions.reduce(0) { $0 + $1.duration }
    }

    /// Get total focus time for today
    func todaysFocusTime() -> TimeInterval {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        return syncedSessions
            .filter { calendar.isDate($0.startTime, inSameDayAs: today) }
            .reduce(0) { $0 + $1.duration }
    }

    /// Get total focus time for this week
    func thisWeeksFocusTime() -> TimeInterval {
        let calendar = Calendar.current
        let now = Date()

        return syncedSessions
            .filter { calendar.isDate($0.startTime, equalTo: now, toGranularity: .weekOfYear) }
            .reduce(0) { $0 + $1.duration }
    }

    /// Get completion rate (sessions completed vs started)
    var completionRate: Double {
        guard !syncedSessions.isEmpty else { return 0 }
        let completed = syncedSessions.filter { $0.wasCompleted }.count
        return Double(completed) / Double(syncedSessions.count)
    }

    private var canUsePremiumSync: Bool {
        supabase.isAuthenticated && premium.canUsePremiumSync
    }

    private func cacheServerSessions(_ sessions: [FocusSession]) {
        for session in sessions {
            if let index = syncedSessions.firstIndex(where: { $0.id == session.id }) {
                syncedSessions[index] = session
            } else {
                syncedSessions.append(session)
            }
        }
        syncedSessions = uniqueSessions(syncedSessions)
            .sorted { $0.startTime > $1.startTime }
        StatsManager.shared.mergeServerSessions(sessions)
    }

    private func uniqueSessions(_ sessions: [FocusSession]) -> [FocusSession] {
        var seen: Set<UUID> = []
        return sessions.filter { seen.insert($0.id).inserted }
    }
}
