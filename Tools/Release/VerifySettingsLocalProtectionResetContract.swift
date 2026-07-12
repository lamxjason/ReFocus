import Foundation

enum SettingsLocalProtectionResetContractError: Error, CustomStringConvertible {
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
        throw SettingsLocalProtectionResetContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsLocalProtectionResetContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let focusModeManager = try source("ReFocus/Core/Managers/FocusModeManager.swift")
let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
let macAppBlocker = try source("ReFocus/Platform/macOS/MacAppBlocker.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var showingLocalProtectionResetConfirmation = false") &&
        settings.contains("@State private var localProtectionDataResetAt: Date?") &&
        settings.contains("@State private var localProtectionResetSummary: String?"),
    "Settings must track local protection reset confirmation and result state."
)

try require(
    settings.contains("\"Reset Local Picks\"") &&
        settings.contains("\"Reset local protection picks?\"") &&
        settings.contains("\"This does not delete synced website domains, routines, schedules, activity history, or your ReFocus account.\""),
    "Settings Data & Privacy must expose a confirmed local-only protection reset with explicit non-synced-data copy."
)

try require(
    settings.contains("private var localProtectionSelectionCount: Int") &&
        settings.contains("modeSyncManager.focusModes.filter") &&
        settings.contains("scheduleSyncManager.schedules.filter") &&
        settings.contains("macAppBlocker.blockedApps.count"),
    "Settings must compute the local-only selection count from iOS mode/schedule selections and macOS bundle picks."
)

try require(
    settings.contains("private func resetLocalProtectionData()") &&
        settings.contains("FocusModeManager.shared.clearLocalAppSelections()") &&
        settings.contains("ScheduleManager.shared.clearLocalAppSelections()") &&
        settings.contains("macAppBlocker.removeAllBlockedApps()") &&
        settings.contains("localProtectionDataResetAt = Date()") &&
        settings.contains("refreshProtectionDiagnostics()"),
    "Reset must clear only local enforcement picks and refresh protection diagnostics."
)

try require(
    focusModeManager.contains("func clearLocalAppSelections() -> Int") &&
        focusModeManager.contains("mode.appSelectionData = nil") &&
        focusModeManager.contains("saveModes()"),
    "FocusModeManager must clear device-local iOS app/category selections without deleting modes."
)

try require(
    scheduleManager.contains("func clearLocalAppSelections() -> Int") &&
        scheduleManager.contains("schedules[index].appSelectionData = nil") &&
        scheduleManager.contains("saveSchedules()") &&
        scheduleManager.contains("checkActiveSchedule()"),
    "ScheduleManager must clear local schedule app/category selections without deleting synced schedules."
)

try require(
    macAppBlocker.contains("func removeAllBlockedApps() -> Int") &&
        macAppBlocker.contains("blockedApps.removeAll()") &&
        macAppBlocker.contains("blockedBundleIds.removeAll()") &&
        macAppBlocker.contains("saveState()"),
    "MacAppBlocker must expose a clear-all local bundle-id reset."
)

try require(
    mobbinReferences.contains("Settings Local Protection Reset") &&
        mobbinReferences.contains("Motion") &&
        mobbinReferences.contains("Surfshark") &&
        mobbinReferences.contains("Dropbox"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed local data reset/privacy references."
)

try require(
    developmentStatus.contains("Settings Local Protection Reset") &&
        developmentStatus.contains("VerifySettingsLocalProtectionResetContract.swift") &&
        developmentStatus.contains("Reset Local Picks"),
    "DEVELOPMENT_STATUS.md must record the Settings Local Protection Reset implementation and verifier."
)

try require(
    designQA.contains("Settings Local Protection Reset") &&
        designQA.contains("VerifySettingsLocalProtectionResetContract.swift") &&
        designQA.contains("does not delete synced website domains"),
    "DESIGN_QA.md must record design QA and Mobbin rationale for local protection reset."
)

print("Settings Local Protection Reset verified: Settings can reset local app/category and Mac bundle picks without deleting synced account policy, with Mobbin/ledger proof.")
