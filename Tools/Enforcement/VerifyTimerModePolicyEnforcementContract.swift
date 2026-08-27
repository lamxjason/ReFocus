import Foundation

enum TimerModePolicyContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected timer-mode policy enforcement contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw TimerModePolicyContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw TimerModePolicyContractError.missingPattern(message)
    }
}

func run() throws {
    let timerState = try contents(of: "ReFocus/Core/Models/SharedTimerState.swift")
    try require(
        timerState.contains("var modeId: UUID?") &&
        timerState.contains("var modeName: String?") &&
        timerState.contains("var modeIcon: String?") &&
        timerState.contains("var activeWebsiteDomains: [String]") &&
        timerState.contains("var activeSessionId: UUID?") &&
        timerState.contains("case activeSessionId = \"active_session_id\"") &&
        timerState.contains("case activeWebsiteDomains = \"active_website_domains\""),
        "Shared timer state must carry a per-session id and synced focus-mode website snapshot so another device can enforce and finalize the same session."
    )

    let timerSync = try contents(of: "ReFocus/Core/Managers/TimerSyncManager.swift")
    try require(
        timerSync.contains("activeWebsiteDomains: [String] = []") &&
        timerSync.contains("modeId: UUID? = nil") &&
        timerSync.contains("newState.activate(") &&
        timerSync.contains("activeWebsiteDomains: activeWebsiteDomains") &&
        timerSync.contains("state.modeName ?? currentModeName") &&
        timerSync.contains("enum FocusTimerStartPolicy") &&
        timerSync.contains("static func startSyncedOrLocalResult(") &&
        !timerSync.contains("static func startSyncedOrLocal(") &&
        timerSync.contains("BlockEnforcementManager.shared.prepareTimerPolicy(mode: snapshot.mode)") &&
        timerSync.contains("modeId: snapshot.mode?.id") &&
        timerSync.contains("activeWebsiteDomains: snapshot.activeModeWebsiteDomains"),
        "TimerSyncManager and its start-policy helper must write/read active mode metadata plus the website policy snapshot for synced timers."
    )

    let enforcement = try contents(of: "ReFocus/Core/Managers/BlockEnforcementManager.swift")
    try require(
        enforcement.contains("private var activeTimerWebsiteDomains: Set<String> = []") &&
        enforcement.contains("func prepareTimerPolicy(mode: FocusMode?)") &&
        enforcement.contains("private func applyTimerStatePolicy(_ state: SharedTimerState)") &&
        enforcement.contains("activeTimerWebsiteDomains") &&
        enforcement.contains("activeTimerAppSelection") &&
        enforcement.contains("websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)"),
        "BlockEnforcementManager must apply selected timer mode apps/websites instead of only the global blocking policy."
    )

    let focusSession = try contents(of: "ReFocus/Features/Timer/FocusSessionView.swift")
    try require(
        focusSession.contains("showingEmptyProtectionWarning") &&
        focusSession.contains("hasTimerProtectionTargets") &&
        focusSession.contains("blockEnforcementManager.prepareTimerPolicy(mode: selectedMode)") &&
        focusSession.contains("try await timerSyncManager.startTimer(") &&
        focusSession.contains("activeWebsiteDomains: activeModeWebsiteDomains") &&
        focusSession.contains("showingQuickBlockEditor = true"),
        "FocusSessionView must warn before empty-protection sessions and prepare the selected mode policy before starting the timer."
    )

    let macFocus = try contents(of: "ReFocus/Platform/macOS/MacFocusView.swift")
    try require(
        macFocus.contains("showingEmptyProtectionWarning") &&
        macFocus.contains("hasTimerProtectionTargets") &&
        macFocus.contains("blockEnforcementManager.prepareTimerPolicy(mode: selectedMode)") &&
        macFocus.contains("try await timerSyncManager.startTimer(") &&
        macFocus.contains("modeId: selectedMode?.id") &&
        macFocus.contains("activeWebsiteDomains: activeModeWebsiteDomains") &&
        macFocus.contains("blockedWebsites: activeSessionWebsiteDomains") &&
        macFocus.contains("showingBlockingEditor = true"),
        "MacFocusView must match iOS: warn before empty-protection sessions, prepare selected mode policy, and sync active website snapshots."
    )

    let focusIntents = try contents(of: "ReFocus/Core/AppIntents/FocusIntents.swift")
    try require(
        focusIntents.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: validDuration)") &&
        focusIntents.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: preset.minutes)") &&
        focusIntents.contains("return .result(dialog: intentDialog(result.refusalDialog))"),
        "App Shortcuts must use the shared protected-start policy and refuse hollow protected sessions."
    )

    let controlCenter = try contents(of: "ReFocus/Core/AppIntents/ControlCenterControls.swift")
    try require(
        controlCenter.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: 25)") &&
        !controlCenter.contains("TimerSyncManager.shared.startTimer(durationMinutes: 25)"),
        "Control Center start/toggle controls must use the shared protected-start policy instead of directly starting policy-less timers."
    )

    let focusFilter = try contents(of: "ReFocus/Core/AppIntents/FocusFilterIntents.swift")
    try require(
        focusFilter.contains("let mode = await FocusTimerStartPolicy.mode(for: focusModeId)") &&
        focusFilter.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(") &&
        focusFilter.contains("FocusTimerStartPolicy.preparePolicy(mode: mode)") &&
        focusFilter.contains("snapshot.hasProtectionTargets"),
        "Focus Filters must apply the selected mode policy for timer and blocking-only activation."
    )

    let app = try contents(of: "ReFocus/App/ReFocusApp.swift")
    try require(
        app.contains("FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: duration)") &&
        app.contains("openAppSurface(for: result.refusalReason)"),
        "refocus://start must use the shared protected-start policy and route empty starts into blocklist setup."
    )

    let migration = try contents(of: "supabase/migrations/20260118000000_timer_active_policy_snapshot.sql")
    try require(
        migration.contains("ALTER TABLE public.timer_states") &&
        migration.contains("active_website_domains") &&
        migration.contains("mode_id") &&
        migration.contains("mode_name") &&
        migration.contains("mode_icon"),
        "Supabase migrations must add active timer policy snapshot columns."
    )

    let sessionIdMigration = try contents(of: "supabase/migrations/20260119000000_timer_active_session_id.sql")
    try require(
        sessionIdMigration.contains("ALTER TABLE public.timer_states") &&
        sessionIdMigration.contains("active_session_id"),
        "Supabase migrations must add the active per-session timer id."
    )

    print("Timer mode policy enforcement contract verified: timer starts apply selected mode policy, sync active session ids and website snapshots, and warn before empty protection.")
}

do {
    try run()
} catch {
    let message = "Timer mode policy enforcement contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
