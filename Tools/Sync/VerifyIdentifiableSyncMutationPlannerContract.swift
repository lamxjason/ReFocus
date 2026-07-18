import Foundation

// Contract: UUID-keyed sync entities (modes/schedules) must not resurrect
// cloud deletes on push, matching WebsiteSyncMutationPlanner semantics.

enum IdentifiableSyncMutationPlannerContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path): return "Missing file: \(path)"
        case .missingContract(let message): return message
        }
    }
}

/// Mirror of production IdentifiableSyncMutationPlanner for executable checks.
enum ContractIdentifiableSyncMutationPlanner {
    static func shouldRetainLocal(
        id: UUID,
        remoteIds: Set<UUID>,
        previouslySyncedIds: Set<UUID>,
        pendingRemoteDeleteIds: Set<UUID>,
        pendingSyncIds: Set<UUID>
    ) -> Bool {
        if pendingRemoteDeleteIds.contains(id) { return false }
        if previouslySyncedIds.contains(id)
            && !remoteIds.contains(id)
            && !pendingSyncIds.contains(id) {
            return false
        }
        return true
    }

    static func localOnlyIdsForPush(
        localIds: [UUID],
        remoteIds: Set<UUID>,
        previouslySyncedIds: Set<UUID>,
        pendingRemoteDeleteIds: Set<UUID>,
        pendingSyncIds: Set<UUID>
    ) -> [UUID] {
        localIds.filter { id in
            guard !remoteIds.contains(id) else { return false }
            guard !pendingRemoteDeleteIds.contains(id) else { return false }
            if previouslySyncedIds.contains(id) && !pendingSyncIds.contains(id) {
                return false
            }
            return true
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw IdentifiableSyncMutationPlannerContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw IdentifiableSyncMutationPlannerContractError.missingContract(message)
    }
}

do {
    let planner = try source("ReFocus/Core/Models/IdentifiableSyncMutationPlanner.swift")
    try require(
        planner.contains("previouslySyncedIds") &&
            planner.contains("pendingSyncIds") &&
            planner.contains("shouldRetainLocal") &&
            planner.contains("localOnlyIdsForPush"),
        "Planner must treat previously synced ids as remote-delete winners unless pending."
    )

    let coordinator = try source("ReFocus/Core/Managers/SyncCoordinator.swift")
    try require(
        coordinator.contains("FocusModeSyncManager.shared.fetchModes()")
            && coordinator.contains("ScheduleSyncManager.shared.fetchSchedules()"),
        "bootstrapDeviceSync must pull modes and schedules before push."
    )
    if let pushRange = coordinator.range(of: "try await pushAllLocalData()") {
        let beforePush = String(coordinator[..<pushRange.lowerBound])
        try require(
            beforePush.contains("fetchModes()") && beforePush.contains("fetchSchedules()"),
            "Mode/schedule fetch must run BEFORE pushAllLocalData."
        )
    } else {
        throw IdentifiableSyncMutationPlannerContractError.missingContract(
            "bootstrapDeviceSync must call pushAllLocalData()."
        )
    }

    let modes = try source("ReFocus/Core/Managers/FocusModeSyncManager.swift")
    let schedules = try source("ReFocus/Core/Managers/ScheduleSyncManager.swift")
    for (name, text) in [("FocusModeSyncManager", modes), ("ScheduleSyncManager", schedules)] {
        try require(
            text.contains("previouslySynced") && text.contains("IdentifiableSyncMutationPlanner"),
            "\(name) must track previously synced ids and use the shared planner."
        )
        try require(
            text.contains("func fetchModes()") || text.contains("func fetchSchedules()"),
            "\(name) must expose a public fetch for pull-before-push."
        )
        try require(
            text.contains("shouldRetainLocal")
                && (text.contains("deleteModeFromSync") || text.contains("deleteScheduleFromSync")),
            "\(name) must drop locally resurrected deletes via shouldRetainLocal."
        )
        try require(
            text.contains("localOnlyIdsForPush"),
            "\(name) push path must use localOnlyIdsForPush so remote deletes are not upserted back."
        )
    }

    // Executable rules
    let deleted = UUID()
    let fresh = UUID()
    let remoteOnly = UUID()
    try require(
        !ContractIdentifiableSyncMutationPlanner.shouldRetainLocal(
            id: deleted,
            remoteIds: [remoteOnly],
            previouslySyncedIds: [deleted],
            pendingRemoteDeleteIds: [],
            pendingSyncIds: []
        ),
        "Previously synced id missing from remote must be dropped locally."
    )
    try require(
        ContractIdentifiableSyncMutationPlanner.shouldRetainLocal(
            id: deleted,
            remoteIds: [],
            previouslySyncedIds: [deleted],
            pendingRemoteDeleteIds: [],
            pendingSyncIds: [deleted]
        ),
        "Pending local mutation may keep a previously synced id."
    )
    try require(
        ContractIdentifiableSyncMutationPlanner.localOnlyIdsForPush(
            localIds: [deleted, fresh],
            remoteIds: [],
            previouslySyncedIds: [deleted],
            pendingRemoteDeleteIds: [],
            pendingSyncIds: []
        ) == [fresh],
        "Push must skip resurrecting a cloud-deleted id; true local-only ids still push."
    )

    print("VerifyIdentifiableSyncMutationPlannerContract: PASS")
} catch {
    fputs("VerifyIdentifiableSyncMutationPlannerContract: FAIL\n\(error)\n", stderr)
    exit(1)
}
