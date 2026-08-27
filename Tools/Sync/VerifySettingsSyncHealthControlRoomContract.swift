import Foundation

enum SettingsSyncHealthControlRoomError: Error, CustomStringConvertible {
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
        throw SettingsSyncHealthControlRoomError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsSyncHealthControlRoomError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@StateObject private var userSettingsSyncManager = UserSettingsSyncManager.shared") &&
        settings.contains("@StateObject private var userStatsSyncManager = UserStatsSyncManager.shared") &&
        settings.contains("@StateObject private var focusSessionSyncManager = FocusSessionSyncManager.shared"),
    "Settings Sync Health must observe settings, stats, and session sync managers, not only website policy managers."
)

try require(
    settings.contains("private var settingsCommandHeader: some View") &&
        settings.contains("runSyncHealthPrimaryAction()") &&
        settings.contains("syncHealthPrimaryActionTitle") &&
        !settings.contains("syncHealthPrimaryActionIcon") &&
        settings.contains("syncHealthReadyCount") &&
        settings.contains("syncHealthTotalCount") &&
        !settings.contains("syncHealthControlRoom"),
    "Settings must expose one visible Mac/iPhone setup card with a single primary action, not the old duplicate control-room card. Leftover unused syncHealthPrimaryActionIcon stays deleted."
)

try require(
    settings.contains("syncHealthMetricGrid") &&
        settings.contains("syncHealthMetric(") &&
        settings.contains("blockedWebsites.count") &&
        settings.contains("focusSessionSyncManager.syncedSessions.count") &&
        settings.contains("userStatsSyncManager.totalSessions"),
    "Sync Health must show compact content/activity metrics so $99/year sync value is visible at a glance."
)

try require(
        settings.contains("Saved sites") &&
        settings.contains("Sign in once. Saved sites on Mac and iPhone.") &&
        settings.contains("$99/year. Add sites once.") &&
        settings.contains("Saving sites for Mac and iPhone.") &&
        settings.contains("Open ReFocus on \\(connectedDevicesOtherDeviceLabel).") &&
        settings.contains("private var setupAccentColor: Color") &&
        settings.contains("private var setupNeedsAttention: Bool"),
    "Settings sync setup must use plain next-step copy instead of proof/report jargon."
)

try require(
    settings.contains("progressSyncIsHealthy") &&
        settings.contains("focusSessionSyncManager.lastSyncError") &&
        settings.contains("userStatsSyncManager.syncError") &&
        settings.contains("userSettingsSyncManager.syncError"),
    "Sync Health must include activity/settings sync health and error states, not just device pairing."
)

try require(
    settings.contains("userSettingsSyncManager.lastSyncedAt") &&
        settings.contains("userStatsSyncManager.lastSyncedAt") &&
        settings.contains("focusSessionSyncManager.lastSyncedAt"),
    "Settings last-sync proof must include settings, Activity, and session sync timestamps."
)

try require(
    settings.contains("syncHealthPrimaryActionTitle") &&
        !settings.contains("syncHealthPrimaryActionIcon") &&
        settings.contains("runSyncHealthPrimaryAction()") &&
        settings.contains("refreshSyncHealth()") &&
        settings.contains("await focusSessionSyncManager.fetchAllSessions()") &&
        settings.contains("await userStatsSyncManager.refresh()"),
    "Sync Health must provide one next-best repair action and refresh settings/Activity/session sync proof. Leftover unused syncHealthPrimaryActionIcon stays deleted. Live syncHealthPrimaryActionTitle stays."
)

try require(
    settings.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
        settings.contains("Apps") &&
        settings.contains("On each device"),
    "Sync Health must explain the cross-device data boundary: app tokens stay local while website/timer/routine/activity data syncs."
)

try require(
    mobbinReferences.contains("Settings Opal Calm Plain Rows") &&
        mobbinReferences.contains("https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d") &&
        mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
    "MOBBIN_REFERENCES.md must record the Opal/Calm settings references used for this slice."
)

try require(
    developmentStatus.contains("Settings Opal Calm Plain Rows") &&
        developmentStatus.contains("VerifySettingsSyncHealthControlRoomContract.swift") &&
        developmentStatus.contains("Opal") &&
        developmentStatus.contains("Calm"),
    "DEVELOPMENT_STATUS.md must record the Opal/Calm Settings implementation and verifier."
)

try require(
    designQA.contains("Settings Opal Calm Plain Rows") &&
        designQA.contains("VerifySettingsSyncHealthControlRoomContract.swift") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record design QA and Mobbin reference rationale for the Opal/Calm Settings pass."
)

print("Settings Sync Health Control Room verified: Settings exposes paid sync health, content/activity proof, one repair action, Mobbin references, and status ledgers.")
