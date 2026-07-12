import Foundation

enum WeeklyProtectionReportActionsContractError: Error, CustomStringConvertible {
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
        throw WeeklyProtectionReportActionsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WeeklyProtectionReportActionsContractError.missingContract(message)
    }
}

let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    statsView.contains("@State private var weeklyProtectionReportCopiedAt: Date?") &&
        statsView.contains("private var weeklyProtectionReportText: String") &&
        statsView.contains("ReFocus Weekly Summary"),
    "Activity must generate a canonical weekly summary payload."
)

try require(
    statsView.contains("Protected time: \\(formatTime(weeklyProtectionFocusTime))") &&
        statsView.contains("Completed sessions: \\(weeklyCompletedSessionCount)/\\(weeklyProtectionSessions.count)") &&
        statsView.contains("Targets checked: \\(weeklyBlockedAppCount) app, \\(weeklyBlockedWebsiteCount) website") &&
        statsView.contains("Hard Mode sessions: \\(weeklyStrictSessionCount)") &&
        statsView.contains("Devices included: \\(weeklyProtectionDeviceCount)") &&
        statsView.contains("Most defended sites: \\(weeklyProtectionDomainsReportText)"),
    "Weekly summary text must include the proof dimensions that make the annual plan concrete."
)

try require(
    statsView.contains("private var weeklyProtectionReportSourceLine: String") &&
        statsView.contains("Activity could not refresh Mac and iPhone.") &&
        statsView.contains("Mac and iPhone are included.") &&
        statsView.contains("\\(localDeviceProgressLabel) only. Yearly plan adds Mac and iPhone."),
    "Weekly summary text must name whether Activity is synced, retrying, or local-only."
)

try require(
    statsView.contains("Next action: \\(activityNextBestAction.title) - \\(activityNextBestAction.detail)") &&
        statsView.contains("Why it matters: Mac and iPhone show one clear week of protected time.") &&
        statsView.contains("Blocking check: real blocking still needs a signed Mac and iPhone test before we claim it works live."),
    "Weekly summary text must connect cross-device value to the next action without overclaiming physical blocking."
)

try require(
    statsView.contains("private var weeklyProtectionReportActionRow: some View") &&
        statsView.contains("weeklyProtectionReportActionLabel(\"Copy summary\"") &&
        statsView.contains("weeklyProtectionReportActionLabel(\"Share summary\"") &&
        statsView.contains(".accessibilityLabel(\"Copy weekly summary\")") &&
        statsView.contains(".accessibilityLabel(\"Share weekly summary\")") &&
        statsView.contains("if weeklyProtectionReportCopiedAt != nil") &&
        statsView.contains("ShareLink(item: weeklyProtectionReportText)") &&
        statsView.contains("copyWeeklyProtectionReport()"),
    "Activity weekly summary must expose simple copy/share actions and show confirmation only after copy."
)

try require(
    statsView.contains("private func copyWeeklyProtectionReport()") &&
        statsView.contains("copyToPasteboard(weeklyProtectionReportText)") &&
        statsView.contains("weeklyProtectionReportCopiedAt = Date()") &&
        statsView.contains("UIPasteboard.general.string = text") &&
        statsView.contains("NSPasteboard.general"),
    "Weekly report copy must work on iOS and macOS with visible confirmation."
)

try require(
    mobbinReferences.contains("Activity Opal Calm Weekly Summary Language") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Calm") &&
        mobbinReferences.contains("Weekly Summary"),
    "MOBBIN_REFERENCES.md must record Opal and Calm references for weekly summary actions."
)

try require(
    designQA.contains("Activity Opal Calm Weekly Summary Language") &&
        designQA.contains("VerifyWeeklyProtectionReportActionsContract.swift"),
    "DESIGN_QA.md must record the weekly summary action QA and verifier."
)

try require(
    developmentStatus.contains("Activity Opal Calm Weekly Summary Language") &&
        developmentStatus.contains("VerifyWeeklyProtectionReportActionsContract.swift") &&
        developmentStatus.contains("Copy summary") &&
        developmentStatus.contains("Share summary"),
    "DEVELOPMENT_STATUS.md must record the weekly summary action implementation and verifier."
)

print("Weekly Summary Actions verified: Activity can copy/share a weekly summary with source, protection metrics, next action, paid value, and a signed-device blocking caveat.")
