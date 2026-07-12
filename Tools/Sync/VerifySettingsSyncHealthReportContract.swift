import Foundation

enum SettingsSyncHealthReportContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsSyncHealthReportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsSyncHealthReportContractError.violation(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try require(
    settings.contains("@State private var syncHealthReportCopiedAt: Date?") &&
        settings.contains("syncHealthReportCopiedText") &&
        settings.contains("syncHealthReport"),
    "Settings blocking summary must keep copied state and a structured support summary."
)

try require(
    settings.contains("Copy summary") &&
        settings.contains("Share") &&
        settings.contains("copySyncHealthReport()") &&
        settings.contains("ShareLink(item: syncHealthReport)") &&
        settings.contains("syncHealthReportActionLabel("),
    "Settings help details must expose compact copy/share blocking summary actions below the first next-step card."
)

try require(
    settings.contains("\"ReFocus Blocking Summary\"") &&
        settings.contains("\"Support ID: \\(supportPublicIdentifier)\"") &&
        settings.contains("\"Setup checks: \\(syncHealthReadyCount)/\\(syncHealthTotalCount)\"") &&
        settings.contains("\"Next action: \\(syncHealthPrimaryActionTitle)\"") &&
        settings.contains("\"Devices: \\(syncHealthDeviceDetail)\"") &&
        settings.contains("\"Saved sites: \\(syncHealthPolicyStatus) - \\(syncHealthPolicyDetail)\"") &&
        settings.contains("\"Activity: \\(syncHealthProgressStatus) - \\(syncHealthProgressDetail)\"") &&
        settings.contains("\"Recent sync history:\"") &&
        settings.contains("\"Live blocking check: not finished on signed devices\""),
    "Blocking summary must include support id, setup checks, next action, devices, saved sites, activity, recent history, and live-blocking boundary."
)

try require(
    settings.contains("syncHealthReportHistoryLines") &&
        settings.contains("syncHistoryEvents.prefix(5)") &&
        settings.contains("event.title") &&
        settings.contains("event.detail") &&
        settings.contains("event.status"),
    "Blocking summary must summarize the visible recent sync history events."
)

try require(
    settings.contains("\"Privacy: app/category tokens and Mac bundle IDs stay local; this report uses counts, statuses, timestamps, and fingerprint prefixes.\"") &&
        settings.contains("websiteSyncManager.currentPolicyFingerprintPrefix") &&
        settings.contains("deviceRegistry.hasRecentWebsitePolicyMatch"),
    "Blocking summary must preserve local-app privacy and include privacy-safe website fingerprint proof."
)

try require(
    mobbinReferences.contains("Settings Opal Calm Plain Rows") &&
        mobbinReferences.contains("https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d") &&
        mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
    "MOBBIN_REFERENCES.md must record Opal/Calm settings references for the Settings blocking summary."
)

try require(
    designQA.contains("Focus Settings Opal Calm Help Language") &&
        designQA.contains("Copy summary") &&
        designQA.contains("VerifySettingsSyncHealthReportContract.swift"),
    "DESIGN_QA.md must record the Settings blocking summary surface and guard."
)

try require(
    developmentStatus.contains("Focus Settings Opal Calm Help Language") &&
        developmentStatus.contains("VerifySettingsSyncHealthReportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Settings blocking summary implementation and verifier."
)

try require(
    physicalQA.contains("Settings blocking summary") &&
        physicalQA.contains("VerifySettingsSyncHealthReportContract.swift"),
    "PHYSICAL_DEVICE_QA.md must keep Settings blocking summary source proof separate from real blocking proof."
)

print("Settings blocking summary verified: Settings can copy/share a privacy-safe blocking summary with recent history and physical-proof boundaries.")
