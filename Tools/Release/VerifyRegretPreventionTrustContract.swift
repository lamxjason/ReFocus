import Foundation

enum RegretPreventionTrustError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractViolation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractViolation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw RegretPreventionTrustError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RegretPreventionTrustError.contractViolation(message)
    }
}

func requireAbsent(_ source: String, _ forbidden: [String], _ message: String) throws {
    let hits = forbidden.filter { source.localizedCaseInsensitiveContains($0) }
    try require(hits.isEmpty, "\(message) Found: \(hits.joined(separator: ", "))")
}

let settings = try source("ReFocus/Features/RegretPrevention/RegretWindowsSettingsView.swift")
let overlay = try source("ReFocus/Features/RegretPrevention/RegretPreventionView.swift")
let settingsRoot = try source("ReFocus/Features/Settings/SettingsView.swift")
let principles = try source("PRODUCT_PRINCIPLES.md")
let status = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbin = try source("MOBBIN_REFERENCES.md")

try require(
        settings.contains(".navigationTitle(\"Guard times\")") &&
        settings.contains("Text(\"Guard times\")") &&
        settings.contains("if regretManager.config.isEnabled {\n                            enableSection") &&
        settings.contains("Extra blocks are set.") &&
        settings.contains("guardTimesSection") &&
        settings.contains("Text(\"Suggested\")") &&
        settings.contains("return \"Late night\"") &&
        settings.contains("return \"After focus\"") &&
        settings.contains("Button(premiumManager.isPremium ? \"Use\" : \"See plan\")") &&
        settings.contains("Text(\"Add guard time\")"),
    "Guard times settings must lead with plain rows and one direct action instead of a protection dashboard."
)

try require(
    settings.contains("Plan") &&
        settings.contains("Extra blocks are set.") &&
        settings.contains("Now") &&
        settings.contains("Blocking now") &&
        settings.contains("\"Set\""),
    "Guard times settings must keep premium gating while using short, calm state language."
)

try requireAbsent(
    settings,
    [
        "Regret Prevention",
        "Scheduled safeguards for risky moments",
        "Scheduled safeguards for the times you already know are risky.",
        "PROTECTION PLAN",
        "PROTECTION WINDOWS",
        "Protection Active",
        "Not Currently Active",
        "Add Window",
        "Auto-block during vulnerable hours",
        "regretful browsing"
    ],
    "Guard times settings must remove the old scary or dashboard-style copy."
)

try require(
    overlay.contains("Guard time") &&
        overlay.contains("Blocks are on") &&
        overlay.contains("This guard time is scheduled.") &&
        overlay.contains("Keep Guard On") &&
        overlay.contains("Blocks stay on"),
    "Active guard overlay must use the same simple language as settings."
)

try requireAbsent(
    overlay,
    ["Protected window", "Turn Off Protection", "Keep Protection On", "I Understand", "End Protection Early"],
    "Active guard overlay must avoid the old protection-window and generic acknowledgment labels."
)

try require(
    settingsRoot.contains("title: \"Guard times\"") &&
        settingsRoot.contains("Late night and after-focus blocks") &&
        settingsRoot.contains("guard time\\(regretManager.config.enabledWindows.count == 1 ? \"\" : \"s\")"),
    "Settings row must teach the same Guard times vocabulary."
)

try require(
    principles.contains("Guard Times Simplicity") &&
        principles.contains("Late night") &&
        principles.contains("After focus"),
    "PRODUCT_PRINCIPLES.md must record the simpler Guard times direction."
)

try require(
    status.contains("Guard Times Simplicity") &&
        status.contains("VerifyRegretPreventionTrustContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Guard times pass."
)

try require(
    designQA.contains("Guard Times Simplicity") &&
        designQA.contains("Late night") &&
        designQA.contains("After focus") &&
        designQA.contains("VerifyRegretPreventionTrustContract.swift"),
    "DESIGN_QA.md must record the Guard times design audit."
)

try require(
    mobbin.contains("Guard Times Simplicity") &&
        mobbin.contains("Opal") &&
        mobbin.contains("https://mobbin.com/screens/616ccb2c-bf68-4087-bc50-94ad081197ba") &&
        mobbin.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58"),
    "MOBBIN_REFERENCES.md must tie Guard times to the inspected Opal row/list references."
)

print("Guard times simplicity verified: settings, overlay, Settings row, Mobbin refs, and ledgers use simple row-first language.")
