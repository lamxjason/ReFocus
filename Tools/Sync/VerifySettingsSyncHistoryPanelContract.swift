import Foundation

enum SettingsSyncHistoryPanelError: Error, CustomStringConvertible {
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
        throw SettingsSyncHistoryPanelError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsSyncHistoryPanelError.missingContract(message)
    }
}

func run() throws {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        settings.contains("private struct SyncHistoryEvent: Identifiable") &&
            settings.contains("let occurredAt: Date?") &&
            settings.contains("let isAttentionState: Bool"),
        "Settings must model sync-history rows as structured events with timestamps and attention states."
    )

    try require(
        settings.contains("private var syncHistoryPanel: some View") &&
            settings.contains("\"Recent activity\"") &&
            settings.contains("ForEach(syncHistoryEvents.prefix(5))") &&
            settings.contains("syncHistoryRow("),
        "Settings must expose a compact recent-activity timeline inside the linked-devices setup area."
    )

    try require(
        settings.contains("private var syncHistoryEvents: [SyncHistoryEvent]") &&
            settings.contains("websiteSyncManager.lastSyncedAt") &&
            settings.contains("modeSyncManager.lastSyncedAt") &&
            settings.contains("scheduleSyncManager.lastSyncedAt") &&
            settings.contains("userSettingsSyncManager.lastSyncedAt") &&
            settings.contains("userStatsSyncManager.lastSyncedAt") &&
            settings.contains("focusSessionSyncManager.lastSyncedAt") &&
            settings.contains("deviceRegistry.mostRecentOtherDevice") &&
            settings.contains("deviceRegistry.mostRecentWebsitePolicyMatchedDevice"),
        "Sync History must summarize website, routine, schedule, settings, Activity, session, device, and policy-match evidence."
    )

    try require(
        settings.contains("All changes saved") &&
            settings.contains("Sites saved") &&
            settings.contains("Retry") &&
            settings.contains("Sessions updated") &&
            settings.contains("connectedDevicesKeepCurrentListTitle") &&
            !settings.contains("Websites differ"),
        "Sync History must use action-first user-facing proof labels rather than backend jargon or vague ready states."
    )

    try require(
        settings.contains("syncHistoryEmptyState") &&
            settings.contains("No activity yet") &&
            settings.contains("Refresh") &&
            settings.contains("syncHistoryPanel"),
        "Sync History must have an empty state and a refresh action instead of disappearing."
    )

    try require(
        mobbinReferences.contains("Settings Opal Calm Plain Rows") &&
            mobbinReferences.contains("https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d") &&
            mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm sync-history references used for this slice."
    )

    try require(
        developmentStatus.contains("Settings Opal Calm Plain Rows") &&
        developmentStatus.contains("Recent activity") &&
        developmentStatus.contains("VerifySettingsSyncHistoryPanelContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Settings Sync History Panel implementation and verifier."
    )

    try require(
        designQA.contains("Settings Opal Calm Plain Rows") &&
        designQA.contains("VerifySettingsSyncHistoryPanelContract.swift") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
        "DESIGN_QA.md must record design QA and Mobbin reference rationale for the sync-history panel."
    )

    print("Settings Sync History Panel verified: Settings exposes recent sync events, attention states, refresh, Mobbin references, and status ledgers.")
}

do {
    try run()
} catch {
    let message = "Settings Sync History Panel verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
