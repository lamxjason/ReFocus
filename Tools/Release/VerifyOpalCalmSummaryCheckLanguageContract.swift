import Foundation

enum OpalCalmSummaryCheckLanguageContractError: Error, CustomStringConvertible {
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
        throw OpalCalmSummaryCheckLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmSummaryCheckLanguageContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

let sessionReview = try source("ReFocus/Features/Timer/SessionReviewView.swift")
let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
let combinedSources = [sessionReview, statsView, scheduleListView].joined(separator: "\n")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

for token in [
    "Session Summary",
    "Session saved",
    "Blocking check",
    "Check ID",
    "Check window",
    "Copy summary",
    "Share summary",
    "Summary copied",
    "Help",
    "Test on Mac and iPhone",
    "ReFocus Blocking Check",
    "ReFocus Schedule Check",
    "Activity source: History",
    "History",
    "Your history will appear here after your first session."
] {
    try requireContains(combinedSources, token, "Active session/activity/schedule UI must use Opal/Calm summary-check language.")
}

for oldPhrase in [
    "Session Record",
    "SESSION RECORD",
    "SESSION SUMMARY",
    "Save Record",
    "Copy Record",
    "Share Record",
    "Setup Help",
    "Open Setup Help",
    "Record copied",
    "BLOCKING TEST RECORD",
    "ReFocus Blocking Test Record",
    "ReFocus Schedule Test Record",
    "Record ID",
    "Test window",
    "Device scope",
    "Recovered from Activity",
    "Activity source: recovered from session history",
    "Physical check still needed",
    "test records",
    "save this record"
] {
    try requireNotContains(combinedSources, oldPhrase, "Active session/activity/schedule UI must not preserve older proof/record wording.")
}

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    for token in [
        "Opal Calm Summary Check Language",
        "VerifyOpalCalmSummaryCheckLanguageContract.swift",
        "https://mobbin.com/screens/b8d0f092-b1b3-4a57-af2b-90edb8229111",
        "https://mobbin.com/screens/f8d327d0-dba6-4a81-ac52-f9443ae1015b",
        "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79",
        "https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350"
    ] {
        try requireContains(ledger, token, "All ledgers must record the Opal/Calm summary-check language pass.")
    }
}

for historicalProduct in ["WhatsApp", "Todoist", "Waterllama"] {
    let sectionStart = "## 2026-06-26: Opal Calm Summary Check Language"
    if let start = mobbinReferences.range(of: sectionStart) {
        let rest = mobbinReferences[start.lowerBound...]
        let next = rest.dropFirst().range(of: "\n## ")?.lowerBound ?? rest.endIndex
        let section = String(rest[..<next])
        try requireNotContains(section, historicalProduct, "Current Mobbin section must be limited to Opal and Calm.")
    } else {
        throw OpalCalmSummaryCheckLanguageContractError.violation("Missing Mobbin section: \(sectionStart)")
    }
}

print("Opal/Calm summary-check language verified: active session, Activity, and schedule surfaces use summary/check/help/history copy and current ledgers cite only Opal and Calm references.")
