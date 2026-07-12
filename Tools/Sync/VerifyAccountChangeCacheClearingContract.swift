import Foundation

// Contract: one account's local sync caches never leak into another account.
//
// Every sync manager keeps device-local caches and pending offline queues
// (UserDefaults + in-memory published state). Before the confirmed sync-audit
// fix, a second account signing in on the same device inherited the previous
// account's websites/modes/schedules/settings/stats — and uploaded them into
// its own cloud data via pushAllLocalData — while the previous account's
// queued remote deletes fired against the NEW account's rows.
//
// The fix: SyncCoordinator stamps the cache-owner user id and, on every sync
// entry (subscribeAll and bootstrapDeviceSync — the latter BEFORE
// pushAllLocalData), wipes all managers' local state when the signed-in user
// differs from the stamp. Sign-out alone deliberately clears nothing: local
// blocking keeps working signed-out, and the same account re-signing-in keeps
// its cache.

enum AccountChangeCacheClearingContractError: Error, CustomStringConvertible {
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
        throw AccountChangeCacheClearingContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw AccountChangeCacheClearingContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

do {
    let coordinator = try source("ReFocus/Core/Managers/SyncCoordinator.swift")

    // 1. The owner stamp and the reconcile guard exist.
    try requireContains(
        coordinator,
        "cacheOwnerKey",
        "SyncCoordinator must stamp which account owns the on-device sync caches."
    )
    try requireContains(
        coordinator,
        "func reconcileCacheOwnership()",
        "SyncCoordinator must reconcile cache ownership on sync entry."
    )

    // 2. Both sync entry points run the guard, and bootstrap runs it BEFORE
    //    pushing local data (a stale push is exactly the leak).
    try require(
        coordinator.components(separatedBy: "try reconcileCacheOwnership()").count - 1 >= 2,
        "Both subscribeAll and bootstrapDeviceSync must reconcile cache ownership."
    )
    if let pushRange = coordinator.range(of: "try await pushAllLocalData()") {
        let beforePush = String(coordinator[..<pushRange.lowerBound])
        try require(
            beforePush.contains("try reconcileCacheOwnership()"),
            "bootstrapDeviceSync must reconcile cache ownership BEFORE pushAllLocalData."
        )
    } else {
        throw AccountChangeCacheClearingContractError.missingContract(
            "bootstrapDeviceSync must push local data via pushAllLocalData()."
        )
    }

    // 3. Every synced-data manager participates in the wipe.
    let managers = [
        "WebsiteSyncManager",
        "FocusModeSyncManager",
        "ScheduleSyncManager",
        "TimerSyncManager",
        "UserSettingsSyncManager",
        "UserStatsSyncManager",
        "FocusSessionSyncManager",
    ]
    for manager in managers {
        try requireContains(
            coordinator,
            "\(manager).shared.clearLocalStateForAccountChange()",
            "SyncCoordinator must clear \(manager) on account change."
        )
        let managerSource = try source("ReFocus/Core/Managers/\(manager).swift")
        try requireContains(
            managerSource,
            "func clearLocalStateForAccountChange()",
            "\(manager) must implement clearLocalStateForAccountChange()."
        )
    }

    // 3b. Feature managers with global UserDefaults keys participate too
    //     (cross-vendor review finding: exit history, strict-mode config, and
    //     regret windows leaked across accounts on shared devices), and the
    //     device registry clears on the account-change path as well.
    for manager in ["HardModeManager", "RegretPreventionManager"] {
        try requireContains(
            coordinator,
            "\(manager).shared.clearLocalStateForAccountChange()",
            "SyncCoordinator must clear \(manager) on account change."
        )
        let managerSource = try source("ReFocus/Core/Managers/\(manager).swift")
        try requireContains(
            managerSource,
            "func clearLocalStateForAccountChange()",
            "\(manager) must implement clearLocalStateForAccountChange()."
        )
    }
    try requireContains(
        coordinator,
        "DeviceRegistryManager.shared.clearLocalState()",
        "SyncCoordinator must clear the device registry on account change."
    )

    // 4. The persistent queues and caches are actually removed from disk.
    let websiteSync = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
    for key in ["localStorageKey", "pendingRemoteDeleteDomainsKey"] {
        try require(
            websiteSync.contains("defaults.removeObject(forKey: Self.\(key))")
                || websiteSync.contains("UserDefaults.standard.removeObject(forKey: Self.\(key))"),
            "WebsiteSyncManager account-change clear must remove \(key) from UserDefaults."
        )
    }
    let modeSync = try source("ReFocus/Core/Managers/FocusModeSyncManager.swift")
    try requireContains(
        modeSync,
        "UserDefaults.standard.removeObject(forKey: Self.pendingRemoteDeleteModeIdsKey)",
        "FocusModeSyncManager account-change clear must drop the queued mode deletes."
    )
    let scheduleSync = try source("ReFocus/Core/Managers/ScheduleSyncManager.swift")
    try requireContains(
        scheduleSync,
        "UserDefaults.standard.removeObject(forKey: Self.pendingRemoteDeleteScheduleIdsKey)",
        "ScheduleSyncManager account-change clear must drop the queued schedule deletes."
    )

    // 5. The local model managers reset too (modes reseed defaults; schedules
    //    unregister their DeviceActivity registrations).
    let modeManager = try source("ReFocus/Core/Managers/FocusModeManager.swift")
    try requireContains(
        modeManager,
        "func resetForAccountChange()",
        "FocusModeManager must reset local modes on account change."
    )
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    try requireContains(
        scheduleManager,
        "func resetForAccountChange()",
        "ScheduleManager must reset local schedules on account change."
    )
    try requireContains(
        scheduleManager,
        "DeviceActivityScheduler.shared.unregisterSchedule(schedule.id)",
        "ScheduleManager account-change reset must unregister DeviceActivity schedules."
    )

    print("Account-change cache clearing contract verified: cross-account cache leaks and delete replays are guarded at both sync entry points across all seven sync managers.")
} catch {
    print("Account-change cache clearing contract failed: \(error)")
    exit(1)
}
