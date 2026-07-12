import Foundation

enum ScheduleFirstViewportSimplicityVerificationError: Error, CustomStringConvertible {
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
        throw ScheduleFirstViewportSimplicityVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleFirstViewportSimplicityVerificationError.missingContract(message)
    }
}

func run() throws {
    let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let focusSchedule = try source("ReFocus/Core/Models/FocusSchedule.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let screenshotPath = "scratch/qa/schedule-first-viewport-simplicity-20260617/ios-schedules-final.png"

    try require(
        scheduleListView.contains("Text(\"Run blocks automatically\")") &&
            scheduleListView.contains("Text(\"Suggested\")") &&
            scheduleListView.contains("Text(automationOverviewTitle)") &&
            scheduleListView.contains("No schedule yet") &&
            scheduleListView.contains("Pick one below or add your own.") &&
            scheduleListView.contains("Text(\"Add\")") &&
            scheduleListView.contains(".fill(DesignSystem.Colors.brand)") &&
            !scheduleListView.contains(".preferredColorScheme(.dark)"),
        "Schedules must open in the paper brand with plain routine language, compact suggestions, and one visible Add action per row."
    )

    try require(
        !scheduleListView.contains("Recurring protection rules") &&
            !scheduleListView.contains("SCHEDULE STARTER TEMPLATES") &&
            !scheduleListView.contains("AUTOMATION RULES") &&
            !scheduleListView.contains("No custom automations yet") &&
            !scheduleListView.contains("Text(\"Tune\")") &&
            !scheduleListView.contains("Label(template.domainPreview") &&
            !scheduleListView.contains("template.isStrictMode ? \"Strict\"") &&
            !scheduleListView.contains("Image(systemName: \"brain.head.profile\")"),
        "The Schedules first viewport must not expose technical labels, domain previews, strict/flexible template badges, or the old smart-scheduling brain header button."
    )

    try require(
        focusSchedule.contains("title: \"Work hours\"") &&
            focusSchedule.contains("title: \"Afternoon\"") &&
            focusSchedule.contains("title: \"Evening\"") &&
            focusSchedule.contains("title: \"Weekend study\"") &&
            !focusSchedule.contains("title: \"Workday Deep Work\"") &&
            !focusSchedule.contains("title: \"Afternoon Admin Guard\"") &&
            !focusSchedule.contains("title: \"Evening Shutdown\"") &&
            !focusSchedule.contains("title: \"Weekend Study Block\""),
        "Starter schedule names must be friendly routine names instead of heavy internal template names."
    )

    try require(
        mobbinReferences.contains("Schedule First Viewport Simplicity") &&
            mobbinReferences.contains("https://mobbin.com/screens/15dc1f6e-1475-401f-abcc-05a2e2ef6a25") &&
            mobbinReferences.contains("https://mobbin.com/screens/31743da0-6645-424b-9bbd-60c58dd78a8d") &&
            mobbinReferences.contains("https://mobbin.com/screens/7dc95465-556d-40e0-95e3-4bb3fa98ce0d") &&
            mobbinReferences.contains("compact scheduled rows"),
        "Mobbin references must record the Opal schedule reference pass and the compact-row decision."
    )

    try require(
        designQA.contains("Schedule First Viewport Simplicity") &&
            designQA.contains("ios-schedules.png") &&
            designQA.contains("ios-schedules-final.png") &&
            designQA.contains("Suggested") &&
            designQA.contains("no visible domain previews"),
        "Design QA must record the before/after schedule audit and the first-viewport simplification decision."
    )

    try require(
        developmentStatus.contains("Schedule First Viewport Simplicity") &&
            developmentStatus.contains("Run blocks automatically") &&
            developmentStatus.contains("Suggested") &&
            developmentStatus.contains("VerifyScheduleFirstViewportSimplicityContract.swift"),
        "Development status must record the Schedule First Viewport Simplicity slice and verifier."
    )

    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Final iOS Schedules screenshot must exist at \(screenshotPath)."
    )

    print("Schedule first viewport simplicity verified: Schedules opens as compact routine setup, not a technical template catalog.")
}

do {
    try run()
} catch {
    let message = "Schedule first viewport simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
