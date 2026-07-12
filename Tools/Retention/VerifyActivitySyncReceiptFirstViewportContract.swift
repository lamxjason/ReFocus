import Foundation

enum ActivitySyncReceiptFirstViewportContractError: Error, CustomStringConvertible {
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
        throw ActivitySyncReceiptFirstViewportContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivitySyncReceiptFirstViewportContractError.missingContract(message)
    }
}

func requireOrder(_ source: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = source.range(of: first),
          let secondRange = source.range(of: second),
          firstRange.lowerBound < secondRange.lowerBound else {
        throw ActivitySyncReceiptFirstViewportContractError.missingContract(message)
    }
}

func run() throws {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
            statsView.contains("private var activitySyncReceiptSourceRow: some View") &&
            statsView.contains("Text(\"Showing\")") &&
            statsView.contains("Text(weeklyProtectionReportSourceLine)") &&
            statsView.contains("activitySourceProofKind") &&
            statsView.contains("ActivityProofMark(kind: activitySourceProofKind") &&
            statsView.contains("progressSourceColor"),
        "Activity weekly summary must show the same source/freshness line that is exported in the copy/share report."
    )

    try require(
            statsView.contains("private var activityEmptyWeekCard: some View") &&
            statsView.contains("private var emptyWeekHeroTitle: String") &&
            statsView.contains("private var emptyWeekHeroSubtitle: String") &&
            statsView.contains("private var activityEmptyWeekHero: some View") &&
            statsView.contains("Text(\"Focus record\")") &&
            statsView.contains("Text(\"Sessions appear here.\")") &&
            statsView.contains("Text(emptyWeekHeroTitle)") &&
            statsView.contains("Text(emptyWeekHeroSubtitle)") &&
            statsView.contains("return \"Today\"") &&
            statsView.contains("return \"No sessions yet\"") &&
            statsView.contains("return \"This week\"") &&
            statsView.contains("Choose site or app") &&
            statsView.contains("Choose what to block.") &&
            statsView.contains("activityNextBestActionPrimaryButton(activityNextBestAction)") &&
            statsView.range(of: "activityReadyTargetsRow")!.lowerBound < statsView.range(of: "activityNextBestActionPrimaryButton(activityNextBestAction)")!.lowerBound &&
            statsView.contains("private func activityNextBestActionPrimaryButton") &&
            statsView.contains("private var hasActivityHistory: Bool") &&
            statsView.contains("private var shouldShowActivityHeaderMetrics: Bool") &&
            statsView.contains("if shouldShowActivityHeaderMetrics") &&
            !statsView.contains("private var emptyWeekRhythmStrip: some View") &&
            !statsView.contains("private func emptyWeekMetricPill") &&
            !statsView.contains("Text(\"0 min\")") &&
            !statsView.contains("Start one session") &&
            !statsView.contains("Start here") &&
            !statsView.contains("return \"choose a site or app\"") &&
            !statsView.contains("Pick one site or app first.") &&
            !statsView.contains("Ready blockers") &&
            !statsView.contains("Choose one blocker") &&
            !statsView.contains("Proof that your blockers actually held.") &&
            !statsView.contains("First session starts the record") &&
            !statsView.contains("Choose one blocker once. Then start focus.") &&
            !statsView.contains("Add one site or app, then start.") &&
            !statsView.contains("Start your first focus") &&
            !statsView.contains("No activity yet") &&
            !statsView.contains("No protected time yet") &&
            !statsView.contains("No protected time this week") &&
            !statsView.contains("Activity stays quiet until something is actually protected.") &&
            !statsView.contains("Choose distractions. Start once. Activity shows what stayed blocked.") &&
            !statsView.contains("emptyWeekPromisePill"),
        "Activity empty first viewport must stay quiet, value-led, and action-led without fake weekly history or duplicate zero-dashboard decoration."
    )

    try require(
        statsView.contains("weeklyProtectionReportActionRow") &&
            statsView.contains("Copy summary") &&
            statsView.contains("weeklyProtectionReportActionLabel(\"Share summary\"") &&
            statsView.contains("ShareLink(item: weeklyProtectionReportText)") &&
            statsView.contains("copyWeeklyProtectionReport()"),
        "Activity weekly summary must keep copy/share handoff actions available without making them the first action."
    )

    try requireOrder(
        statsView,
        "activityNextBestActionButton(activityNextBestAction)",
        "activitySyncReceiptSourceRow",
        "Activity summary must show the next useful action before source/report details."
    )

    try require(
        statsView.contains("""
            activityNextBestActionButton(activityNextBestAction)

            LazyVGrid(columns:
"""),
        "Activity summary must lead with the routing CTA and proof metrics instead of report/export controls."
    )

    let bodyStart = "var body: some View"
    let bodyEnd = ".navigationTitle(\"Activity\")"
    guard let bodyRangeStart = statsView.range(of: bodyStart),
          let bodyRangeEnd = statsView.range(of: bodyEnd, range: bodyRangeStart.upperBound..<statsView.endIndex) else {
        throw ActivitySyncReceiptFirstViewportContractError.missingContract("StatsView body must be inspectable.")
    }
    let bodySource = String(statsView[bodyRangeStart.lowerBound..<bodyRangeEnd.lowerBound])

    try require(
        bodySource.contains("weeklyProtectionReport") &&
            bodySource.contains("if !weeklyProtectionSessions.isEmpty") &&
            bodySource.contains("primaryMetrics") &&
            bodySource.contains("weeklyActivity") &&
            bodySource.contains("statsCommandHeader") &&
            !bodySource.contains("crossDeviceReadiness"),
        "Activity body must keep the first viewport to one protected-time header plus the receipt and hide zero metrics/charts until this week has real sessions."
    )

    try requireOrder(
        statsView,
        "LazyVGrid(columns:",
        "weeklyProtectionReportActionRow",
        "Activity summary must keep copy/share details below the proof metrics."
    )

    try require(
        references.contains("Activity Opal Calm First Record") &&
            references.contains("[Opal profile progress](https://mobbin.com/screens/5ef4899d-78d2-4cda-8371-0ec85a9e654c)") &&
            references.contains("[Opal focus score rows](https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073)") &&
            references.contains("[Calm progress calendar](https://mobbin.com/screens/5875389c-0f80-4d98-bb5b-ada43f4a6ab8)") &&
            references.contains("[Calm history empty state](https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350)"),
        "MOBBIN_REFERENCES.md must record the Opal and Calm screens used for Activity hierarchy and first-record copy."
    )

    try require(
        designQA.contains("Activity Opal Calm First Record") &&
            designQA.contains("VerifyActivitySyncReceiptFirstViewportContract.swift") &&
            designQA.contains("scratch/qa/activity-opal-calm-record-20260625/iphone17-activity-after.png"),
        "DESIGN_QA.md must record the Activity sync receipt visual QA, verifier, and screenshot path."
    )

    try require(
        developmentStatus.contains("Activity Opal Calm First Record") &&
            developmentStatus.contains("VerifyActivitySyncReceiptFirstViewportContract.swift") &&
            developmentStatus.contains("zero-progress panels stay hidden"),
        "DEVELOPMENT_STATUS.md must list the Activity sync receipt first-viewport implementation and verifier."
    )

    print("Activity Sync Receipt First Viewport verified: Activity uses one quiet protected-time proof before real weekly metrics, then source/export detail after history exists.")
}

do {
    try run()
} catch {
    let message = "Activity sync receipt first-viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
