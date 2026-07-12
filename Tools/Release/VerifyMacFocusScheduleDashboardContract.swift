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
    let macDashboardColumns = try section(macFocus, from: "private var macDashboardColumns: some View", to: "private var macFocusHeader: some View")
    let blockTogetherStatusStrip = try section(macFocus, from: "private var blockTogetherStatusStrip: some View", to: "private func blockTogetherCompactRow")
    let blockTogetherCard = try section(macFocus, from: "private var blockTogetherCard: some View", to: "private func blockTogetherStep")
    let blockTogetherAction = try section(macFocus, from: "private var blockTogetherPrimaryActionTitle: String", to: "private func openProtectionDiagnostics")
    let heroPanel = try section(macFocus, from: "private var macHeroPanel: some View", to: "private var macHeroTitleRow: some View")
    let progressBar = try section(macFocus, from: "private var macProgressBar: some View", to: "private var macMetricStrip: some View")
    let heroAction = try section(macFocus, from: "private var macHeroAction: some View", to: "private var focusedTimeForEmergencyExit")
    let scheduleBelowRingContent = try section(macFocus, from: "private var scheduleBelowRingContent: some View", to: "private var schedulePlanPanel: some View")
    let schedulePanel = try section(macFocus, from: "private var schedulePlanPanel: some View", to: "private var schedulePlanSubtitle: String")
    let scheduleActions = try section(macFocus, from: "private var scheduleActionButtons: some View", to: "private func schedulePrimaryButtonLabel")
    let scheduleButtonLabel = try section(macFocus, from: "private func schedulePrimaryButtonLabel", to: "private var selectedSchedule: FocusSchedule?")
    let modeColor = try section(macFocus, from: "private var modeColor: Color", to: "private var scheduleAccentColor: Color")
    let scheduleAccentColor = try section(macFocus, from: "private var scheduleAccentColor: Color", to: "private var currentProgress: Double")
    let scheduleEndedView = try section(macFocus, from: "struct ScheduleEndedView: View", to: "// MARK: - Combined Blocking Editor Sheet")
    let scheduleSheetAccent = try section(scheduleList, from: "private var pageAccentColor: Color", to: "var body: some View")
    let scheduleSheetList = try section(scheduleList, from: "private var scheduleListContent: some View", to: "// MARK: - Empty State")
    let scheduleTemplateCard = try section(scheduleList, from: "private func scheduleTemplateCard", to: "@ViewBuilder\n    private var scheduleTemplateAppliedHandoffCard")
    let scheduleAutomationRow = try section(scheduleList, from: "struct ScheduleAutomationRow: View", to: "private struct ScheduleActivationChecklistItem")
    let scheduleRingDisplay = try section(focusSession, from: "private var scheduleRingDisplay: some View", to: "private var scheduleInfoArea")
    let activeScheduleDisplay = try section(focusSession, from: "private func activeScheduleDisplay", to: "private var nextScheduleDisplay")
    let schedulePillView = try section(focusSession, from: "struct SchedulePillView: View", to: "// MARK: - Pulsing Animation Modifier")
    let selectedSchedule = try section(macFocus, from: "private var selectedSchedule: FocusSchedule?", to: "private var strictModeActiveIndicator")
    let referenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-14: Mac Focus Schedule Dashboard")

    try require(
        !macFocus.contains("_legacySchedule") &&
            !macFocus.contains("Legacy schedule") &&
            occurrenceCount(macFocus, "private var scheduleBlockingPreview: some View") == 1 &&
            occurrenceCount(macFocus, "private var scheduleActionButtons: some View") == 1,
        "Mac Focus Schedule must not keep duplicated legacy Schedule preview/action implementations."
    )

    try require(
        macFocus.contains("private var macHeroTimeString: String") &&
            macFocus.contains("private var macHeroStateTitle: String") &&
            macFocus.contains("private var macHeroStateDetail: String") &&
            macFocus.contains("private var selectedScheduleDurationLabel: String") &&
            macFocus.contains("private var selectedScheduleTimeRangeLabel: String") &&
            heroPanel.contains("Text(macHeroTimeString)") &&
            heroPanel.contains("Text(macHeroStateTitle)") &&
            heroPanel.contains("Text(macHeroStateDetail)") &&
            progressBar.contains("Text(macProgressTitle)") &&
            progressBar.contains("Text(macProgressValue)") &&
            progressBar.contains(".fill(macProgressColor)"),
        "Mac Schedule hero must use Schedule-specific time, status, and progress text instead of the timer-only fake 25:00 state."
    )

    try require(
        heroAction.contains("} else if viewMode == .timer {") &&
            heroAction.contains("actionButton") &&
            heroAction.contains("} else {\n            scheduleHeroAction") &&
            heroAction.contains("private var scheduleHeroAction: some View") &&
            heroAction.contains("Text(scheduleManager.schedules.isEmpty ? \"Create Schedule\" : \"Manage\")") &&
            !heroAction.contains("Manage Schedules"),
        "Mac Schedule must keep one small hero Manage/Create action and avoid a duplicate hero Manage Schedules button."
    )

    try require(
        scheduleBelowRingContent.contains("breakBelowRingContent") &&
            !scheduleBelowRingContent.contains("schedulePlanPanel") &&
            schedulePanel.contains("Text(selectedSchedule == nil ? \"Schedule\" : \"Next schedule\")") &&
            schedulePanel.contains("Text(schedulePlanSubtitle)") &&
            schedulePanel.contains("scheduleSummaryRow") &&
            schedulePanel.contains("scheduleActionButtons") &&
            !schedulePanel.contains("scheduleSelector") &&
            !schedulePanel.contains("scheduleBlockingPreview") &&
            !schedulePanel.contains("slider.horizontal.3"),
        "Mac Schedule first viewport must be the hero plus one small Manage/Create action; the old selected-row card, chips, and block previews belong behind management."
    )

    try require(
            occurrenceCount(macFocus, "scheduleSelector") == 1 &&
            selectedSchedule.contains("scheduleManager.findNextEnabledSchedule()") &&
            macFocus.contains("ReFocusTargetMark(kind: .apps, size: iconSize") &&
            macFocus.contains("ReFocusTargetMark(kind: .websites, size: iconSize") &&
            macFocus.contains("private var hasMacControlRailContent: Bool") &&
            schedulePanel.contains("Text(\"Manage\")") &&
            !macFocus.contains("schedulePrimaryButtonLabel(scheduleManager.schedules.isEmpty ? \"Create Schedule\" : \"Manage Schedules\""),
        "Mac Schedule must not render the old schedule chip selector in the first viewport; management owns schedule switching."
    )

    try require(
        macFocus.contains(".tint(DesignSystem.Colors.accent)") &&
            macAccentColor.contains("DesignSystem.Colors.accent") &&
            !macAccentColor.contains("primaryColor") &&
            macContent.contains("case apps = \"Mac Apps\"") &&
            macContent.contains("case websites = \"Websites\"") &&
            modeColor.contains("return DesignSystem.Colors.brand") &&
            !modeColor.contains("selected.primaryColor") &&
            scheduleAccentColor.contains("DesignSystem.Colors.brand") &&
            !scheduleAccentColor.contains("active.primaryColor") &&
            schedulePanel.contains("RoundedRectangle(cornerRadius: DesignSystem.Radius.md)") &&
            !macFocus.contains("struct SchedulePillMac") &&
            !scheduleEndedView.contains("schedule.primaryColor") &&
            !scheduleEndedView.contains("schedule.gradient") &&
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
            scheduleSheetList.contains("DesignSystem.Colors.brand.opacity(0.03)") &&
            scheduleTemplateCard.contains(".foregroundStyle(DesignSystem.Colors.textSecondary)") &&
            scheduleTemplateCard.contains("Text(\"Add\")") &&
            scheduleAutomationRow.contains("DesignSystem.Colors.backgroundCardHover") &&
            !focusSession.contains("scheduleClockOverlay") &&
            !focusSession.contains("schedulesForToday") &&
            !focusSession.contains("hourToAngle") &&
            !focusSession.contains("timeToAngle") &&
            !scheduleRingDisplay.contains("activeSchedule.primaryColor") &&
            !activeScheduleDisplay.contains("schedule.primaryColor") &&
            !schedulePillView.contains("schedule.primaryColor") &&
            scheduleActions.contains("schedulePrimaryButtonLabel(\"End Schedule Early\", color: DesignSystem.Colors.negative, isProminent: false)") &&
            scheduleActions.contains("if scheduleManager.schedules.isEmpty") &&
            scheduleActions.contains("schedulePrimaryButtonLabel(\"Create Schedule\", color: DesignSystem.Colors.accent)") &&
            !scheduleActions.contains("Manage Schedules") &&
            scheduleButtonLabel.contains("isProminent ? DesignSystem.Colors.background : color") &&
            scheduleButtonLabel.contains("isProminent ? color : DesignSystem.Colors.backgroundElevated"),
        "Mac Schedule brand color contract failed: schedule/user colors must not repaint chrome, selected pills, progress, or primary actions."
    )

    try require(
        !macDashboardColumns.contains("blockTogetherStatusStrip") &&
            macDashboardColumns.contains("macHeroPanel") &&
            blockTogetherStatusStrip.contains("Text(\"Blocking on Mac\")") &&
            blockTogetherStatusStrip.contains("Text(\"Mac: \\(blockTogetherSitesStatus). iPhone: \\(blockTogetherPhoneStatus).\")") &&
            blockTogetherStatusStrip.contains("Capsule()") &&
            !blockTogetherStatusStrip.contains("blockTogetherCompactRow(") &&
            blockTogetherCard.contains("title: \"Saved sites\"") &&
            blockTogetherCard.contains("subtitle: \"Saved sites on Mac and iPhone.\"") &&
            blockTogetherCard.contains("title: blockTogetherMacTitle") &&
            macFocus.contains("return networkManager.isEnabled ? \"Mac is on\" : \"Turn on Mac\"") &&
            macFocus.contains("if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return \"Set up Mac\" }") &&
            macFocus.contains("Chrome still opens.") &&
            blockTogetherCard.contains("title: \"iPhone\"") &&
            blockTogetherCard.contains("status: blockTogetherPhoneStatus") &&
            macFocus.contains("websiteSyncManager.domains.sorted()") &&
            blockTogetherAction.contains("if !premiumManager.isPremium { return \"See plan\" }") &&
            blockTogetherAction.contains("if !supabaseManager.isAuthenticated { return \"Sign in\" }") &&
            blockTogetherAction.contains("if websiteSyncManager.blockedWebsites.isEmpty { return \"Add sites\" }") &&
            blockTogetherAction.contains("if !networkManager.isEnabled { return \"Turn on Mac\" }") &&
            !blockTogetherAction.contains("if activeBlockedAppCount == 0 { return \"Choose Mac Apps\" }"),
        "Mac Focus must keep cross-device blocking understandable without mounting the old active explainer strip in the first viewport."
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
