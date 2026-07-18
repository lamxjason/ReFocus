import Foundation

// Contract: becoming active refreshes cloud truth across all sync managers.
//
// Realtime can miss updates while suspended. refreshAll must pull websites,
// modes, schedules, timer (incl. offline-stop replay), settings, sessions,
// and device heartbeat — not just stats.

enum ForegroundSyncRefreshContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path): return "Missing file: \(path)"
        case .missingContract(let message): return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ForegroundSyncRefreshContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ForegroundSyncRefreshContractError.missingContract(message)
    }
}

do {
    let coordinator = try source("ReFocus/Core/Managers/SyncCoordinator.swift")
    let refreshBody: String
    if let range = coordinator.range(of: "func refreshAll() async {") {
        refreshBody = String(coordinator[range.lowerBound...])
            .components(separatedBy: "\n    /// Push all local data")
            .first ?? ""
    } else {
        throw ForegroundSyncRefreshContractError.missingContract("refreshAll must exist.")
    }

    for token in [
        "WebsiteSyncManager.shared.fetchWebsites()",
        "FocusModeSyncManager.shared.fetchModes()",
        "ScheduleSyncManager.shared.fetchSchedules()",
        "TimerSyncManager.shared.fetchCurrentState()",
        "UserSettingsSyncManager.shared.fetchSettings()",
        "FocusSessionSyncManager.shared.fetchAllSessions()",
        "DeviceRegistryManager.shared.registerCurrentDevice()"
    ] {
        try require(
            refreshBody.contains(token),
            "refreshAll must call \(token)."
        )
    }

    let app = try source("ReFocus/App/ReFocusApp.swift")
    try require(
        app.contains("scenePhase") &&
            app.contains("phase == .active") &&
            app.contains("SyncCoordinator.shared.refreshAll()"),
        "App must refresh sync truth when the scene becomes active."
    )

    let bootstrap = try source("ReFocus/Core/Managers/SyncCoordinator.swift")
    if let pushRange = bootstrap.range(of: "try await pushAllLocalData()") {
        let beforePush = String(bootstrap[..<pushRange.lowerBound])
        try require(
            beforePush.contains("fetchWebsites()") &&
                beforePush.contains("fetchModes()") &&
                beforePush.contains("fetchSchedules()"),
            "bootstrapDeviceSync must pull websites/modes/schedules BEFORE push."
        )
    } else {
        throw ForegroundSyncRefreshContractError.missingContract(
            "bootstrapDeviceSync must push via pushAllLocalData()."
        )
    }

    print("VerifyForegroundSyncRefreshContract: PASS")
} catch {
    fputs("VerifyForegroundSyncRefreshContract: FAIL\n\(error)\n", stderr)
    exit(1)
}
