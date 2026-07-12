import Foundation

enum ActivityQuietEmptyStateContractError: Error, CustomStringConvertible {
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

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityQuietEmptyStateContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityQuietEmptyStateContractError.violation(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw ActivityQuietEmptyStateContractError.violation("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw ActivityQuietEmptyStateContractError.violation("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

let stats = try source("ReFocus/Features/Stats/StatsView.swift")
let references = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let simplifiedScreenshotPath = "scratch/qa/activity-opal-calm-less-copy-20260626/iphone17-activity-after.png"

let emptyCard = try section(stats, from: "private var activityEmptyWeekCard: some View", to: "private var weeklyProtectionReceiptCard: some View")
let header = try section(stats, from: "private var statsCommandHeader: some View", to: "private var shouldShowActivityHeaderMetrics: Bool")
let primaryAction = try section(stats, from: "private func activityNextBestActionPrimaryButton", to: "private func activityNextBestActionButton")

try require(
    header.contains("Text(\"Focus record\")") &&
        header.contains("Text(\"Sessions appear here.\")") &&
        !header.contains("Text(\"Protected time\")") &&
        !header.contains("Proof that your blockers actually held."),
    "Activity header must introduce history plainly, not proof-dashboard language."
)

try require(
    emptyCard.contains("Text(\"This week\")") &&
        emptyCard.contains("activityEmptyWeekHero") &&
        emptyCard.contains("Text(emptyWeekHeroTitle)") &&
        emptyCard.contains("Text(emptyWeekHeroSubtitle)") &&
        emptyCard.contains("activityNextBestActionPrimaryButton(activityNextBestAction)") &&
        emptyCard.contains("activityReadyTargetsRow") &&
        emptyCard.range(of: "activityReadyTargetsRow")!.lowerBound < emptyCard.range(of: "activityNextBestActionPrimaryButton(activityNextBestAction)")!.lowerBound &&
        !emptyCard.contains("emptyWeekRhythmStrip") &&
        !emptyCard.contains("Text(emptyWeekTitle)") &&
        !emptyCard.contains("Text(emptyWeekDetail)") &&
        !emptyCard.contains("ActivityProofMark(") &&
        !emptyCard.contains("emptyWeekMetricPill("),
    "Activity empty state must show one large weekly value, the ready blocker row, and one primary action without fake weekly history."
)

try require(
        stats.contains("private var emptyWeekHeroTitle: String") &&
        stats.contains("private var emptyWeekHeroSubtitle: String") &&
        stats.contains("return \"Today\"") &&
        stats.contains("return \"No sessions yet\"") &&
        stats.contains("return \"This week\"") &&
        stats.contains("Choose site or app") &&
        stats.contains("Choose what to block.") &&
        stats.contains("private var shouldShowActivityHeaderMetrics: Bool") &&
        stats.contains("if shouldShowActivityHeaderMetrics") &&
        !stats.contains("Text(\"0 min\")") &&
        !stats.contains("Start one session") &&
        !stats.contains("Start here") &&
        !stats.contains("return \"choose a site or app\"") &&
        !stats.contains("Pick one site or app first.") &&
        !stats.contains("Ready blockers") &&
        !stats.contains("Choose one blocker") &&
        !stats.contains("Saved blockers") &&
        !stats.contains("First record") &&
        !stats.contains("After the session") &&
        !stats.contains("Your time appears here.") &&
        !stats.contains("First session starts the record") &&
        !stats.contains("Choose one blocker once. Then start focus.") &&
        !stats.contains("Add one site or app, then start.") &&
        !stats.contains("Start your first focus") &&
        !stats.contains("No activity yet") &&
        !stats.contains("No protected time yet") &&
        !stats.contains("No protected time this week") &&
        !stats.contains("Activity stays quiet until something is actually protected.") &&
        !stats.contains("Choose blockers, then start.") &&
        !stats.contains("Choose apps or websites, then start.") &&
        !stats.contains("Choose distractions. Start once. Activity shows what stayed blocked.") &&
        !stats.contains("private func emptyWeekMetricPill") &&
        !stats.contains("emptyWeekPromisePill"),
    "Activity empty copy must stay calm, action-led, and avoid poster/onboarding, fake-history, or duplicate-zero language."
)

try require(
    primaryAction.contains("Image(systemName: action.icon)") &&
        primaryAction.contains("Text(action.title)") &&
        primaryAction.contains(".fill(DesignSystem.Colors.textPrimary)") &&
        primaryAction.contains("minHeight: 50") &&
        !primaryAction.contains("Text(action.detail)") &&
        !primaryAction.contains("ActivityProofMark(") &&
        !primaryAction.contains("strokeBorder("),
    "Activity empty action must be a clear one-line primary button, not another bordered proof row or repeated instruction."
)

try require(
    references.contains("Activity Opal Calm First Record") &&
        references.contains("Activity Opal Calm Less Copy") &&
        references.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
        references.contains("https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073") &&
        references.contains("https://mobbin.com/screens/419d74b6-6ac7-4f33-a0fe-3841d807b838") &&
        references.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
        references.contains("https://mobbin.com/screens/5ef4899d-78d2-4cda-8371-0ec85a9e654c") &&
        references.contains("https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073") &&
        references.contains("https://mobbin.com/screens/5875389c-0f80-4d98-bb5b-ada43f4a6ab8") &&
        references.contains("https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350") &&
        references.contains(simplifiedScreenshotPath),
    "MOBBIN_REFERENCES.md must record the original empty-state references, newer Opal/Calm Activity value references, and latest simplification proof."
)

try require(
    designQA.contains("Activity Opal Calm First Record") &&
        designQA.contains("Activity Opal Calm Less Copy") &&
        developmentStatus.contains("Activity Opal Calm First Record") &&
        developmentStatus.contains("Activity Opal Calm Less Copy") &&
        physicalQA.contains("Activity Opal Calm First Record") &&
        physicalQA.contains("Activity Opal Calm Less Copy") &&
        developmentStatus.contains("VerifyActivityQuietEmptyStateContract.swift") &&
        designQA.contains(simplifiedScreenshotPath) &&
        developmentStatus.contains(simplifiedScreenshotPath) &&
        physicalQA.contains(simplifiedScreenshotPath),
    "Design QA, development status, and physical QA ledgers must record this source/design pass."
)

try require(
    FileManager.default.fileExists(atPath: root.appendingPathComponent(simplifiedScreenshotPath).path),
    "Missing Activity empty-state simplification screenshot evidence at \(simplifiedScreenshotPath)."
)

print("Activity quiet empty state verified: Activity opens with a plain record header, one weekly empty state, saved sites when present, and one primary action.")
