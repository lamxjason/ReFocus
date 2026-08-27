import Foundation

enum SchedulePlatformSetupGateError: Error, CustomStringConvertible {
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
        throw SchedulePlatformSetupGateError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SchedulePlatformSetupGateError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SchedulePlatformSetupGateError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw SchedulePlatformSetupGateError.missingContract("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second),
          firstRange.lowerBound < secondRange.lowerBound else {
        throw SchedulePlatformSetupGateError.missingContract(message)
    }
}

do {
    let schedules = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        schedules.contains("return scheduleManager.schedules.isEmpty ? \"No schedule yet\" : \"Set for later\"") &&
            schedules.contains("return \"\\(enabledCount) \\(enabledCount == 1 ? \"schedule\" : \"schedules\") set\"") &&
            !schedules.contains("Ready for later") &&
            !schedules.contains("schedules\") ready") &&
            schedules.contains("Schedules are saved on this account.") &&
            schedules.contains("Saved sites on \\(schedulePairedDeviceTitle).") &&
            !schedules.contains("Schedules are ready on this account.") &&
            !schedules.contains("Saved sites are ready on \\(schedulePairedDeviceTitle)."),
        "Schedule overview must describe automations as set, not runtime-ready."
    )

    try require(
        schedules.contains("private func schedulePrimaryActionTitle(for schedule: FocusSchedule?) -> String") &&
            schedules.contains("return \"Turn on Screen Time\"") &&
            schedules.contains("return \"Turn on Safari\"") &&
            schedules.contains("return \"Turn on Mac\"") &&
            schedules.contains("return \"Start Now\"") &&
            schedules.contains("Label(schedulePrimaryActionTitle(for: recentlyAppliedSchedule), systemImage: schedulePrimaryActionIcon(for: recentlyAppliedSchedule))"),
        "Schedule handoff primary action must be state-derived and name setup before Start Now."
    )

    try require(
        schedules.contains("private func scheduleNeedsScreenTimeSetup(_ schedule: FocusSchedule) -> Bool") &&
            schedules.contains("private func scheduleNeedsSafariSetup(_ schedule: FocusSchedule) -> Bool") &&
            schedules.contains("private func scheduleNeedsMacWebsiteSetup(_ schedule: FocusSchedule) -> Bool") &&
            schedules.contains("private func scheduleHasPlatformSetupIssue(_ schedule: FocusSchedule) -> Bool") &&
            schedules.contains("private func canRunScheduleNow(_ schedule: FocusSchedule?) -> Bool"),
        "Schedule setup gate must model platform readiness from actual schedule targets."
    )

    let startNow = try section(schedules, from: "private func runScheduleProofTest(_ schedule: FocusSchedule)", to: "private func canRunScheduleNow(_ schedule: FocusSchedule?)")
    try requireOrder(
        startNow,
        "guard canRunScheduleNow(schedule) else",
        "scheduleManager.startScheduleProofTest(schedule)",
        "Template Start Now must gate setup before a proof-test activation. Leftover unused startScheduleNow stays deleted."
    )
    try require(
        startNow.contains("openSchedulePlatformSetup(for: schedule)") &&
            startNow.contains("return"),
        "Template Start Now setup branch must route to platform setup and stop."
    )

    let proofTest = try section(schedules, from: "private func runScheduleProofTest(_ schedule: FocusSchedule)", to: "private var scheduleProofReceiptText")
    try requireOrder(
        proofTest,
        "guard canRunScheduleNow(schedule) else",
        "scheduleManager.startScheduleProofTest(schedule)",
        "Schedule proof test must gate setup before starting a proof run."
    )

    let buttons = try section(schedules, from: "private func scheduleHandoffButtons(scheduleColor: Color)", to: "private func scheduleChecklistRow")
    try require(
        buttons.contains("if let schedule = recentlyAppliedSchedule, canRunScheduleNow(schedule)") &&
            buttons.contains("Label(\"Run 60s Test\""),
        "Run 60s Test must only appear in the template handoff once setup is ready."
    )

    try require(
        schedules.contains("private func schedulePlatformReadinessItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem") &&
            schedules.contains("title = \"Safari\"") &&
            schedules.contains("Turn on Safari before this schedule can block saved sites.") &&
            schedules.contains("title = \"Screen Time\"") &&
            schedules.contains("Authorize Screen Time before this schedule can block apps.") &&
            schedules.contains("title: \"Mac\"") &&
            schedules.contains("Turn on Mac to block saved sites."),
        "Schedule checklist must show target-specific setup instead of one generic readiness row."
    )

    try require(
        schedules.contains("contentBlocker.checkBlockerStatus()") &&
            schedules.contains("blockEnforcementManager.checkScreenTimeAuthorization()") &&
            schedules.contains("Task { await networkManager.loadFilterConfiguration() }"),
        "Schedule view must refresh platform readiness when opened."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Schedule Platform Setup Gate"),
            "Ledgers must record the Schedule Platform Setup Gate pass."
        )
    }

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/5dae6b78-7ae1-4a1a-8304-67f568f32047") &&
            mobbinReferences.contains("https://mobbin.com/screens/6835ee48-e7ef-41e4-9439-e6767d1fca99") &&
            mobbinReferences.contains("https://mobbin.com/screens/7bb03847-6fae-4393-bedb-bf4bae02d640"),
        "Mobbin references must cite inspected Opal schedule/setup screens for this gate."
    )

    print("Schedule platform setup gate verified: schedules say set, not ready, and Start Now / Run 60s Test cannot bypass Safari, Screen Time, or this-Mac setup.")
} catch {
    print("Schedule platform setup gate verification failed: \(error)")
    exit(1)
}
