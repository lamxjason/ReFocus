import Foundation

// Contract: offline timer stops are session-scoped.
//
// Before this fix, reconnect replayed a queued stop against ANY active cloud
// timer row — so leaving early offline on iPhone could kill a Focus session
// that Mac started while iPhone was offline.
//
// The fix: queue session id with the pending stop, and only apply when the
// cloud row's active_session_id (or id) matches. Legacy queues without a
// session id only apply when remote startTime <= queuedAt.

enum TimerOfflineStopSessionScopeContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path): return "Missing file: \(path)"
        case .missingContract(let message): return message
        }
    }
}

/// Mirror of production TimerOfflineStopPlanner.shouldApply for executable checks.
enum ContractTimerOfflineStopPlanner {
    static func shouldApply(
        pendingSessionId: String?,
        pendingQueuedAt: Date,
        remoteSessionId: UUID,
        remoteActiveSessionId: UUID?,
        remoteStartTime: Date?,
        remoteIsActive: Bool
    ) -> Bool {
        guard remoteIsActive else { return false }
        let cloudSessionId = (remoteActiveSessionId ?? remoteSessionId).uuidString
        if let pendingSessionId {
            return pendingSessionId == cloudSessionId
        }
        if let remoteStartTime {
            return remoteStartTime <= pendingQueuedAt
        }
        return false
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw TimerOfflineStopSessionScopeContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TimerOfflineStopSessionScopeContractError.missingContract(message)
    }
}

do {
    let planner = try source("ReFocus/Core/Models/TimerOfflineStopPlanner.swift")
    try require(
        planner.contains("enum TimerOfflineStopPlanner") &&
            planner.contains("pendingSessionId") &&
            planner.contains("remoteActiveSessionId") &&
            planner.contains("return pendingSessionId == cloudSessionId"),
        "TimerOfflineStopPlanner must session-scope offline stops."
    )

    let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    try require(
        timerSync.contains("sessionId: String?") &&
            timerSync.contains("sessionId: activeState.activeSessionId ?? activeState.id") &&
            timerSync.contains("TimerOfflineStopPlanner.shouldApply"),
        "TimerSyncManager must queue session ids and use TimerOfflineStopPlanner."
    )
    try require(
        timerSync.contains("shouldApplyPendingRemoteStop(pending: pending, remoteState: state)") &&
            timerSync.contains("clearPendingRemoteStop()"),
        "fetchCurrentState must apply or clear pending stops using the planner."
    )

    let stopped = UUID()
    let newer = UUID()
    let queuedAt = Date()
    try require(
        ContractTimerOfflineStopPlanner.shouldApply(
            pendingSessionId: stopped.uuidString,
            pendingQueuedAt: queuedAt,
            remoteSessionId: stopped,
            remoteActiveSessionId: stopped,
            remoteStartTime: queuedAt.addingTimeInterval(-60),
            remoteIsActive: true
        ),
        "Matching session id must apply."
    )
    try require(
        !ContractTimerOfflineStopPlanner.shouldApply(
            pendingSessionId: stopped.uuidString,
            pendingQueuedAt: queuedAt,
            remoteSessionId: newer,
            remoteActiveSessionId: newer,
            remoteStartTime: queuedAt.addingTimeInterval(30),
            remoteIsActive: true
        ),
        "Newer remote session must NOT be killed by a stale offline stop."
    )
    try require(
        !ContractTimerOfflineStopPlanner.shouldApply(
            pendingSessionId: nil,
            pendingQueuedAt: queuedAt,
            remoteSessionId: newer,
            remoteActiveSessionId: newer,
            remoteStartTime: queuedAt.addingTimeInterval(30),
            remoteIsActive: true
        ),
        "Legacy queue must not stop a session started after the queue time."
    )

    print("VerifyTimerOfflineStopSessionScopeContract: PASS")
} catch {
    fputs("VerifyTimerOfflineStopSessionScopeContract: FAIL\n\(error)\n", stderr)
    exit(1)
}
