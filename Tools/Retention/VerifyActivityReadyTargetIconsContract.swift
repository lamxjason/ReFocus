import Foundation

enum ActivityReadyTargetIconsContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/activity-ready-target-object-icons-20260622/iphone17-activity-ready-targets-object-icons.png"
let unframedScreenshotPath = "scratch/qa/current-icon-border-check-20260623/iphone17-activity-unframed-ready-blockers.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityReadyTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityReadyTargetIconsContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityReadyTargetIconsContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ActivityReadyTargetIconsContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw ActivityReadyTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let websiteFavicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let emptyCard = try section(
        statsView,
        from: "private var activityEmptyWeekCard: some View",
        to: "private var readyActivityTargetTitle: String"
    )
    let readyRow = try section(
        statsView,
        from: "private var activityReadyTargetsRow: some View",
        to: "private var activitySyncReceiptSourceRow"
    )
    let progressFreshnessPill = try section(
        statsView,
        from: "private var progressFreshnessPill: some View",
        to: "private var statsCommandHeader"
    )
    let readyIconStack = try section(
        statsView,
        from: "private var activityReadyTargetsIconStack: some View",
        to: "private var activitySyncReceiptSourceRow"
    )
    let design = try source("DESIGN.md")
    let weeklyDomains = try section(
        statsView,
        from: "if !weeklyProtectionDomains.isEmpty",
        to: ".padding(DesignSystem.Spacing.lg)"
    )

    try requireFile(screenshotPath)
    try requireFile(unframedScreenshotPath)

    try require(
        statsView.contains("@StateObject private var websiteSyncManager = WebsiteSyncManager.shared") &&
            statsView.contains("@StateObject private var blockEnforcementManager = BlockEnforcementManager.shared") &&
            statsView.contains("@StateObject private var macAppBlocker = MacAppBlocker.shared") &&
            statsView.contains("private var readyWebsiteDomains: [String]") &&
            statsView.contains("private var readyActivityTargetCount: Int") &&
            statsView.contains("private var hasReadyActivityTargets: Bool"),
        "Activity must derive ready targets from the same saved website/app state used by blocking surfaces."
    )

    try require(
        statsView.contains("detail: \"Use \\(readyActivityTargetTitle.lowercased()).\"") &&
            emptyCard.contains("if hasReadyActivityTargets") &&
            emptyCard.contains("activityReadyTargetsRow") &&
            emptyCard.contains("activityEmptyWeekHero") &&
            emptyCard.range(of: "activityReadyTargetsRow")!.lowerBound < emptyCard.range(of: "activityNextBestActionPrimaryButton(activityNextBestAction)")!.lowerBound &&
            !emptyCard.contains("emptyWeekRhythmStrip") &&
            !emptyCard.contains("emptyWeekMetricPill("),
        "Activity empty state must stay quiet while showing ready saved blockers only when blockers actually exist."
    )

    try require(
            readyRow.contains("Text(readyActivityTargetTitle)") &&
            readyRow.contains("Text(readyActivityTargetSummary)") &&
            statsView.contains("private var readyActivityTargetTitle: String") &&
            statsView.contains("return \"Saved sites\"") &&
            statsView.contains("return \"Saved sites and apps\"") &&
            readyIconStack.contains("ReFocusScreenTimeTargetIcon(") &&
            readyIconStack.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            readyIconStack.contains("showsCountBadge: readyLocalAppTargetCount > 1") &&
            readyIconStack.contains("WebsiteFaviconStack(") &&
            readyIconStack.contains("domains: readyWebsiteDomains") &&
            readyIconStack.contains("style: .bare") &&
            readyIconStack.contains("MacAppIconStack(") &&
            readyIconStack.contains("apps: macAppBlocker.blockedApps") &&
            readyIconStack.contains("ReFocusTargetSummaryMark(") &&
            readyIconStack.contains("count: readyActivityTargetCount") &&
            websiteFavicon.contains("struct MacAppIcon: View") &&
            !statsView.contains("activityMacAppIcon") &&
            !readyIconStack.contains("activityMacAppIcon") &&
            !readyIconStack.contains("ScreenTimeTargetIconStack(") &&
            !readyRow.contains("strokeBorder") &&
            !readyRow.contains("DesignSystem.Colors.backgroundElevated") &&
            websiteFavicon.contains("NSImage(data: iconData)") &&
            readyRow.range(of: "activityReadyTargetsIconStack")!.lowerBound < readyRow.range(of: "Text(readyActivityTargetTitle)")!.lowerBound,
        "The ready-target row must lead with real selected app/category/site icons and stay unframed; the parent Activity card supplies the structure."
    )

    try require(
        progressFreshnessPill.contains("Text(progressSourceLabel)") &&
            !progressFreshnessPill.contains("ActivityProofMark("),
        "The Activity source pill must stay text-only so it does not read like a tiny bordered app-icon badge."
    )

    try require(
        weeklyDomains.contains("WebsiteFavicon(domain: item.domain, size: 18, style: .compact)") &&
            weeklyDomains.contains("Text(item.domain)") &&
            weeklyDomains.range(of: "WebsiteFavicon(domain: item.domain")!.lowerBound < weeklyDomains.range(of: "Text(item.domain)")!.lowerBound,
        "Weekly defended-site chips must show favicon identity before domain text."
    )

    try require(
        contentView.contains("case \"activity-saved-sites\", \"stats-saved-sites\", \"activity-ready-targets\":") &&
            contentView.contains("prepareSavedSitesPreviewForQA()") &&
            contentView.contains("\"activity-saved-sites\", \"stats-saved-sites\", \"activity-ready-targets\""),
        "QA routing must expose an Activity saved-target state for screenshot proof."
    )

    try require(
        design.contains("Leftover unused `activityMacAppIcon` stays deleted") &&
            design.contains("Live Activity session rows stay"),
        "DESIGN.md must lock leftover unused activityMacAppIcon stays deleted. Live Activity session rows stay."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Activity Ready Target Icons") &&
                ledger.contains("VerifyActivityReadyTargetIconsContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("Activity Ready Target Chrome Cleanup") &&
                ledger.contains(unframedScreenshotPath) &&
                ledger.contains("https://mobbin.com/screens/4fe2f19c-4f1f-4171-8d7f-89b3eb3746f1") &&
                ledger.contains("https://mobbin.com/screens/57936754-5497-4e8a-99ae-c227f307492e") &&
                ledger.contains("Activity Ready Target Object Icons") &&
                ledger.contains("https://mobbin.com/screens/e2ee830f-6dab-4c65-a1cb-9a56b38fa2a0"),
            "All ledgers must record the Activity ready-target icon pass with screenshot evidence and Opal references."
        )
    }

    print("Activity ready-target icons verified: empty Activity shows saved sites or apps with real object identity where available and keeps true-empty setup intact.")
} catch {
    let message = "Activity ready-target icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
