import Foundation

enum ActivityOpalCalmWeeklySummaryLanguageContractError: Error, CustomStringConvertible {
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
let currentPass = "Activity Opal Calm Weekly Summary Language"
let policy = "Current design reference rule: new wording and design-language passes use Opal and Calm only. Older entries are historical audit notes, not active design direction."
let forbiddenCurrentReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Ahead", "Withings", "Maze", "Origin"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityOpalCalmWeeklySummaryLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityOpalCalmWeeklySummaryLanguageContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ActivityOpalCalmWeeklySummaryLanguageContractError.missingContract("Missing section: \(start)")
    }
    let remainingRange = startRange.upperBound..<text.endIndex
    let endRange = text.range(of: "\n## ", range: remainingRange)
    let endIndex = endRange?.lowerBound ?? text.endIndex
    return String(text[startRange.lowerBound..<endIndex])
}

do {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(statsView, "ReFocus Weekly Summary", "Activity export should use a calm weekly summary title.")
    try requireContains(statsView, "Devices included: \\(weeklyProtectionDeviceCount)", "Weekly summary should describe device scope plainly.")
    try requireContains(statsView, "Why it matters: Mac and iPhone show one clear week of protected time.", "Weekly summary should explain value without salesy report language.")
    try requireContains(statsView, "Copy or share this week when you need it.", "Weekly summary helper copy should stay short and human.")
    try requireContains(statsView, "Summary copied \\(RelativeDateTimeFormatter().localizedString(for: weeklyProtectionReportCopiedAt, relativeTo: Date()))", "Copied state should say summary, not report.")
    try requireContains(statsView, "weeklyProtectionReportActionLabel(\"Copy summary\"", "Copy action should use sentence-case summary language.")
    try requireContains(statsView, "weeklyProtectionReportActionLabel(\"Share summary\"", "Share action should use sentence-case summary language.")
    try requireContains(statsView, ".accessibilityLabel(\"Copy weekly summary\")", "Copy accessibility should match the new summary language.")
    try requireContains(statsView, ".accessibilityLabel(\"Share weekly summary\")", "Share accessibility should match the new summary language.")
    try requireContains(statsView, "Text(\"View Screen Time\")", "Screen Time link should name the destination directly.")

    let bannedStatsTokens = [
        "ReFocus Weekly Protection Report",
        "Devices in report:",
        "Why this matters: ReFocus is worth paying for",
        "Copy or share the details when you need a record.",
        "Report copied",
        "Copy weekly protection report",
        "Share weekly protection report",
        "weeklyProtectionReportActionLabel(\"Share\"",
        "View System Report"
    ]
    for token in bannedStatsTokens {
        try requireNotContains(statsView, token, "Activity should not regress to report/system wording.")
    }

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, "## 2026-06-26 \(currentPass)"),
        ("DESIGN_QA.md", designQA, "## 2026-06-26 \(currentPass)"),
        ("MOBBIN_REFERENCES.md", mobbinReferences, "## 2026-06-26: \(currentPass)"),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, "## 2026-06-26 \(currentPass)")
    ]

    for (path, text, header) in ledgers {
        try requireContains(text, policy, "\(path) must keep the Opal/Calm-only policy visible.")
        let current = try section(text, from: header)
        try requireContains(current, "VerifyActivityOpalCalmWeeklySummaryLanguageContract.swift", "\(path) must record this guard.")
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        try requireContains(current, "Weekly Summary", "\(path) current section must record the renamed summary.")
        try requireContains(current, "https://mobbin.com/screens/b8d0f092-b1b3-4a57-af2b-90edb8229111", "\(path) must cite the Opal weekly stats reference.")
        try requireContains(current, "https://mobbin.com/screens/be793c29-cf4d-4324-8202-dbbc9848e41b", "\(path) must cite the Calm activity/history reference.")
        for forbidden in forbiddenCurrentReferences {
            try requireNotContains(current, forbidden, "\(path) current section must not cite non-Opal/Calm references.")
        }
    }

    print("Activity Opal/Calm weekly summary language verified: Activity says weekly summary, names Screen Time plainly, and the current ledgers cite only Opal and Calm.")
} catch {
    let message = "Activity Opal/Calm weekly summary language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
