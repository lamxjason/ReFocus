import Foundation

enum ScheduleRealTargetIconRowsContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let screenshotPath = "scratch/qa/schedule-real-target-icon-rows-20260621/iphone17-schedules-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ScheduleRealTargetIconRowsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleRealTargetIconRowsContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ScheduleRealTargetIconRowsContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ScheduleRealTargetIconRowsContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw ScheduleRealTargetIconRowsContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let templateSection = try section(
        scheduleList,
        from: "private func scheduleTemplateCard(_ template: ScheduleStarterTemplate) -> some View",
        to: "private var automationOverviewTitle: String"
    )
    let rowSection = try section(
        scheduleList,
        from: "struct ScheduleAutomationRow: View",
        to: "private struct ScheduleActivationChecklistItem"
    )
    let editorWebsiteSection = try section(
        scheduleEditor,
        from: "private var websiteBlockingSection: some View",
        to: "private func addWebsite()"
    )

    try requireFile(screenshotPath)

    try require(
        scheduleList.contains("import FamilyControls") &&
            templateSection.contains("scheduleTemplateTargetIconPreview(template)") &&
            templateSection.contains("WebsiteFavicon(") &&
            templateSection.contains("domain: template.websiteDomains[0]") &&
            templateSection.contains("style: .bare") &&
            templateSection.contains("Text(\"+\\(template.websiteDomains.count - 1)\")") &&
            !templateSection.contains("WebsiteFaviconStack(") &&
            templateSection.contains("Image(systemName: template.icon)") &&
            templateSection.range(of: "scheduleTemplateTargetIconPreview(template)")!.lowerBound < templateSection.range(of: "Text(template.title)")!.lowerBound,
        "Schedule starter templates must preview the actual site favicons before the template name, with the old generic template icon only as an empty fallback."
    )

    try require(
        rowSection.contains("private var hasTargetIcons: Bool") &&
            rowSection.contains("scheduleRowLeadingIcon") &&
            rowSection.contains("scheduleTargetIconStack") &&
            rowSection.contains("ReFocusScreenTimeTargetIcon(") &&
            rowSection.contains("selection: selection") &&
            rowSection.contains("WebsiteFaviconStack(") &&
            rowSection.contains("ReFocusTargetMark(") &&
            !rowSection.contains("ScreenTimeTargetIconStack(") &&
            rowSection.contains("Image(systemName: \"clock.fill\")") &&
            rowSection.range(of: "scheduleRowLeadingIcon")!.lowerBound < rowSection.range(of: "Text(schedule.name.isEmpty ?")!.lowerBound,
        "Saved schedule rows must lead with one real selected app/category icon or saved-site favicon, using the clock only when no blockers exist."
    )

    try require(
        editorWebsiteSection.contains("WebsiteFavicon(domain: domain, size: 24, style: .standard)") &&
            !editorWebsiteSection.contains("AsyncImage(url: URL(string: \"https://www.google.com/s2/favicons?domain=\\(domain)&sz=32\")"),
        "Schedule editor website rows must use the shared WebsiteFavicon renderer instead of hand-rolled favicon fetching."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Schedule Real Target Icon Rows") &&
                ledger.contains("Native Screen Time App Icon Treatment") &&
                ledger.contains("VerifyScheduleRealTargetIconRowsContract.swift") &&
                ledger.contains("ReFocusScreenTimeTargetIcon") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9") &&
                ledger.contains("https://mobbin.com/screens/62f0ad06-529a-445f-a927-a29d69baaa75") &&
                ledger.contains("https://mobbin.com/screens/4c4845de-33a0-47e0-a8ca-cb5339fa8186") &&
                ledger.contains("real target icons before schedule text"),
            "All ledgers must record the schedule real-target icon pass with screenshot evidence and inspected Opal references."
        )
    }

    print("Schedule real-target icon rows verified: schedule templates, saved schedules, and website editing keep real app/site identity before schedule text.")
} catch {
    let message = "Schedule real-target icon rows verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
