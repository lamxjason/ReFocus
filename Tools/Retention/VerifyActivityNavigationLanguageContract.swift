import Foundation

enum ActivityNavigationLanguageContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case failed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .failed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityNavigationLanguageContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityNavigationLanguageContractError.failed(message)
    }
}

let contentView = try source("ReFocus/App/ContentView.swift")
let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
let settingsView = try source("ReFocus/Features/Settings/SettingsView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    contentView.contains("Item(id: 2, title: \"Activity\", mark: .stats)") &&
        contentView.contains("case stats = \"Activity\"") &&
        contentView.contains("if selectedSectionRaw == \"Stats\" { return .stats }") &&
        !contentView.contains("Item(id: 2, title: \"Stats\"") &&
        !contentView.contains("case stats = \"Stats\""),
    "Primary navigation must call the progress surface Activity on iOS and macOS, while preserving the old stored Stats selection."
)

try require(
    statsView.contains(".navigationTitle(\"Activity\")") &&
        !statsView.contains(".navigationTitle(\"Stats\")"),
    "The Activity screen title must match the tab and sidebar label."
)

try require(
    settingsView.contains("title: \"Activity\"") &&
        settingsView.contains("return \"Refresh Activity and recent sessions.\"") &&
        settingsView.contains("return \"Activity needs retry: \\(error.localizedDescription)\"") &&
        settingsView.contains("\"Activity: \\(privacyExportActivitySummary)\"") &&
        settingsView.contains("private var privacyExportActivitySummary: String") &&
        settingsView.contains("\"Activity sync: \\(supportReportDate(userStatsSyncManager.lastSyncedAt))\"") &&
        !settingsView.contains("Refresh settings, stats, and recent sessions.") &&
        !settingsView.contains("Stats sync needs retry") &&
        !settingsView.contains("\"Stats: \\(privacyExportStatsSummary)\"") &&
        !settingsView.contains("level \\(userStatsSyncManager.currentLevel)"),
    "Settings must use customer-facing Activity language instead of Stats, XP, or level copy."
)

try require(
    developmentStatus.contains("Activity Navigation Language") &&
        developmentStatus.contains("VerifyActivityNavigationLanguageContract.swift") &&
        designQA.contains("Activity Navigation Language") &&
        designQA.contains("VerifyActivityNavigationLanguageContract.swift") &&
        mobbinReferences.contains("Activity Navigation Language") &&
        mobbinReferences.contains("https://mobbin.com/screens/97416dba-39ae-46f2-874f-8f043789c204") &&
        mobbinReferences.contains("https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a"),
    "Status, design QA, and Mobbin ledgers must record the Activity navigation language pass."
)

print("Activity navigation language verified: iOS tab, macOS sidebar, Activity title, Settings rows, and exports use Activity instead of Stats.")
