import Foundation

enum ScheduleEnforcementContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)
    case forbiddenPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected schedule enforcement contract: \(message)"
        case .forbiddenPattern(let message):
            return "Forbidden schedule enforcement pattern found: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ScheduleEnforcementContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw ScheduleEnforcementContractError.missingPattern(message)
    }
}

func reject(_ condition: Bool, _ message: String) throws {
    if condition {
        throw ScheduleEnforcementContractError.forbiddenPattern(message)
    }
}

func body(of marker: String, in source: String) -> String {
    guard let markerRange = source.range(of: marker),
          let openingBrace = source[markerRange.upperBound...].firstIndex(of: "{") else {
        return ""
    }

    var depth = 0
    var bodyStart: String.Index?
    var index = openingBrace

    while index < source.endIndex {
        let character = source[index]
        if character == "{" {
            depth += 1
            if depth == 1 {
                bodyStart = source.index(after: index)
            }
        } else if character == "}" {
            depth -= 1
            if depth == 0, let bodyStart {
                return String(source[bodyStart..<index])
            }
        }

        index = source.index(after: index)
    }

    return ""
}

func run() throws {
    let app = try contents(of: "ReFocus/App/ReFocusApp.swift")
    try require(
        app.contains("@StateObject private var scheduleManager = ScheduleManager.shared"),
        "ReFocusApp must initialize ScheduleManager at launch so schedule checks run before the user opens a schedule screen."
    )
    try require(
        app.contains("scheduleManager.configure(with: blockEnforcementManager)"),
        "ReFocusApp must wire ScheduleManager to BlockEnforcementManager at startup."
    )

    let scheduleManager = try contents(of: "ReFocus/Core/Managers/ScheduleManager.swift")
    let configureBody = body(of: "func configure(with enforcementManager: BlockEnforcementManager)", in: scheduleManager)
    try require(
        configureBody.contains("checkActiveSchedule()"),
        "ScheduleManager.configure must activate enforcement immediately when the app launches inside an active schedule window."
    )

    let checkBody = body(of: "private func checkActiveScheduleAndWait()", in: scheduleManager)
    try require(
        checkBody.contains("activateSchedulesIfReady(foundActiveSchedules)") &&
        checkBody.contains("deactivateSchedule()"),
        "ScheduleManager.checkActiveSchedule must use schedule-specific activate/deactivate enforcement methods."
    )
    try reject(
        checkBody.contains("startEnforcement()") || checkBody.contains("stopEnforcement()"),
        "ScheduleManager.checkActiveSchedule must not use generic start/stop enforcement for schedule windows."
    )

    try reject(
        scheduleManager.contains("func endScheduleEarly()"),
        "Leftover unused endScheduleEarly() stays deleted. Live schedule windows stay on checkActiveSchedule activate/deactivate."
    )
    try reject(
        scheduleManager.contains("func resumeSchedule()") ||
        scheduleManager.contains("func startBreak(") ||
        scheduleManager.contains("func endBreak()") ||
        scheduleManager.contains("func cancelBreak()") ||
        scheduleManager.contains("func clearEndedSchedule()") ||
        scheduleManager.contains("endedSchedule") ||
        scheduleManager.contains("isScheduleSkipped") ||
        scheduleManager.contains("isOnBreak"),
        "Leftover unused ScheduleEndedView / resumeSchedule / skip helpers / break helpers stay deleted."
    )
    try require(
        scheduleManager.contains("func mayEndOrDelete"),
        "Live Schedule delete stays mayEndOrDelete."
    )

    let design = try contents(of: "DESIGN.md")
    try require(
        design.contains("Leftover unused `endScheduleEarly()` stays deleted"),
        "DESIGN.md must lock leftover unused endScheduleEarly() stays deleted."
    )
    try require(
        design.contains("Leftover unused `ScheduleEndedView` / `resumeSchedule` / skip helpers / break helpers stay deleted"),
        "DESIGN.md must lock leftover unused ScheduleEndedView / resume / skip / break helpers stay deleted."
    )

    try require(
        !scheduleManager.contains("func startScheduleNow("),
        "Leftover unused startScheduleNow stays deleted."
    )
    let startNowBody = body(of: "func startScheduleProofTest", in: scheduleManager)
    try require(
        startNowBody.contains("startManualSchedule(schedule, duration: Self.scheduleProofTestDuration)"),
        "Proof-test start must use the shared manual schedule activation helper. Leftover unused startScheduleNow stays deleted."
    )

    let manualStartBody = body(of: "private func startManualSchedule", in: scheduleManager)
    try require(
        manualStartBody.contains("activateSchedulesIfReady([schedule])"),
        "Manual schedule activation must apply that schedule's own policy."
    )

    let enforcement = try contents(of: "ReFocus/Core/Managers/BlockEnforcementManager.swift")
    try reject(
        enforcement.contains("func activateSchedule(_ schedule: FocusSchedule)"),
        "Leftover unused activateSchedule stays deleted. Live schedule start stays activateSchedules."
    )
    try require(
        enforcement.contains("func activateSchedules(_ schedules: [FocusSchedule])") &&
        enforcement.contains("func deactivateSchedule()"),
        "BlockEnforcementManager must expose schedule-specific enforcement methods."
    )
    try require(
        design.contains("Leftover unused `activateSchedule` stays deleted"),
        "DESIGN.md must lock leftover unused activateSchedule stays deleted."
    )
    try require(
        enforcement.contains("activeScheduleWebsiteDomains") &&
        enforcement.contains("isScheduleContextActive") &&
        enforcement.contains("isScheduleContextActive"),
        "BlockEnforcementManager must track active schedule context and schedule website domains."
    )

    let activeDomainsBody = body(of: "private var activeWebsiteDomains", in: enforcement)
    try require(
        activeDomainsBody.contains("websiteSyncManager.domains") &&
        activeDomainsBody.contains("activeScheduleWebsiteDomains"),
        "Website enforcement must include both global synced domains and active schedule-specific domains."
    )

    let hasContextBody = body(of: "var hasActiveBlockingContext", in: enforcement)
    try require(
        hasContextBody.contains("isScheduleContextActive"),
        "Schedule context must participate in the shared active-blocking stop guard."
    )

    let scheduler = try contents(of: "ReFocus/Core/Managers/DeviceActivityScheduler.swift")
    try require(
        scheduler.contains("private func activityNames(for schedule: FocusSchedule)") &&
        scheduler.contains("weekday.rawValue"),
        "DeviceActivityScheduler must create weekday-specific activity names so selected schedule days are enforceable in the background."
    )
    try require(
        scheduler.contains("startComponents.weekday = weekday.rawValue") &&
        scheduler.contains("endComponents.weekday = weekday.rawValue"),
        "DeviceActivityScheduler must encode each selected weekday into DeviceActivitySchedule DateComponents."
    )
    try require(
        scheduler.contains("saveScheduleData(schedule, activityName: activityName.rawValue, weekday: weekday)") &&
        scheduler.contains("allSchedules[activityName] = sharedData"),
        "DeviceActivityScheduler must save one App Group payload per weekday activity name for the monitor extension."
    )
    try require(
        scheduler.contains("registeredSchedules.filter") &&
        scheduler.contains("hasPrefix(scheduleId.uuidString)"),
        "DeviceActivityScheduler.unregisterSchedule must clear every weekday-specific monitor for a schedule ID."
    )

    let monitor = try contents(of: "ReFocusDeviceMonitor/ScheduleMonitor.swift")
    try reject(
        monitor.contains("func weekdayLogSuffix"),
        "Leftover unused weekdayLogSuffix stays deleted. Live Device Monitor schedule apply stays."
    )
    try require(
        monitor.contains("func applyScheduleUnion") &&
        monitor.contains("func applyRegretUnion") &&
        monitor.contains("ActiveBlockingWindowMatcher.contains") &&
        monitor.contains("ScheduleWebsiteBackgroundPlanner") &&
        monitor.contains("func writeCompiledSafariRules"),
        "Live Device Monitor schedule apply stays. ScheduleMonitor must keep applyScheduleUnion / applyRegretUnion, window matching, and website planners."
    )
    try require(
        design.contains("Leftover unused `weekdayLogSuffix` stays deleted") &&
        design.contains("Live Device Monitor schedule apply stays"),
        "DESIGN.md must lock leftover unused weekdayLogSuffix stays deleted. Live Device Monitor schedule apply stays."
    )

    print("Schedule enforcement contract verified: schedules are app-start wired, policy-specific, and stop safely.")
}

do {
    try run()
} catch {
    let message = "Schedule enforcement contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
