import Foundation

enum QuietProgressCompletionError: Error, CustomStringConvertible {
    case missingFile(String)
    case unexpectedFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .unexpectedFile(let path):
            return "Deprecated celebration file still exists: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw QuietProgressCompletionError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireMissing(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard !FileManager.default.fileExists(atPath: url.path) else {
        throw QuietProgressCompletionError.unexpectedFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw QuietProgressCompletionError.missingContract(message)
    }
}

func run() throws {
    try requireMissing("ReFocus/Features/Stats/AchievementPopupView.swift")
    try requireMissing("ReFocus/Features/Stats/LevelUpCelebrationView.swift")

    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let stats = try source("ReFocus/Core/Managers/StatsManager.swift")
    let notifications = try source("ReFocus/Core/Managers/NotificationManager.swift")
    let localPreferences = try source("ReFocus/Core/Managers/LocalPreferencesManager.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    let forbiddenFocusTokens = [
        "AchievementPopupView",
        "LevelUpCelebrationView",
        "showingAchievementPopup",
        "showingLevelUp",
        "unlockedAchievement",
        "newLevel",
        "checkForCelebrations",
        "checkForNewAchievements",
        "popPendingLevelUp",
        "popNextUnlockedAchievement"
    ]

    for token in forbiddenFocusTokens {
        try require(!focus.contains(token), "FocusSessionView must not present or queue achievement/level-up completion celebrations: \(token)")
        try require(!macFocus.contains(token), "MacFocusView must not present or queue achievement/level-up completion celebrations: \(token)")
    }

    let forbiddenStatsTokens = [
        "newlyUnlockedAchievements",
        "pendingLevelUp",
        "popNextUnlockedAchievement",
        "popPendingLevelUp",
        "clearNewlyUnlockedAchievements",
        "sendLevelUpNotification",
        "sendAchievementNotification"
    ]

    for token in forbiddenStatsTokens {
        try require(!stats.contains(token), "StatsManager must record progress as history without celebration queues or notifications: \(token)")
    }

    try require(
        !notifications.contains("sendLevelUpNotification") &&
            !notifications.contains("sendAchievementNotification") &&
            !notifications.contains("sendRewardNotification") &&
            !notifications.contains("Bonus Reward"),
        "NotificationManager must not keep achievement, level-up, or reward interruption helpers after quiet progress removal."
    )

    try require(
        !localPreferences.contains("shouldShowAchievementPopups") &&
            !localPreferences.contains("shouldShowLevelUpCelebrations"),
        "LocalPreferencesManager must not expose popup toggles for removed achievement/level-up celebrations."
    )

    try require(
        productPrinciples.contains("Achievement and level-up popups are removed from focus completion") &&
            productPrinciples.contains("Progress lives in Activity/Stats history"),
        "PRODUCT_PRINCIPLES.md must record quiet progress completion as the current implementation."
    )

    try require(
        developmentStatus.contains("Quiet Progress Completion") &&
            developmentStatus.contains("VerifyQuietProgressCompletionContract.swift") &&
            developmentStatus.contains("AchievementPopupView.swift` and `LevelUpCelebrationView.swift` are deleted"),
        "DEVELOPMENT_STATUS.md must record the Quiet Progress Completion pass and verifier."
    )

    try require(
        mobbinReferences.contains("Quiet Progress Completion") &&
            mobbinReferences.contains("Opal") &&
            mobbinReferences.contains("Todoist") &&
            mobbinReferences.contains("Tiimo"),
        "MOBBIN_REFERENCES.md must record calm milestone/progress references for Quiet Progress Completion."
    )

    try require(
        designQA.contains("Quiet Progress Completion") &&
            designQA.contains("progress as history") &&
            designQA.contains("VerifyQuietProgressCompletionContract.swift"),
        "DESIGN_QA.md must record the quiet progress completion decision and verifier."
    )

    print("Quiet Progress Completion verified: achievement and level-up celebrations are removed from iOS/macOS focus completion while progress remains in history.")
}

do {
    try run()
} catch {
    let message = "Quiet Progress Completion verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
