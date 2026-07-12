import Foundation

enum StatsProgressSyncContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw StatsProgressSyncContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StatsProgressSyncContractError.missingContract(message)
    }
}

func run() throws {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let sessionSync = try source("ReFocus/Core/Managers/FocusSessionSyncManager.swift")
    let userStatsSync = try source("ReFocus/Core/Managers/UserStatsSyncManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        statsView.contains("@StateObject private var userStatsSyncManager = UserStatsSyncManager.shared") &&
            statsView.contains("@StateObject private var premiumManager = PremiumManager.shared"),
        "StatsView must observe paid sync state and server-calculated user stats."
    )

    try require(
        statsView.contains("private var hasPremiumSyncProgress: Bool") &&
            statsView.contains("supabaseManager.isAuthenticated && premiumManager.isPremium"),
        "StatsView must only treat all-device progress as available when both account and premium are active."
    )

    try require(
        statsView.contains("private var displayTotalFocusTime: TimeInterval") &&
            statsView.contains("TimeInterval(userStatsSyncManager.totalFocusSeconds)") &&
            statsView.contains("private var displayCompletedSessions: Int") &&
            statsView.contains("userStatsSyncManager.completedSessions") &&
            statsView.contains("private var displayTotalSessions: Int") &&
            statsView.contains("userStatsSyncManager.totalSessions") &&
            statsView.contains("private var displayCurrentStreak: Int") &&
            statsView.contains("userStatsSyncManager.currentStreak") &&
            !statsView.contains("private var displayLevel: Int") &&
            !statsView.contains("private var displayXP: Int") &&
            !statsView.contains("Text(\"Level \\(") &&
            !statsView.contains(" XP\")"),
        "StatsView primary KPIs must prefer server-calculated all-device totals, completion, and streak while keeping XP/Level out of Activity."
    )

    try require(
        statsView.contains("private var displaySessions: [FocusSession]") &&
            statsView.contains("sessionSyncManager.syncedSessions") &&
            statsView.contains("private var displayDailyStats: [DailyStat]") &&
            statsView.contains("dailyStats(from: displaySessions, days: 7)") &&
            statsView.contains("recentDisplaySessions"),
        "StatsView session log and weekly activity must use synced session history when it is available."
    )

    try require(
        statsView.contains("private var progressFreshnessPill: some View") &&
            statsView.contains("progressSourceLabel") &&
            statsView.contains("private var localDeviceProgressLabel: String") &&
            statsView.contains("return \"iPhone\"") &&
            statsView.contains("return \"Mac\"") &&
            statsView.contains("return DesignSystem.Colors.textSecondary") &&
            !statsView.contains(".disabled(!hasPremiumSyncProgress)") &&
            statsView.contains("sessionSyncManager.lastSyncedAt") &&
            statsView.contains("userStatsSyncManager.lastSyncedAt") &&
            statsView.contains("refreshProgressData()"),
        "StatsView must expose a quiet, readable all-device freshness/refresh state near progress history."
    )

    try require(
        sessionSync.contains("@Published private(set) var lastSyncedAt: Date?") &&
            sessionSync.contains("lastSyncedAt = Date()"),
        "FocusSessionSyncManager must publish freshness after saves and history refreshes."
    )

    try require(
        userStatsSync.contains("lastSyncedAt = Date()") &&
            userStatsSync.contains("syncError = nil"),
        "UserStatsSyncManager must update freshness and clear stale errors after server or realtime updates."
    )

    try require(
        developmentStatus.contains("swift Tools/Sync/VerifyStatsProgressSyncContract.swift"),
        "Development status must list the stats progress sync contract in the verification checklist."
    )

    print("Stats progress sync contract verified: paid Stats surfaces prefer server totals, synced history, completion/streak proof, and visible freshness state without XP/Level UI.")
}

do {
    try run()
} catch {
    let message = "Stats progress sync contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
