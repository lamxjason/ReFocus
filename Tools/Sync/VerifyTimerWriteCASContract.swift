import Foundation

// Contract: stop/extend timer writes are compare-and-swap on active_session_id.
// A lost race must refetch cloud truth instead of blindly overwriting the row.

enum TimerWriteCASContractError: Error, CustomStringConvertible {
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
        throw TimerWriteCASContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TimerWriteCASContractError.missingContract(message)
    }
}

do {
    let planner = try source("ReFocus/Core/Models/TimerWritePlanner.swift")
    try require(
        planner.contains("expectedSessionId") &&
            planner.contains("didWinCompareAndSwap") &&
            planner.contains("shouldAdoptRemoteAfterLostCAS") &&
            planner.contains("!updatedRows.isEmpty"),
        "TimerWritePlanner must define CAS helpers."
    )

    let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    try require(
        timerSync.contains("TimerWritePlanner.expectedSessionId") &&
            timerSync.contains(".eq(\"active_session_id\"") &&
            timerSync.contains("didWinCompareAndSwap") &&
            timerSync.contains(".select()"),
        "stop/extend must CAS on active_session_id and read back updated rows."
    )

    if let stopRange = timerSync.range(of: "func stopTimer(reason: FocusSessionEndReason) async throws {") {
        let stopBody = String(timerSync[stopRange.lowerBound...])
            .components(separatedBy: "func stopLocalTimer")
            .first ?? ""
        try require(
            stopBody.contains("active_session_id") && stopBody.contains("fetchCurrentState"),
            "stopTimer must CAS on active_session_id and refetch on lost race."
        )
    } else {
        throw TimerWriteCASContractError.missingContract("stopTimer missing.")
    }

    if let extendRange = timerSync.range(of: "func extendTimer(by seconds: TimeInterval) async throws {") {
        let extendBody = String(timerSync[extendRange.lowerBound...])
            .components(separatedBy: "func extendLocalTimer")
            .first ?? ""
        try require(
            extendBody.contains("active_session_id") && extendBody.contains("fetchCurrentState"),
            "extendTimer must CAS on active_session_id and refetch on lost race."
        )
    } else {
        throw TimerWriteCASContractError.missingContract("extendTimer missing.")
    }

    print("VerifyTimerWriteCASContract: PASS")
} catch {
    fputs("VerifyTimerWriteCASContract: FAIL\n\(error)\n", stderr)
    exit(1)
}
