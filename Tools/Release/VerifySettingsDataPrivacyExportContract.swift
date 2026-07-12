import Foundation

enum SettingsDataPrivacyExportContractError: Error, CustomStringConvertible {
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
        throw SettingsDataPrivacyExportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsDataPrivacyExportContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var dataPrivacyExportCopiedAt: Date?"),
    "Settings must track data-export copy confirmation."
)

try require(
    settings.contains("private var dataPrivacyExportPanel: some View") &&
        settings.contains("\"Data & privacy\"") &&
        settings.contains("\"Copy data export\"") &&
        settings.contains("\"Share data export\"") &&
        settings.contains("\"Local apps\""),
    "Settings must expose a visible Data & Privacy panel with copy/share export actions and local-only disclosure."
)

try require(
    settings.contains("private var privacyDataExport: String") &&
        settings.contains("\"ReFocus Data Export\"") &&
        settings.contains("\"Generated: \\(supportReportDate(Date()))\"") &&
        settings.contains("\"Support ID: \\(supportPublicIdentifier)\"") &&
        settings.contains("\"Synced website domains: \\(privacyExportWebsiteDomains)\"") &&
        settings.contains("\"Focus modes: \\(privacyExportFocusModes)\"") &&
        settings.contains("\"Schedules: \\(privacyExportSchedules)\"") &&
        settings.contains("\"Activity: \\(privacyExportActivitySummary)\"") &&
        settings.contains("\"Recent synced sessions: \\(focusSessionSyncManager.syncedSessions.count)\"") &&
        settings.contains("\"Local-only data: Screen Time app/category tokens and Mac app bundle IDs stay on \\(connectedDevicesCurrentDeviceNoun)\""),
    "The data export must include account/support metadata, synced categories, activity/session summaries, and the Screen Time/Mac local-only boundary."
)

try require(
    settings.contains("private func copyPrivacyDataExport()") &&
        settings.contains("copyToPasteboard(privacyDataExport)") &&
        settings.contains("dataPrivacyExportCopiedAt = Date()") &&
        settings.contains("ShareLink(item: privacyDataExport)"),
    "Settings must support both clipboard and system-share handoff for the data export."
)

try require(
    settings.contains("private var privacyExportWebsiteDomains: String") &&
        settings.contains("websiteSyncManager.blockedWebsites.map(\\.domain).sorted()") &&
        settings.contains("private var privacyExportFocusModes: String") &&
        settings.contains("modeSyncManager.focusModes") &&
        settings.contains("private var privacyExportSchedules: String") &&
        settings.contains("scheduleSyncManager.schedules") &&
        settings.contains("private var privacyExportActivitySummary: String"),
    "Settings data export must derive synced website, mode, schedule, and Activity summaries from the live sync managers."
)

try require(
    mobbinReferences.contains("Settings Data Privacy Export") &&
        mobbinReferences.contains("GroupMe") &&
        mobbinReferences.contains("MacroFactor") &&
        mobbinReferences.contains("Airbnb") &&
        mobbinReferences.contains("Dropbox"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed data export/privacy/account-data references."
)

try require(
    developmentStatus.contains("Settings Data Privacy Export") &&
        developmentStatus.contains("VerifySettingsDataPrivacyExportContract.swift") &&
        developmentStatus.contains("Copy data export"),
    "DEVELOPMENT_STATUS.md must record the Settings Data Privacy Export implementation and verifier."
)

try require(
    designQA.contains("Settings Data Privacy Export") &&
        designQA.contains("VerifySettingsDataPrivacyExportContract.swift") &&
        designQA.contains("local-only Screen Time tokens"),
    "DESIGN_QA.md must record design QA and Mobbin rationale for Settings data export."
)

print("Settings Data Privacy Export verified: Settings exposes copy/share data export, synced-data summaries, local-only protection boundaries, and Mobbin/ledger proof.")
