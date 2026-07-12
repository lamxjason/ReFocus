import Foundation

enum TimerSessionFinalizationContractError: Error, CustomStringConvertible {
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
        throw TimerSessionFinalizationContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TimerSessionFinalizationContractError.missingContract(message)
    }
}

let timerState = try source("ReFocus/Core/Models/SharedTimerState.swift")
let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
let statsManager = try source("ReFocus/Core/Managers/StatsManager.swift")
let sessionSync = try source("ReFocus/Core/Managers/FocusSessionSyncManager.swift")
let focusSessionView = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let macFocusView = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let focusIntents = try source("ReFocus/Core/AppIntents/FocusIntents.swift")
let controlCenter = try source("ReFocus/Core/AppIntents/ControlCenterControls.swift")
let refocusApp = try source("ReFocus/App/ReFocusApp.swift")
let supabaseContract = try source("Tools/Supabase/VerifySupabaseContract.swift")
let sessionIdMigration = try source("supabase/migrations/20260119000000_timer_active_session_id.sql")

try require(
    timerState.contains("var activeSessionId: UUID?") &&
        timerState.contains("case activeSessionId = \"active_session_id\"") &&
        timerState.contains("activeSessionId = UUID()") &&
        timerState.contains("activeSessionId = nil"),
    "SharedTimerState must create and clear a per-focus-session id distinct from the one-row timer state id."
)

try require(
    timerSync.contains("private var finalizedSessionIds: Set<UUID> = []") &&
        timerSync.contains("private func finalizeSessionIfNeeded(from activeState: SharedTimerState, completed: Bool) async") &&
        timerSync.contains("let sessionId = activeState.activeSessionId ?? activeState.id") &&
        timerSync.contains("StatsManager.shared.recordSession(session)") &&
        timerSync.contains("await FocusSessionSyncManager.shared.saveSession(session)") &&
        timerSync.contains("let blockedWebsites = Array(WebsiteSyncManager.shared.domains.union(activeState.activeWebsiteDomains)).sorted()"),
    "TimerSyncManager must finalize TimerSync-backed sessions once, preserve active website snapshots, record local stats, and save the session remotely."
)

try require(
    timerSync.contains("let activeState = state") &&
        timerSync.contains("await finalizeSessionIfNeeded(from: activeState, completed: completed)") &&
        timerSync.contains("let previousState = timerState") &&
        timerSync.contains("isCompletedStop(previousState: previousState, inactiveState: state)") &&
        timerSync.contains("await finalizeSessionIfNeeded(from: previousState, completed: completed)"),
    "Synced/local stops and remote inactive updates must all flow through the same session finalizer."
)

try require(
    statsManager.contains("guard !sessions.contains(where: { $0.id == session.id }) else") &&
        statsManager.contains("return") &&
        statsManager.contains("sessions.append(session)"),
    "StatsManager must dedupe by focus session id before awarding XP."
)

try require(
    sessionSync.contains(".upsert(session, onConflict: \"id\")") &&
        sessionSync.contains("syncedSessions.firstIndex(where: { $0.id == session.id })") &&
        sessionSync.contains("syncedSessions[index] = session"),
    "FocusSessionSyncManager must upsert by session id and keep its local cache idempotent."
)

try require(
    focusSessionView.contains("try await timerSyncManager.stopTimer(completed: false)") &&
        macFocusView.contains("try? await timerSyncManager.stopTimer(completed: false)") &&
        macFocusView.contains("stopLocalTimer(completed: true)") &&
        macFocusView.contains("private func stopLocalTimer(completed: Bool = false)") &&
        focusIntents.contains("try await timerSync.stopTimer(completed: false)") &&
        focusIntents.contains("await timerSync.stopLocalTimer(completed: false)") &&
        controlCenter.contains("try await TimerSyncManager.shared.stopTimer(completed: false)") &&
        controlCenter.contains("await TimerSyncManager.shared.stopLocalTimer(completed: false)") &&
        refocusApp.contains("try await timerSyncManager.stopTimer(completed: false)") &&
        refocusApp.contains("await timerSyncManager.stopLocalTimer(completed: false)"),
    "Manual UI, Shortcut, Control Center, and deep-link stops must be incomplete; only timer expiry should complete sessions."
)

try require(
    supabaseContract.contains("\"active_session_id\"") &&
        sessionIdMigration.contains("ALTER TABLE public.timer_states") &&
        sessionIdMigration.contains("active_session_id"),
    "Supabase contract and migrations must expose active_session_id for hosted sync."
)

print("Timer session finalization contract verified: synced timers carry per-session ids, stop paths finalize idempotently, stats dedupe XP, and manual stops are incomplete.")
