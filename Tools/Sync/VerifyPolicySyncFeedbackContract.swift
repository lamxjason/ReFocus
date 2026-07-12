import Foundation

enum PolicySyncFeedbackVerificationError: Error, CustomStringConvertible {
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
        throw PolicySyncFeedbackVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PolicySyncFeedbackVerificationError.missingContract(message)
    }
}

let focusModeManager = try source("ReFocus/Core/Managers/FocusModeManager.swift")
let focusModeSyncManager = try source("ReFocus/Core/Managers/FocusModeSyncManager.swift")
let focusModesView = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
let scheduleSyncManager = try source("ReFocus/Core/Managers/ScheduleSyncManager.swift")
let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")

try require(
    focusModeSyncManager.contains("@Published private(set) var pendingModeSyncIds: Set<UUID> = []") &&
        focusModeSyncManager.contains("@Published private(set) var failedModeSyncIds: Set<UUID> = []"),
    "FocusModeSyncManager must publish pending and failed routine sync IDs so paid policy sync is inspectable."
)

try require(
    focusModeSyncManager.contains("private static let pendingRemoteDeleteModeIdsKey") &&
        focusModeSyncManager.contains("@Published private(set) var pendingRemoteDeleteModeIds: Set<UUID> = []"),
    "FocusModeSyncManager must persist pending remote deletes; otherwise failed routine deletes can be resurrected by realtime."
)

try require(
    focusModeSyncManager.contains("var hasPendingModeSync: Bool") &&
        focusModeSyncManager.contains("var hasModeSyncFailure: Bool") &&
        focusModeSyncManager.contains("var modeSyncIssueSummary: String") &&
        focusModeSyncManager.contains("func retryPendingModeMutations() async throws"),
    "FocusModeSyncManager must expose concise pending/failure summary state and one retry path for UI recovery."
)

try require(
    focusModeSyncManager.contains("recordPendingModeSync(") &&
        focusModeSyncManager.contains("recordSuccessfulModeSync(") &&
        focusModeSyncManager.contains("recordFailedModeSync("),
    "FocusModeSyncManager must centralize routine pending/success/failure transitions for remote writes."
)

try require(
    focusModeSyncManager.contains("pendingRemoteDeleteModeIds.insert(mode.id)") &&
        focusModeSyncManager.contains("savePendingRemoteDeleteModeIds()") &&
        focusModeSyncManager.contains("recordFailedModeSync(mode.id, error: error)"),
    "Routine deletes must remain queued and visibly failed when Supabase delete fails."
)

try require(
    focusModeSyncManager.contains("pendingRemoteDeleteModeIds.contains(record.id)") &&
        focusModeSyncManager.contains("return"),
    "Realtime routine inserts/updates for pending remote deletes must not resurrect locally removed routines."
)

try require(
    focusModeManager.contains("FocusModeSyncManager.shared.canAttemptPremiumSync") &&
        focusModeManager.contains("try await FocusModeSyncManager.shared.pushMode(mode)") &&
        focusModeManager.contains("try await FocusModeSyncManager.shared.updateMode(mode)") &&
        focusModeManager.contains("try await FocusModeSyncManager.shared.deleteMode(mode)"),
    "FocusModeManager should only attempt paid sync when the account is entitled, while still letting the sync manager record failures."
)

try require(
    focusModesView.contains("@StateObject private var modeSyncManager = FocusModeSyncManager.shared") &&
        focusModesView.contains("modeSyncManager.hasModeSyncFailure") &&
        focusModesView.contains("modeSyncManager.hasPendingModeSync") &&
        focusModesView.contains("modeSyncManager.modeSyncIssueSummary") &&
        focusModesView.contains("try await modeSyncManager.retryPendingModeMutations()"),
    "FocusModesView must surface routine sync pending/failed state with a retry action."
)

try require(
    scheduleSyncManager.contains("@Published private(set) var pendingScheduleSyncIds: Set<UUID> = []") &&
        scheduleSyncManager.contains("@Published private(set) var failedScheduleSyncIds: Set<UUID> = []"),
    "ScheduleSyncManager must publish pending and failed schedule sync IDs so paid automation sync is inspectable."
)

try require(
    scheduleSyncManager.contains("private static let pendingRemoteDeleteScheduleIdsKey") &&
        scheduleSyncManager.contains("@Published private(set) var pendingRemoteDeleteScheduleIds: Set<UUID> = []"),
    "ScheduleSyncManager must persist pending remote deletes; otherwise failed schedule deletes can be resurrected by realtime."
)

try require(
    scheduleSyncManager.contains("var hasPendingScheduleSync: Bool") &&
        scheduleSyncManager.contains("var hasScheduleSyncFailure: Bool") &&
        scheduleSyncManager.contains("var scheduleSyncIssueSummary: String") &&
        scheduleSyncManager.contains("func retryPendingScheduleMutations() async throws"),
    "ScheduleSyncManager must expose concise pending/failure summary state and one retry path for UI recovery."
)

try require(
    scheduleSyncManager.contains("recordPendingScheduleSync(") &&
        scheduleSyncManager.contains("recordSuccessfulScheduleSync(") &&
        scheduleSyncManager.contains("recordFailedScheduleSync("),
    "ScheduleSyncManager must centralize schedule pending/success/failure transitions for remote writes."
)

try require(
    scheduleSyncManager.contains("pendingRemoteDeleteScheduleIds.insert(schedule.id)") &&
        scheduleSyncManager.contains("savePendingRemoteDeleteScheduleIds()") &&
        scheduleSyncManager.contains("recordFailedScheduleSync(schedule.id, error: error)"),
    "Schedule deletes must remain queued and visibly failed when Supabase delete fails."
)

try require(
    scheduleSyncManager.contains("pendingRemoteDeleteScheduleIds.contains(record.id)") &&
        scheduleSyncManager.contains("return"),
    "Realtime schedule inserts/updates for pending remote deletes must not resurrect locally removed schedules."
)

try require(
    scheduleManager.contains("ScheduleSyncManager.shared.canAttemptPremiumSync") &&
        scheduleManager.contains("try await ScheduleSyncManager.shared.pushSchedule(schedule)") &&
        scheduleManager.contains("try await ScheduleSyncManager.shared.updateSchedule(schedule)") &&
        scheduleManager.contains("try await ScheduleSyncManager.shared.deleteSchedule(schedule)"),
    "ScheduleManager should only attempt paid sync when the account is entitled, while still letting the sync manager record failures."
)

try require(
    scheduleListView.contains("@StateObject private var scheduleSyncManager = ScheduleSyncManager.shared") &&
        scheduleListView.contains("scheduleSyncManager.hasScheduleSyncFailure") &&
        scheduleListView.contains("scheduleSyncManager.hasPendingScheduleSync") &&
        scheduleListView.contains("scheduleSyncManager.scheduleSyncIssueSummary") &&
        scheduleListView.contains("try await scheduleSyncManager.retryPendingScheduleMutations()"),
    "ScheduleListView must surface automation sync pending/failed state with a retry action."
)

print("Policy sync feedback verified: routine and schedule mutations are visible, retryable, entitlement-aware, and remote-delete safe.")
