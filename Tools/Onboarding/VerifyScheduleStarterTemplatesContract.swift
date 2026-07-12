import Foundation

enum ScheduleStarterTemplatesVerificationError: Error, CustomStringConvertible {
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
        throw ScheduleStarterTemplatesVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleStarterTemplatesVerificationError.missingContract(message)
    }
}

func run() throws {
    let focusSchedule = try source("ReFocus/Core/Models/FocusSchedule.swift")
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        focusSchedule.contains("struct ScheduleStarterTemplate: Identifiable, Hashable") &&
            focusSchedule.contains("static let starterTemplates: [ScheduleStarterTemplate]") &&
            focusSchedule.contains("Work hours") &&
            focusSchedule.contains("Afternoon") &&
            focusSchedule.contains("Evening") &&
            focusSchedule.contains("Weekend study") &&
            focusSchedule.contains("youtube.com") &&
            focusSchedule.contains("amazon.com") &&
            focusSchedule.contains("netflix.com"),
        "FocusSchedule must define outcome-named recurring automation starter templates with real synced website domains."
    )

    try require(
        focusSchedule.contains("func makeSchedule() -> FocusSchedule") &&
            focusSchedule.contains("days: Set(days)") &&
            focusSchedule.contains("isEnabled: true") &&
            focusSchedule.contains("isStrictMode: isStrictMode") &&
            focusSchedule.contains("themeGradient: themeGradient") &&
            focusSchedule.contains("websiteDomains: websiteDomains"),
        "Schedule starter templates must convert into real enabled FocusSchedule values with recurrence, strictness, theme, and website policy."
    )

    try require(
        focusSchedule.contains("var timeRangeLabel: String") &&
            focusSchedule.contains("var daysLabel: String") &&
            focusSchedule.contains("var domainPreview: String"),
        "Schedule starter templates need compact labels for scan-friendly cards."
    )

    try require(
        scheduleListView.contains("@State private var recentlyAppliedScheduleTemplate: ScheduleStarterTemplate?") &&
            scheduleListView.contains("@State private var recentlyAppliedScheduleId: UUID?"),
        "ScheduleListView must track the just-created schedule template so automation setup has a handoff state."
    )

    try require(
        scheduleListView.contains("private var scheduleStarterTemplatesSection: some View") &&
            scheduleListView.contains("Text(\"Suggested\")") &&
            scheduleListView.contains("ForEach(ScheduleStarterTemplate.starterTemplates)") &&
            scheduleListView.contains("scheduleTemplateCard("),
        "ScheduleListView must expose a compact recurring automation suggestion list before the rules list."
    )

    try require(
            !scheduleListView.contains("SCHEDULE STARTER TEMPLATES") &&
            !scheduleListView.contains("Recurring protection rules") &&
            !scheduleListView.contains("Text(\"Tune\")") &&
            !scheduleListView.contains("Text(\"Use\")") &&
            !scheduleListView.contains("Label(template.domainPreview") &&
            !scheduleListView.contains("template.isStrictMode ? \"Strict\""),
        "Schedule starter suggestions must stay plain: no all-caps template label, no technical header copy, no vague Use action, no visible domain previews, and no strict/flexible badges in the first picker."
    )

    try require(
        scheduleListView.contains("Text(\"Add\")"),
        "Schedule starter suggestions must use Add because the action creates a schedule."
    )

    try require(
        scheduleListView.contains("private func applyScheduleTemplate(_ template: ScheduleStarterTemplate)") &&
            scheduleListView.contains("scheduleManager.addSchedule(schedule)") &&
            scheduleListView.contains("recentlyAppliedScheduleTemplate = template") &&
            scheduleListView.contains("recentlyAppliedScheduleId = schedule.id"),
        "Applying a schedule template must create a real synced schedule and preserve the handoff target."
    )

    try require(
        scheduleListView.contains("private var scheduleTemplateAppliedHandoffCard: some View") &&
            scheduleListView.contains("Schedule added") &&
            scheduleListView.contains("private func schedulePrimaryActionTitle(for schedule: FocusSchedule?) -> String") &&
            scheduleListView.contains("return \"Start Now\"") &&
            scheduleListView.contains("Edit Schedule") &&
            scheduleListView.contains("startAppliedScheduleNow()") &&
            scheduleListView.contains("editAppliedScheduleTemplate()"),
        "Schedule template application must end with a state-derived primary action and Edit Schedule handoff."
    )

    try require(
        scheduleListView.contains("guard canRunScheduleNow(schedule) else") &&
            scheduleListView.contains("openSchedulePlatformSetup(for: schedule)") &&
            scheduleListView.contains("scheduleManager.startScheduleNow(schedule)") &&
            scheduleListView.contains("schedule.id == recentlyAppliedScheduleId"),
        "Start Now must activate the exact schedule created by the applied template only after platform setup is ready."
    )

    try require(
        scheduleManager.contains("private var manualScheduleEndDate: Date?") &&
            scheduleManager.contains("let manualDuration = TimeInterval(durationMinutes * 60)") &&
            scheduleManager.contains("startManualSchedule(schedule, duration: manualDuration)") &&
            scheduleManager.contains("private func startManualSchedule(_ schedule: FocusSchedule, duration: TimeInterval)") &&
            scheduleManager.contains("manualScheduleEndDate = Date().addingTimeInterval(duration)") &&
            scheduleManager.contains("manualScheduleEndDate?.timeIntervalSinceNow") &&
            scheduleManager.contains("manualScheduleEndDate = nil"),
        "ScheduleManager.startScheduleNow must preserve manual template starts through a shared duration-bound helper instead of dropping them on the next schedule poll."
    )

    try require(
        mobbinReferences.contains("Schedule Starter Templates") &&
            mobbinReferences.contains("Schedule First Viewport Simplicity") &&
            mobbinReferences.contains("automation templates") &&
            mobbinReferences.contains("recurring plan presets") &&
            mobbinReferences.contains("compact scheduled rows"),
        "Mobbin references must record the schedule starter-template benchmark pass."
    )

    try require(
        designQA.contains("Schedule Starter Templates") &&
            designQA.contains("Schedule First Viewport Simplicity") &&
            designQA.contains("recurring automation") &&
            designQA.contains("Schedule Platform Setup Gate") &&
            designQA.contains("Suggested"),
        "Design QA must record the schedule starter-template interaction decision."
    )

    try require(
        developmentStatus.contains("Schedule Starter Templates") &&
            developmentStatus.contains("Schedule First Viewport Simplicity") &&
            developmentStatus.contains("Suggested") &&
            developmentStatus.contains("VerifyScheduleStarterTemplatesContract.swift"),
        "Development status must record the schedule starter-template feature and verifier."
    )

    print("Schedule starter templates verified: recurring automation templates create real synced schedules and hand off to start or edit.")
}

do {
    try run()
} catch {
    let message = "Schedule starter templates verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
