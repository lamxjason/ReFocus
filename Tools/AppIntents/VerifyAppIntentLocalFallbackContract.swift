import Foundation

enum AppIntentLocalFallbackVerificationError: Error, CustomStringConvertible {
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
        throw AppIntentLocalFallbackVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw AppIntentLocalFallbackVerificationError.missingContract(message)
    }
}

let timerSyncManager = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
let focusIntents = try source("ReFocus/Core/AppIntents/FocusIntents.swift")
let focusFilterIntents = try source("ReFocus/Core/AppIntents/FocusFilterIntents.swift")
let controlCenterControls = try source("ReFocus/Core/AppIntents/ControlCenterControls.swift")
let refocusApp = try source("ReFocus/App/ReFocusApp.swift")

try require(
    timerSyncManager.contains("func startLocalTimer(") &&
        timerSyncManager.contains("duration: TimeInterval") &&
        timerSyncManager.contains("durationMinutes: Int"),
    "TimerSyncManager must expose explicit local-only start APIs for unpaid/offline App Intent fallback."
)

try require(
    timerSyncManager.contains("func stopLocalTimer(reason: FocusSessionEndReason) async"),
    "TimerSyncManager must expose an explicit local-only stop API for unpaid/offline App Intent fallback."
)

try require(
    timerSyncManager.contains("private func startDisplayTimer()") &&
        timerSyncManager.contains("private func stopDisplayTimer()"),
    "TimerSyncManager's internal display ticker must be separated from local session start/stop APIs."
)

try require(
    timerSyncManager.contains("try? await self.stopTimer()") == false,
    "Timer expiry must not call the premium-gated synced stopTimer path."
)

try require(
    timerSyncManager.contains("enum FocusTimerStartPolicy") &&
        timerSyncManager.contains("static func startSyncedOrLocalResult(") &&
        !timerSyncManager.contains("static func startSyncedOrLocal(") &&
        timerSyncManager.contains("try await TimerSyncManager.shared.startTimer(") &&
        timerSyncManager.contains("await TimerSyncManager.shared.startLocalTimer("),
    "The shared protected-start helper must fall back to local timer sessions when synced timer actions are unavailable. Leftover unused startSyncedOrLocal stays deleted."
)

for (name, text) in [
    ("FocusIntents", focusIntents),
    ("FocusFilterIntents", focusFilterIntents),
    ("ControlCenterControls", controlCenterControls),
    ("ReFocusApp", refocusApp)
] {
    try require(
        text.contains("try? await timerSync.startTimer") == false &&
            text.contains("try? await TimerSyncManager.shared.startTimer") == false &&
            text.contains("try? await timerSyncManager.startTimer") == false,
        "\(name) must not silently discard startTimer errors; it must fall back to a local session."
    )
    try require(
        text.contains("try? await timerSync.stopTimer") == false &&
            text.contains("try? await TimerSyncManager.shared.stopTimer") == false &&
            text.contains("try? await timerSyncManager.stopTimer") == false,
        "\(name) must not silently discard stopTimer errors; it must fall back to a local stop."
    )
}

try require(
    focusIntents.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: validDuration)") &&
        focusIntents.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: preset.minutes)") &&
        focusIntents.contains("private func intentDialog(_ message: String) -> IntentDialog") &&
        focusIntents.contains("return .result(dialog: intentDialog(result.refusalDialog))") &&
        focusIntents.contains("stopLocalTimer(reason: .shortcut)"),
    "App Shortcuts must use the shared protected-start helper for local fallback and empty-protection refusal, and keep local stop fallback."
)

try require(
    focusFilterIntents.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(") &&
        focusFilterIntents.contains("FocusTimerStartPolicy.preparePolicy(mode: mode)") &&
        focusFilterIntents.contains("let mode = await FocusTimerStartPolicy.mode(for: focusModeId)"),
    "Focus Filters must use the shared protected-start helper so fallback preserves selected mode metadata and policy snapshots."
)

try require(
    controlCenterControls.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: 25)") &&
        controlCenterControls.contains("stopLocalTimer(reason: .controlCenter)"),
    "Control Center controls must use the shared protected-start helper for local start fallback and keep local stop fallback."
)

try require(
    refocusApp.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: duration)") &&
        refocusApp.contains("openAppSurface(for: result.refusalReason)") &&
        refocusApp.contains("stopLocalTimer(reason: .deepLink)") &&
        refocusApp.contains("extendLocalTimer(by:"),
    "Timer deep links must use the shared protected-start helper for local start fallback, route empty starts to setup, and keep local stop/extend fallback."
)

print("App Intent local fallback verified: shortcuts, Focus Filters, Control Center, and timer deep links use the protected-start helper for local fallback and policy snapshots when premium sync is unavailable.")
