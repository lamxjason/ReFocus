import Foundation

enum ActivityOpalCalmRecordVocabularyContractError: Error, CustomStringConvertible {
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

let beforeScreenshot = "scratch/qa/full-loop-opal-calm-current-20260625-0920/iphone17-activity-saved-sites.png"
let afterScreenshot = "scratch/qa/activity-opal-calm-value-20260625/iphone17-activity-after.png"
let referencePaths = [
    "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/opal-progress-1.jpg",
    "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/opal-progress-2.jpg",
    "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/calm-profile-stats-1.jpg",
    "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/calm-profile-stats-2.jpg"
]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityOpalCalmRecordVocabularyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityOpalCalmRecordVocabularyContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ActivityOpalCalmRecordVocabularyContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ActivityOpalCalmRecordVocabularyContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ActivityOpalCalmRecordVocabularyContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireFile(beforeScreenshot)
    try requireFile(afterScreenshot)
    for path in referencePaths {
        try requireFile(path)
    }

    let header = try section(statsView, from: "private var statsCommandHeader: some View", to: "private var shouldShowActivityHeaderMetrics: Bool")
    let emptyState = try section(statsView, from: "private var activityEmptyWeekCard: some View", to: "private var weeklyProtectionReceiptCard: some View")
    let readyTitle = try section(statsView, from: "private var readyActivityTargetTitle: String", to: "private var weeklyProtectionReceiptCard: some View")
    let readyRow = try section(statsView, from: "private var activityReadyTargetsRow: some View", to: "@ViewBuilder")
    let nextAction = try section(statsView, from: "private var activityNextBestAction: ActivityNextBestAction", to: "private var readyWebsiteDomains: [String]")

    try requireContains(header, "Text(\"Focus record\")", "Activity header must describe a record, not a generic progress dashboard.")
    try requireContains(header, "Text(\"Sessions appear here.\")", "Activity subtitle must be short and calm.")
    try requireContains(emptyState, "return \"Today\"", "Saved-target empty week must lead with a plain day label.")
    try requireContains(emptyState, "return \"No sessions yet\"", "Saved-target empty week must avoid awkward first-record copy.")
    try requireContains(emptyState, "return \"This week\"", "True empty state must stay record-like instead of explaining setup.")
    try requireContains(emptyState, "activityReadyTargetsRow", "Saved-target empty week must show the actual saved object row.")
    try requireContains(readyTitle, "return \"Saved sites\"", "Website-only Activity preview must say Saved sites.")
    try requireContains(readyTitle, "return \"Saved sites and apps\"", "Mixed target Activity preview must name both objects.")
    try requireContains(readyRow, "Text(readyActivityTargetTitle)", "Activity ready row must use the dynamic object title.")
    try requireContains(nextAction, "detail: \"Use \\(readyActivityTargetTitle.lowercased()).\"", "Activity next action must use the same object vocabulary.")

    for oldPhrase in [
        "Text(\"Progress\")",
        "Focus sessions become a simple record here.",
        "First record",
        "Start here",
        "return \"choose a site or app\"",
        "Pick one site or app first.",
        "After the session",
        "Your time appears here.",
        "Saved blockers",
        "Choose one blocker",
        "Use saved blockers."
    ] {
        try requireNotContains(statsView, oldPhrase, "Activity source must not keep the older confusing first-record wording.")
    }

    let ledgerNeedles = [
        "Activity Opal Calm Record Vocabulary",
        "VerifyActivityOpalCalmRecordVocabularyContract.swift",
        beforeScreenshot,
        afterScreenshot,
        "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/opal-progress-1.jpg",
        "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/opal-progress-2.jpg",
        "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/calm-profile-stats-1.jpg",
        "scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/calm-profile-stats-2.jpg",
        "https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce",
        "https://mobbin.com/screens/fb6290a7-5528-49d6-a643-e3d2ee3dc154",
        "https://mobbin.com/screens/35f22939-d4c7-43b7-a69f-ae12108ca590",
        "https://mobbin.com/screens/efbc1e20-0fdd-4b59-ab04-423a9e0982a3"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm Activity record vocabulary pass.")
        }
    }

    print("Activity Opal/Calm record vocabulary verified: header, empty state, ready-target row, ledgers, references, and screenshot evidence are aligned.")
} catch {
    let message = "Activity Opal/Calm record vocabulary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
