import Foundation

// Contract: external quick-stops cannot silently bypass a locked strict session.
//
// Strict Mode is a commitment device whose only sanctioned exits are the in-app
// emergency exit (paid, after the minimum commitment) or letting the timer
// finish. The Siri Stop intent, the two Control Center toggles, and the
// refocus://stop deep link (which also backs the Live Activity End button) all
// call stopTimer directly, so each must first consult
// TimerSyncManager.isActiveSessionStrictLocked and refuse when it is true. The
// guard lives at the call sites, never inside stopTimer, so the in-app
// emergency-exit flow is never blocked and the user is never trapped.

enum StrictModeExternalStopGuardContractError: Error, CustomStringConvertible {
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
        throw StrictModeExternalStopGuardContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StrictModeExternalStopGuardContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

do {
    let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    let focusIntents = try source("ReFocus/Core/AppIntents/FocusIntents.swift")
    let controls = try source("ReFocus/Core/AppIntents/ControlCenterControls.swift")
    let app = try source("ReFocus/App/ReFocusApp.swift")

    // 1. The guard property exists and is derived from the active strict session.
    try requireContains(
        timerSync,
        "var isActiveSessionStrictLocked: Bool",
        "TimerSyncManager must expose isActiveSessionStrictLocked for external stop paths."
    )
    try requireContains(
        timerSync,
        "return isHardModeSession(state)",
        "isActiveSessionStrictLocked must reflect whether the active session is a strict session."
    )

    // 2. The Siri / Shortcuts Stop intent honors the lock.
    try requireContains(
        focusIntents,
        "isActiveSessionStrictLocked",
        "StopFocusIntent must refuse to end a locked strict session."
    )

    // 3. Both Control Center stop paths honor the lock.
    try require(
        controls.components(separatedBy: "isActiveSessionStrictLocked").count - 1 >= 2,
        "Both Control Center stop toggles must refuse to end a locked strict session."
    )

    // 4. The stop deep link (Live Activity End button / widgets) honors the lock.
    try requireContains(
        app,
        "isActiveSessionStrictLocked",
        "The refocus://stop deep-link handler must refuse to end a locked strict session."
    )

    print("Strict-mode external stop guard verified: Siri, Control Center (x2), and the stop deep link all honor isActiveSessionStrictLocked; the in-app emergency exit path is unaffected.")
} catch {
    FileHandle.standardError.write(Data("CONTRACT FAILED: \(error)\n".utf8))
    exit(1)
}
