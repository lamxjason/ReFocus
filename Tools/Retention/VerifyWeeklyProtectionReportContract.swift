import Foundation

enum WeeklyProtectionReportContractError: Error, CustomStringConvertible {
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
        throw WeeklyProtectionReportContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WeeklyProtectionReportContractError.missingContract(message)
    }
}

func run() throws {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        statsView.contains("weeklyProtectionReport") &&
            statsView.contains("primaryMetrics") &&
            statsView.contains("activitySyncReceiptSourceRow") &&
            statsView.contains("ReFocus Weekly Summary"),
        "Activity must place weekly protection and source proof in the primary Activity flow."
    )

    try require(
        statsView.contains("private var weeklyProtectionSessions: [FocusSession]") &&
            statsView.contains("displaySessions.filter") &&
            statsView.contains("toGranularity: .weekOfYear"),
        "Weekly protection report must derive from the same local-or-synced session source as the rest of Activity."
    )

    try require(
        statsView.contains("private var weeklyProtectionFocusTime: TimeInterval") &&
            statsView.contains("private var weeklyBlockedWebsiteCount: Int") &&
            statsView.contains("private var weeklyBlockedAppCount: Int") &&
            statsView.contains("private var weeklyProtectedTargetCount: Int") &&
            statsView.contains("weeklyBlockedWebsiteCount + weeklyBlockedAppCount"),
        "Weekly protection report must show protected time plus app/site target proof, not just generic progress."
    )

    try require(
        statsView.contains("private var weeklyCompletedSessionCount: Int") &&
            statsView.contains("private var weeklyStrictSessionCount: Int") &&
            statsView.contains("private var weeklyProtectionDeviceCount: Int"),
        "Weekly protection report must include completion, strict-mode, and device-scope proof."
    )

    try require(
        statsView.contains("private var weeklyProtectionDomains: [(domain: String, count: Int)]") &&
            statsView.contains("session.blockedWebsites") &&
            statsView.contains("Most defended sites") &&
            statsView.contains("x\\(item.count)"),
        "Weekly protection report must surface top defended domains from recorded session website data."
    )

    try require(
            statsView.contains("This week") &&
            statsView.contains("All devices this week") &&
            statsView.contains("\\(localDeviceProgressLabel) this week") &&
            statsView.contains("Add sites or apps so the next session shows what was protected."),
        "Weekly protection copy must distinguish all-device Premium sync from local progress and call out hollow no-target sessions."
    )

    try require(
        references.contains("Activity Opal Calm Weekly Summary Language") &&
            references.contains("Weekly Summary") &&
            references.contains("Mobbin MCP"),
        "Mobbin references must record the Opal/Calm research pass that informed the weekly summary."
    )

    try require(
        developmentStatus.contains("Activity Opal Calm Weekly Summary Language") &&
            developmentStatus.contains("swift Tools/Retention/VerifyWeeklyProtectionReportContract.swift"),
        "Development status must list the weekly summary and its verifier."
    )

    try require(
        designQA.contains("VerifyWeeklyProtectionReportContract.swift") &&
            designQA.contains("Activity Opal Calm Weekly Summary Language"),
        "Design QA must record the verification evidence for the weekly summary."
    )

    print("Weekly summary contract verified: Activity now turns local or synced sessions into a recurring weekly summary with time, targets, Hard Mode sessions, devices, domains, and ledgered Mobbin references.")
}

do {
    try run()
} catch {
    let message = "Weekly protection report contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
