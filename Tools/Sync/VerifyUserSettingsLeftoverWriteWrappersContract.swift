import Foundation

enum UserSettingsLeftoverWriteWrappersContractError: Error, CustomStringConvertible {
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
        throw UserSettingsLeftoverWriteWrappersContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw UserSettingsLeftoverWriteWrappersContractError.missingContract(message)
    }
}

do {
    let settings = try source("ReFocus/Core/Managers/UserSettingsSyncManager.swift")
    let design = try source("DESIGN.md")

    for leftover in [
        "func setStrictModeEnabled",
        "func setMinimumCommitmentMinutes",
        "func recordExit()",
        "func setWeeklyGoalHours"
    ] {
        try require(
            !settings.contains(leftover),
            "Leftover unused \(leftover) stays deleted."
        )
    }

    try require(
        settings.contains("var isStrictModeEnabled: Bool") &&
            settings.contains("var minimumCommitmentMinutes: Int") &&
            settings.contains("var exitsUsedThisMonth: Int") &&
            settings.contains("var weeklyGoalHours: Double"),
        "Live settings properties stay."
    )
    try require(
        settings.contains("func subscribe() async throws") &&
            settings.contains("func fetchSettings() async throws") &&
            settings.contains("private func pushSettings(_ updatedSettings: UserSettings) async throws"),
        "Live subscribe / fetchSettings / pushSettings stay."
    )
    try require(
        settings.contains("private func createInitialSettings"),
        "Live createInitialSettings stays for the default-row fetch path."
    )

    try require(
        design.contains("Leftover unused `setStrictModeEnabled` / `setMinimumCommitmentMinutes` / `recordExit` / `setWeeklyGoalHours` stay deleted"),
        "DESIGN.md must lock leftover unused setStrictModeEnabled / setMinimumCommitmentMinutes / recordExit / setWeeklyGoalHours stay deleted."
    )
    try require(
        design.contains("Live settings properties / `pushSettings` stay"),
        "DESIGN.md must lock live settings properties / pushSettings stay."
    )

    print("User settings leftover write wrappers verified: leftover unused setters stay deleted; live properties / pushSettings / fetch stay.")
} catch {
    fputs("VerifyUserSettingsLeftoverWriteWrappersContract: FAIL\n\(error)\n", stderr)
    exit(1)
}
