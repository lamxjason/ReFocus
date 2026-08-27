import Foundation

enum NonGameActivityError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractFailed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractFailed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw NonGameActivityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NonGameActivityError.contractFailed(message)
    }
}

let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
let localPreferences = try source("ReFocus/Core/Managers/LocalPreferencesManager.swift")
let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
        statsView.contains("Focus record") &&
        statsView.contains("Sessions appear here.") &&
        statsView.contains("emptyWeekHeroTitle") &&
        statsView.contains("emptyWeekHeroSubtitle") &&
        statsView.contains("return \"Today\"") &&
        statsView.contains("return \"No sessions yet\"") &&
        statsView.contains("return \"This week\"") &&
        statsView.contains("Choose site or app") &&
        statsView.contains("Choose what to block.") &&
        statsView.contains("readyActivityTargetTitle") &&
        statsView.contains("Saved sites") &&
        statsView.contains("This week") &&
        statsView.contains("Session log") &&
        statsView.contains("Streaks"),
    "Activity must keep proof, session history, and consistency records as the primary progress surface."
)

let forbiddenStatsViewTokens = [
    "statusOverview",
    "shouldShowXPDisplay",
    "displayLevel",
    "displayXP",
    "displayLevelProgress",
    "Text(\"Level \\(",
    " XP\")",
    "MilestoneCell",
    "milestonesSection",
    "Text(\"MILESTONES\")",
    "statsManager.achievements",
    "Achievement history"
]

for token in forbiddenStatsViewTokens {
    try require(
        !statsView.contains(token),
        "StatsView must not expose game-like XP, Level, or Achievement surfaces: \(token)"
    )
}

try require(
        !statsView.contains("label: \"streak\"") &&
        !statsView.contains("Progress, not noise") &&
        !statsView.contains("No activity yet") &&
        !statsView.contains("No protected time yet") &&
        !statsView.contains("Text(\"0 min\")") &&
        !statsView.contains("Start one session") &&
        !statsView.contains("Ready blockers") &&
        !statsView.contains("Saved blockers") &&
        !statsView.contains("First record") &&
        !statsView.contains("After the session") &&
        !statsView.contains("Your time appears here."),
    "Activity first glance must not use gamified streak summary or vague empty-state copy."
)

try require(
    !localPreferences.contains("shouldShowRewardPopups") &&
        !localPreferences.contains("var shouldShowXPDisplay: Bool") &&
        localPreferences.contains("@Published var isMinimalModeEnabled: Bool"),
    "Leftover unused shouldShowRewardPopups stays deleted. Live isMinimalModeEnabled stays. LocalPreferencesManager must not expose a setting that brings XP/Level display back into Activity."
)

try require(
    productPrinciples.contains("XP, levels, and achievements are deprecated from reachable Activity UI") &&
        productPrinciples.contains("Legacy XP and achievement data may remain readable for compatibility"),
    "PRODUCT_PRINCIPLES.md must record Activity as proof/history, not game progress."
)

try require(
    developmentStatus.contains("Non-Game Activity") &&
        developmentStatus.contains("VerifyNonGameActivityContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Non-Game Activity pass and verifier."
)

try require(
    designQA.contains("Non-Game Activity") &&
        designQA.contains("Activity Opal Calm First Record") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record the Mobbin-backed Activity product decision."
)

try require(
    mobbinReferences.contains("Non-Game Activity") &&
        mobbinReferences.contains("Activity Opal Calm First Record") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Calm"),
    "MOBBIN_REFERENCES.md must include the calm Activity references used for this pass."
)

print("Non-game Activity verified: Activity stays focused on proof, history, sessions, and streaks without XP, Level, or Achievement UI.")
