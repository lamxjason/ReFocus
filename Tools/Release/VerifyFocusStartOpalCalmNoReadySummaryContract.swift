import Foundation

enum FocusStartOpalCalmNoReadySummaryContractError: Error, CustomStringConvertible {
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
        throw FocusStartOpalCalmNoReadySummaryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartOpalCalmNoReadySummaryContractError.violation(message)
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
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(macFocus, #"if hasTimerProtectionTargets { return "Blocks selected." }"#, "Mac Focus header must say what is selected, not that the app is ready.")
    try requireContains(macFocus, "openMacHeroSummaryAction()", "Mac hero summary row must route through one focused action.")
    try requireContains(macFocus, #"openMacBlockingEditor(tab: activeBlockedAppCount > 0 ? .apps : .websites)"#, "Mac hero summary row should edit blockers instead of opening diagnostics.")
    try requireContains(macFocus, #"if activeBlockedSiteCount > 0 { return "Website list" }"#, "Mac hero summary title must name the object plainly.")
    try requireContains(macFocus, #"if activeBlockedSiteCount > 0 { return ReFocusIconography.Website.policy }"#, "Mac hero summary should use website identity instead of the sync glyph.")
    try requireContains(macFocus, #"macStartBlockingPhrase(activeText: "Blocking on Mac. Saved for iPhone.", inactiveText: "Start Focus to block here. Saved for iPhone.")"#, "Mac hero summary must explain local blocking as a start action before Focus is running.")
    try requireContains(macFocus, #"macStartBlockingPhrase(activeText: "Sites blocking. Apps stay on Mac.", inactiveText: "Start Focus to block here. Apps stay on Mac.")"#, "Mixed blockers must say sites and apps behave differently without implying live blocking before Focus starts.")
    try requireContains(macFocus, #"if hasTimerProtectionTargets { return "Edit" }"#, "Selected blocker row should expose edit as the row action.")
    try requireContains(macFocus, #"return "Start Focus anytime.""#, "Prepared Mac Focus state should be action-led, not ready-led.")
    try requireContains(macFocus, #"Text(firstAction?.detail ?? "All set.")"#, "Collapsed Mac help should use All set, not Ready.")
    try requireContains(macFocus, #"return "All set.""#, "Mac preflight summary should avoid Ready.")
    try requireContains(macFocus, #"return "Set""#, "Mac preflight status label should avoid Ready.")

    for stale in [
        "Ready together",
        "blockers ready",
        "site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\") ready",
        "app\\(activeBlockedAppCount == 1 ? \"\" : \"s\") ready",
        "Ready to start",
        "Start when you are ready",
        "Saved sites ready",
        "Saved sites are ready"
    ] {
        try requireNotContains(focus, stale, "iOS Focus start copy must not keep ready-led phrases.")
    }

    try requireContains(focus, #"return "Website list set""#, "Saved websites should read as set before Focus starts.")
    try requireContains(focus, #"return "\(activeBlockedAppCount + activeBlockedSiteCount) blockers set""#, "Mixed selected blockers should use set, not ready.")
    try requireContains(focus, #"return "Start Focus anytime.""#, "Prepared iOS Focus detail should be action-led.")
    try requireContains(focus, #"if isIOSSimulatorBuild { return "Websites saved" }"#, "Simulator saved-sites state should stay honest without ready wording.")
    try requireContains(focus, #"shouldShowAddBlockersPrimary ? "Next" : "Set""#, "Timer setup badge should use Set instead of Ready.")
    try requireContains(focus, #"return "set""#, "Inactive timer ring status should use set instead of ready.")

    let ledgerNeedles = [
        "Focus Start Opal Calm No Ready Summary",
        "VerifyFocusStartOpalCalmNoReadySummaryContract.swift",
        "Website list",
        "Start Focus to block here. Saved for iPhone.",
        "Start Focus anytime.",
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "https://mobbin.com/screens/20f9def9-af6d-4bb1-b400-87e1d27ec373",
        "This pass does **not** prove"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm no-ready Focus summary pass.")
        }
    }

    try requireContains(physicalQA, "real blocking and live sync remain unproved", "Physical QA must keep the runtime proof boundary explicit.")

    print("Focus Start Opal/Calm no-ready summary verified: Focus start surfaces use set/selected/start language, and the Mac hero summary edits blockers instead of opening diagnostics.")
} catch {
    let message = "Focus Start Opal/Calm no-ready summary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
