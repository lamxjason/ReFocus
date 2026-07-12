import Foundation

enum FocusSettingsOpalCalmHelpLanguageError: Error, CustomStringConvertible {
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
let currentPass = "Focus Settings Opal Calm Help Language"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusSettingsOpalCalmHelpLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusSettingsOpalCalmHelpLanguageError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(focus, #".accessibilityLabel("Mac and iPhone: \(syncStatusTitle). Open help.")"#, "Focus status accessibility should say what opens without diagnostics language.")
    try requireContains(macFocus, #".accessibilityLabel("Mac and iPhone: \(syncStatusTitle). Open help.")"#, "Mac Focus status accessibility should use the same calm help language.")
    try requireContains(macFocus, #"Text("Mac: \(blockTogetherSitesStatus). iPhone: \(blockTogetherPhoneStatus).")"#, "Mac Focus should make the two-device relationship plain.")
    try requireContains(macFocus, #"Text("Help")"#, "Mac Focus collapsed preflight rows should use Help, not Details.")

    for token in [
        #"syncHealthReportActionLabel("Check blocking""#,
        #".accessibilityLabel("Open blocking help")"#,
        #".accessibilityLabel("Copy blocking summary")"#,
        #".accessibilityLabel("Share blocking summary")"#,
        #"Text("Share a blocking summary. Local app choices stay private.")"#,
        #".accessibilityLabel("Contact support with blocking summary")"#,
        #"Text("Based on what needs attention: \(supportIssueCategoryDetail)")"#,
        #""ReFocus Blocking Summary""#,
        #""Setup checks: \(syncHealthReadyCount)/\(syncHealthTotalCount)""#,
        #""Next action: \(syncHealthPrimaryActionTitle)""#,
        #""Saved sites: \(syncHealthPolicyStatus) - \(syncHealthPolicyDetail)""#,
        #""Saved-sites fingerprint: \(syncHealthWebsitePolicyFingerprintLine)""#,
        #""Saved sites matched: \(deviceRegistry.hasRecentWebsitePolicyMatch ? "yes" : "no")""#,
        #"Text("Use Apple Focus to start ReFocus automatically.")"#,
        #"connectedDeviceSupportActionLabel("Check blocking""#,
        #""ReFocus Device Summary""#
    ] {
        try requireContains(settings, token, "Settings should use Opal/Calm help and summary language.")
    }

    try requireContains(stats, #"Text("Sessions from Mac and iPhone will appear here.")"#, "Activity empty device state should be plain and friendly.")

    for (path, text) in [
        ("FocusSessionView.swift", focus),
        ("MacFocusView.swift", macFocus),
        ("SettingsView.swift", settings),
        ("StatsView.swift", stats)
    ] {
        for forbidden in [
            "Mac and iPhone status",
            "Mac device sync status",
            "Open protection diagnostics",
            "Check setup",
            "Open setup help",
            "Copy setup summary",
            "Share setup summary",
            "Share a setup summary",
            "Suggested from your setup",
            "ReFocus Setup Summary",
            "Sync enabled - sessions will appear here",
            "Configure Focus Filters"
        ] {
            try requireNotContains(text, forbidden, "\(path) must not expose stale setup/diagnostics wording.")
        }
    }

    try requireNotContains(macFocus, #"Text("Details")"#, "Mac Focus visible preflight label must not regress to vague Details.")
    try requireContains(settings, #"Text(connectedDeviceDetailsExpanded ? "Hide" : "Mac and iPhone")"#, "Settings connected-device Details row must keep Mac/iPhone context visible while collapsed.")

    let referenceNeedles = [
        currentPass,
        "VerifyFocusSettingsOpalCalmHelpLanguageContract.swift",
        "https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75",
        "https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4",
        "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "Check blocking",
        "ReFocus Blocking Summary",
        "Open help"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in referenceNeedles {
            try requireContains(ledger, needle, "Ledgers must record the current Opal/Calm Focus/Settings help language pass.")
        }
    }

    try requireContains(physicalQA, "source/contract/build proof passed; real blocking and live sync remain unproved", "Physical QA must keep source proof separate from signed-device proof.")
    try requireContains(physicalQA, "does **not** prove", "Physical QA must not overclaim runtime blocking or sync.")

    print("Focus/Settings Opal/Calm help language verified: status, help, blocking summaries, and Activity empty state avoid setup/diagnostics wording.")
} catch {
    let message = "Focus/Settings Opal/Calm help language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
