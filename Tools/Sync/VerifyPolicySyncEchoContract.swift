import Foundation

enum PolicySyncEchoVerificationError: Error, CustomStringConvertible {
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
        throw PolicySyncEchoVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PolicySyncEchoVerificationError.missingContract(message)
    }
}

let focusModeManager = try source("ReFocus/Core/Managers/FocusModeManager.swift")
let focusModeSyncManager = try source("ReFocus/Core/Managers/FocusModeSyncManager.swift")
let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
let scheduleSyncManager = try source("ReFocus/Core/Managers/ScheduleSyncManager.swift")

try require(
    focusModeManager.contains("func addMode(_ mode: FocusMode, syncToServer: Bool = true)") &&
        focusModeManager.contains("func updateMode(_ mode: FocusMode, syncToServer: Bool = true)") &&
        focusModeManager.contains("func deleteMode(_ mode: FocusMode, syncToServer: Bool = true)"),
    "FocusModeManager must let sync callers apply local changes without echoing them back to Supabase."
)

try require(
    focusModeManager.contains("func upsertModeFromSync(_ mode: FocusMode)") &&
        focusModeManager.contains("func deleteModeFromSync(id: UUID)"),
    "FocusModeManager must expose explicit sync-only apply/delete methods for realtime records."
)

try require(
    focusModeSyncManager.contains("modeManager.upsertModeFromSync(updatedMode)") &&
        focusModeSyncManager.contains("modeManager.deleteModeFromSync(id: id)") &&
        !focusModeSyncManager.contains("modeManager.addMode(record.toFocusMode())") &&
        !focusModeSyncManager.contains("modeManager.updateMode(updatedMode)") &&
        !focusModeSyncManager.contains("modeManager.deleteMode(mode)"),
    "FocusModeSyncManager must not call public user-write methods while merging remote changes."
)

try require(
    scheduleManager.contains("func addSchedule(_ schedule: FocusSchedule, syncToServer: Bool = true)") &&
        scheduleManager.contains("func updateSchedule(_ schedule: FocusSchedule, syncToServer: Bool = true)") &&
        scheduleManager.contains("func deleteSchedule(id: UUID, syncToServer: Bool = true)"),
    "ScheduleManager must let sync callers apply local changes without echoing them back to Supabase."
)

try require(
    scheduleManager.contains("func upsertScheduleFromSync(_ schedule: FocusSchedule)") &&
        scheduleManager.contains("func deleteScheduleFromSync(id: UUID)"),
    "ScheduleManager must expose explicit sync-only apply/delete methods for realtime records."
)

try require(
    scheduleManager.contains("ScheduleSyncManager.shared.canAttemptPremiumSync") &&
        scheduleManager.contains("let toggledSchedule = schedules[index]") &&
        scheduleManager.contains("try await ScheduleSyncManager.shared.updateSchedule(toggledSchedule)") &&
        !scheduleManager.contains("try? await ScheduleSyncManager.shared.updateSchedule(schedules[index])"),
    "ScheduleManager.toggleSchedule must sync enable/disable changes through the tracked premium sync path."
)

try require(
    scheduleSyncManager.contains("scheduleManager.upsertScheduleFromSync(updatedSchedule)") &&
        scheduleSyncManager.contains("scheduleManager.deleteScheduleFromSync(id: id)") &&
        !scheduleSyncManager.contains("scheduleManager.addSchedule(record.toFocusSchedule())") &&
        !scheduleSyncManager.contains("scheduleManager.updateSchedule(updatedSchedule)") &&
        !scheduleSyncManager.contains("scheduleManager.deleteSchedule(id: id)"),
    "ScheduleSyncManager must not call public user-write methods while merging remote changes."
)

print("Policy sync echo contract verified: remote focus modes/schedules apply locally without Supabase echo, and schedule toggles sync across devices.")
