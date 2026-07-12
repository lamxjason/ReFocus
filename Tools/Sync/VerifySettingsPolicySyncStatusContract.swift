import Foundation

enum SettingsPolicySyncStatusVerificationError: Error, CustomStringConvertible {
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
        throw SettingsPolicySyncStatusVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsPolicySyncStatusVerificationError.missingContract(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw SettingsPolicySyncStatusVerificationError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw SettingsPolicySyncStatusVerificationError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let websiteSyncManager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
let syncStatusIcon = try section(settings, from: "private var syncStatusIcon: String", to: "private var syncStatusTitle: String")
let syncStatusTitle = try section(settings, from: "private var syncStatusTitle: String", to: "private var syncStatusSubtitle: String")

try require(
    settings.contains("@StateObject private var modeSyncManager = FocusModeSyncManager.shared") &&
        settings.contains("@StateObject private var scheduleSyncManager = ScheduleSyncManager.shared"),
    "SettingsView must observe focus-mode and schedule sync managers so account and diagnostics state can show policy-sync health."
)

try require(
    settings.contains("private var hasPolicySyncFailure: Bool") &&
        settings.contains("websiteSyncManager.hasWebsiteSyncFailure") &&
        settings.contains("modeSyncManager.hasModeSyncFailure") &&
        settings.contains("scheduleSyncManager.hasScheduleSyncFailure"),
    "SettingsView must aggregate website, routine, and schedule sync failures into one policy-sync failure state."
)

try require(
    settings.contains("private var hasPolicySyncPending: Bool") &&
        settings.contains("websiteSyncManager.hasPendingWebsiteSync") &&
        settings.contains("modeSyncManager.hasPendingModeSync") &&
        settings.contains("scheduleSyncManager.hasPendingScheduleSync"),
    "SettingsView must aggregate website, routine, and schedule pending sync state so readiness does not claim all-clear while policy is uploading."
)

try require(
    settings.contains("private var policySyncIssueSummary: String") &&
        settings.contains("modeSyncManager.modeSyncIssueSummary") &&
        settings.contains("scheduleSyncManager.scheduleSyncIssueSummary") &&
        settings.contains("websiteSyncManager.websiteSyncIssueSummary"),
    "SettingsView must describe which policy data type needs attention instead of using generic cloud-sync copy."
)

try require(
    syncStatusTitle.contains("if hasPolicySyncFailure { return \"Retry\" }") &&
        syncStatusTitle.contains("if hasPolicySyncPending { return \"Saving sites\" }") &&
        syncStatusIcon.contains("if hasPolicySyncFailure { return ReFocusIconography.Website.syncMismatch }") &&
        syncStatusIcon.contains("if hasPolicySyncPending { return ReFocusIconography.Website.syncPending }"),
    "Settings account sync row must prioritize policy failure/pending states with friendly copy ahead of generic coordinator status."
)

try require(
    syncStatusTitle.range(of: "if hasPolicySyncFailure")!.lowerBound < syncStatusTitle.range(of: "if syncCoordinator.syncStatus == .error")!.lowerBound &&
        syncStatusTitle.range(of: "if hasPolicySyncPending")!.lowerBound < syncStatusTitle.range(of: "if syncCoordinator.syncStatus == .error")!.lowerBound &&
        syncStatusIcon.range(of: "if hasPolicySyncFailure")!.lowerBound < syncStatusIcon.range(of: "if syncCoordinator.syncStatus == .error")!.lowerBound &&
        syncStatusIcon.range(of: "if hasPolicySyncPending")!.lowerBound < syncStatusIcon.range(of: "if syncCoordinator.syncStatus == .error")!.lowerBound,
    "Settings account sync row must evaluate policy failure/pending before generic coordinator error state."
)

try require(
    settings.contains("syncCoordinator.syncStatus == .synced && !hasPolicySyncFailure && !hasPolicySyncPending"),
    "Settings readiness count must not mark device sync ready while queued policy mutations are pending or failed."
)

    try require(
        settings.contains("case retryPolicySync") &&
            settings.contains("diagnosticsShouldShowSavedSitesStep") &&
            settings.contains("id: \"saved-sites-sync\"") &&
            settings.contains("title: connectedDevicesUpdateOtherDeviceTitle") &&
            settings.contains("detail: connectedDevicesUpdateOtherDeviceDetail") &&
            settings.contains("buttonTitle: \"Update\"") &&
            settings.contains("action: .retryPolicySync") &&
            !settings.contains("title: \"Retry website sync\""),
        "Diagnostics recovery checklist must collapse policy-sync recovery into one plain saved-sites row when website/routine/schedule mutations need replay."
    )

try require(
    settings.contains("try? await websiteSyncManager.retryPendingWebsiteMutations()") &&
        settings.contains("try? await modeSyncManager.retryPendingModeMutations()") &&
        settings.contains("try? await scheduleSyncManager.retryPendingScheduleMutations()"),
    "Settings retry path must replay queued website, routine, and schedule mutations instead of only reconnecting realtime."
)

try require(
    websiteSyncManager.contains("@Published private(set) var lastSyncedAt: Date?") &&
        websiteSyncManager.contains("lastSyncedAt = Date()"),
    "WebsiteSyncManager must publish last successful sync time for the Settings proof strip."
)

try require(
    settings.contains("private var syncProofStrip: some View") &&
        settings.contains("latestSuccessfulSyncAt") &&
        settings.contains("websiteSyncManager.lastSyncedAt") &&
        settings.contains("deviceRegistry.lastRegisteredAt") &&
        settings.contains("latestSyncProofText") &&
        settings.contains("sites") &&
        settings.contains("devices") &&
        settings.contains("saved"),
    "Settings header must expose compact sync proof with sites, devices, and last successful sync."
)

print("Settings policy sync status verified: account readiness, proof strip, and diagnostics include website, routine, and schedule pending/failure recovery.")
