import Foundation

// Contract: process death cannot strand Screen Time shields, and the
// emergency exit resolves for BOTH session transports.
//
// Two confirmed journey-audit criticals:
// 1. Force-quit mid local session killed the in-view countdown but left the
//    ManagedSettings timer-store shields applied; stopEnforcement() guards on
//    isEnforcing (false after relaunch), so the user's apps stayed blocked
//    forever. Fix: LocalSessionRecord persisted at start / cleared at stop,
//    reconciled on the Focus screen's appear — resume a running session, or
//    credit the finished one and sweep stale enforcement.
// 2. emergencyExitStatus keyed on localTimerStart, which only the local
//    fallback path sets — synced strict sessions (the standard signed-in
//    premium path) could never reach the promised $1.99 emergency exit.
//    Fix: sessionStartTime bridges both transports.

enum LocalSessionRelaunchContractError: Error, CustomStringConvertible {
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
        throw LocalSessionRelaunchContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw LocalSessionRelaunchContractError.missingContract(message)
    }
}

do {
    let record = try source("ReFocus/Core/Models/LocalSessionRecord.swift")
    let sessionView = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let enforcement = try source("ReFocus/Core/Managers/BlockEnforcementManager.swift")

    // 1. The persisted record exists with a stable storage key.
    try require(
        record.contains("static let storageKey = \"localActiveSessionRecord\""),
        "LocalSessionRecord must persist under a stable storage key."
    )

    // 2. Local sessions persist the record at start and clear it at stop.
    try require(
        sessionView.contains("persistLocalSessionRecord()"),
        "startLocalTimer must persist the session record before enforcement starts."
    )
    try require(
        sessionView.contains("LocalSessionRecord.clear()"),
        "stopLocalTimer must clear the persisted record."
    )

    // 3. The Focus screen reconciles on appear: resume or sweep.
    try require(
        sessionView.contains("reconcileLocalSessionAfterRelaunch()"),
        "FocusSessionView must reconcile the persisted local session on appear."
    )
    try require(
        sessionView.contains("blockEnforcementManager.clearStaleEnforcementAfterRelaunch()"),
        "Reconciliation must sweep stale enforcement when no session is running."
    )
    try require(
        sessionView.contains("startLocalCountdownTask()"),
        "Reconciliation must be able to resume a still-running session's countdown."
    )

    // 4. The stale sweep exists and bypasses the isEnforcing guard trap, while
    //    refusing to fire during an actively enforcing session.
    try require(
        enforcement.contains("func clearStaleEnforcementAfterRelaunch()"),
        "BlockEnforcementManager must expose the relaunch sweep."
    )
    if let fnRange = enforcement.range(of: "func clearStaleEnforcementAfterRelaunch()") {
        let body = String(enforcement[fnRange.upperBound...].prefix(300))
        try require(
            body.contains("guard !isEnforcing else { return }"),
            "The relaunch sweep must not clear shields while a session is actively enforcing."
        )
    }

    // 5. Emergency exit resolves for both transports.
    try require(
        sessionView.contains("localTimerStart ?? timerSyncManager.timerState?.startTime"),
        "sessionStartTime must bridge local and synced session transports."
    )
    try require(
        sessionView.contains("guard sessionIsStrict, let start = sessionStartTime else {"),
        "emergencyExitStatus must key on the transport-agnostic session start."
    )

    print("Local-session relaunch reconciliation contract verified: force-quit cannot strand shields, and the emergency exit resolves for local and synced strict sessions alike.")
} catch {
    print("Local-session relaunch reconciliation contract failed: \(error)")
    exit(1)
}
