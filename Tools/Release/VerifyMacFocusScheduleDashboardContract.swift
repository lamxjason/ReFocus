import Foundation

enum MacFocusScheduleDashboardContractError: Error, CustomStringConvertible {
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
        throw MacFocusScheduleDashboardContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw MacFocusScheduleDashboardContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw MacFocusScheduleDashboardContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func markdownSection(_ source: String, header: String) throws -> String {
    guard let start = source.range(of: header) else {
        throw MacFocusScheduleDashboardContractError.missingContract("Missing markdown section: \(header)")
    }

    let remaining = source[start.upperBound..<source.endIndex]
    if let next = remaining.range(of: "\n## ") {
        return String(source[start.lowerBound..<next.lowerBound])
    }

    return String(source[start.lowerBound..<source.endIndex])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusScheduleDashboardContractError.missingContract(message)
    }
}

func occurrenceCount(_ haystack: String, _ needle: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

func run() throws {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macContent = try source("ReFocus/App/ContentView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let macAccentColor = try section(macContent, from: "private var accentColor: Color", to: "var body: some View")
    let modeColor = try section(macFocus, from: "private var modeColor: Color", to: "private var currentRemainingTime: TimeInterval")
    let scheduleSheetAccent = try section(scheduleList, from: "private var pageAccentColor: Color", to: "var body: some View")
    let scheduleAutomationRow = try section(scheduleList, from: "struct ScheduleAutomationRow: View", to: "// MARK: - FocusSessionView-matched hero glass")
    try require(
        !focusSession.contains("struct SchedulePillView: View"),
        "iOS Focus must not remount leftover schedule pills; Schedule is its own list."
    )
    let referenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-14: Mac Focus Schedule Dashboard")

    try require(
        !macFocus.contains("_legacySchedule") &&
            !macFocus.contains("Legacy schedule") &&
            !macFocus.contains("private var scheduleBlockingPreview: some View") &&
            !macFocus.contains("private var scheduleActionButtons: some View") &&
            !macFocus.contains("private var scheduleSelector: some View") &&
            !macFocus.contains("private var schedulePlanPanel: some View"),
        "Mac Focus Schedule must not remount leftover unused schedule dashboard chrome."
    )

    try require(
        macFocus.contains("FocusIdleView(") &&
            macFocus.contains("showingScheduleList = true") &&
            !macFocus.contains("private var macHeroPanel: some View") &&
            !macFocus.contains("private var viewModeToggle: some View") &&
            !macFocus.contains("showingEndScheduleDelay") &&
            !macFocus.contains(".sheet(isPresented: $showingEndScheduleDelay)") &&
            macFocus.contains("showingEndDelay") &&
            macFocus.contains(".sheet(isPresented: $showingScheduleList)") &&
            !macFocus.contains("struct ScheduleEndedView") &&
            !macFocus.contains("scheduleManager.endedSchedule") &&
            !macFocus.contains("scheduleManager.resumeSchedule") &&
            !macFocus.contains("scheduleManager.startBreak"),
        "Mac Schedule must stay a sheet from the live idle instrument, not leftover unused Now/Schedule chrome. Leftover unused end-schedule delay sheet stays deleted. Leftover unused ScheduleEndedView stays deleted. Live leave-early stays."
    )

    try require(
        macFocus.contains(".tint(DesignSystem.Colors.accent)") &&
            macAccentColor.contains("DesignSystem.Colors.accent") &&
            !macAccentColor.contains("primaryColor") &&
            macContent.contains("case apps = \"Mac Apps\"") &&
            macContent.contains("case websites = \"Websites\"") &&
            modeColor.contains("DesignSystem.Colors.brand") &&
            !modeColor.contains("isOnBreak") &&
            !modeColor.contains("selected.primaryColor") &&
            !macFocus.contains("private var scheduleAccentColor: Color") &&
            !macFocus.contains("private var currentProgress: Double") &&
            !macFocus.contains("struct SchedulePillMac") &&
            !macFocus.contains("struct ScheduleEndedView") &&
            !macFocus.contains("schedule.primaryColor") &&
            !macFocus.contains("schedule.gradient") &&
            !macFocus.contains("activeSchedule.primaryColor") &&
            !macFocus.contains("skipped.primaryColor") &&
            !macFocus.contains("nextSchedule.primaryColor") &&
            !macFocus.contains("breakSchedule.gradient") &&
            !focusSession.contains("activeSchedule.primaryColor") &&
            !focusSession.contains("nextSchedule.primaryColor") &&
            scheduleSheetAccent.contains("DesignSystem.Colors.accent") &&
            !scheduleSheetAccent.contains("primaryColor") &&
            !scheduleList.contains("pageGradient") &&
            !scheduleList.contains("schedule.primaryColor") &&
            !scheduleList.contains("template.themeGradient.primaryColor") &&
            !scheduleList.contains("private func scheduleTemplateCard") &&
            scheduleAutomationRow.contains("DesignSystem.Colors.backgroundCardHover") &&
            !focusSession.contains("scheduleClockOverlay") &&
            !focusSession.contains("schedulesForToday") &&
            !focusSession.contains("hourToAngle") &&
            !focusSession.contains("timeToAngle") &&
            !focusSession.contains("private var scheduleRingDisplay") &&
            !focusSession.contains("schedule.primaryColor"),
        "Mac Schedule brand color contract failed: schedule/user colors must not repaint chrome, selected pills, progress, or primary actions."
    )

    try require(
        macFocus.contains("FocusIdleView(") &&
            !macFocus.contains("private var blockTogetherCard: some View") &&
            !macFocus.contains("private var blockTogetherStatusStrip: some View") &&
            macFocus.contains("FocusStartRoutePlanner.startTitle(for: macStartRoute)"),
        "Mac Focus start must stay on the live idle instrument and must not remount leftover together-card chrome."
    )

    try require(
        referenceSection.contains("[Opal scheduled sessions](https://mobbin.com/screens/18e5df6b-df00-47c2-a36a-1e31b98f88ba)") &&
            referenceSection.contains("[Todoist compact schedule rows](https://mobbin.com/screens/8643e852-4778-4536-9378-a5f4e0997f16)") &&
            referenceSection.contains("[Google Calendar compact schedule list](https://mobbin.com/screens/ce0f4482-6d5d-44b6-a59c-6547a5dc0448)") &&
            referenceSection.contains("[WhatsApp Web sidebar](https://mobbin.com/screens/7c4d83e7-c21d-4d65-a691-46ebeabb2614)") &&
            referenceSection.contains("[Opal focus session](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)") &&
            referenceSection.contains("[Perplexity account settings](https://mobbin.com/screens/98a75967-62cf-435d-8516-0f6181198f8e)") &&
            referenceSection.contains("[WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)") &&
            referenceSection.contains("[Opal blocking setup](https://mobbin.com/screens/22aafe8d-933d-4dd8-b50d-f47a80d7514a)") &&
            referenceSection.contains("one Schedule hero and one Manage row") &&
            referenceSection.contains("one recurring focus block") &&
            referenceSection.contains("Stable app chrome beats per-schedule theme colors") &&
            referenceSection.contains("Websites sync; app picks are local to each device"),
        "Mobbin references must record the Opal, Todoist, Google Calendar, WhatsApp, Opal focus/blocking, and desktop settings screens used for the Mac Schedule correction."
    )

    try require(
        designQA.contains("Mac Focus Schedule Dashboard") &&
            designQA.contains("/tmp/refocus-macos-focus-schedule-dashboard.png") &&
            designQA.contains("/tmp/refocus-brand-system-mac-window.png") &&
            designQA.contains("Stable app chrome beats per-schedule theme colors") &&
            designQA.contains("compact active status capsule") &&
            designQA.contains("one Schedule hero") &&
            designQA.contains("Websites are shared while app picks stay on each device") &&
            designQA.contains("VerifyMacFocusScheduleDashboardContract.swift"),
        "Design QA must record the Mac Focus Schedule dashboard screenshot and verifier."
    )

    try require(
            developmentStatus.contains("Mac Focus Schedule Dashboard") &&
            developmentStatus.contains("VerifyMacFocusScheduleDashboardContract.swift") &&
            developmentStatus.contains("removed duplicated management and legacy preview code") &&
            developmentStatus.contains("one Schedule hero") &&
            developmentStatus.contains("compact active status capsule"),
        "Development status must record the Mac Focus Schedule dashboard correction."
    )

    print("Mac Focus Schedule dashboard verified: no legacy duplicates, Schedule-specific hero state, one selected schedule row, stable brand color contract, Mobbin references, and screenshot evidence are guarded.")
}

do {
    try run()
} catch {
    let message = "Mac Focus Schedule dashboard verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
