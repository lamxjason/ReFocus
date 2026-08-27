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

    try requireContains(macFocus, "FocusIdleView(", "Mac Focus start must stay the live idle instrument.")
    try requireContains(macFocus, "FocusStartRoutePlanner.startTitle(for: macStartRoute)", "Mac Focus start must stay action-led through the live start route.")
    try requireNotContains(macFocus, "private var macHeroPanel: some View", "Leftover unused Mac hero chrome must stay deleted.")
    try requireNotContains(macFocus, #"macStartBlockingPhrase(activeText: "Blocking on Mac. Saved for iPhone.", inactiveText: "Start Focus to block here. Saved for iPhone.")"#, "Leftover unused Mac hero summary must stay unmounted.")
    try requireNotContains(macFocus, #"return "Start Focus anytime.""#, "Leftover unused prepared-detail copy must stay unmounted.")
    try requireNotContains(macFocus, #"Text(firstAction?.detail ?? "All set.")"#, "Leftover Mac preflight help must stay unmounted.")
    try requireNotContains(macFocus, #"return "All set.""#, "Leftover Mac preflight summary must stay unmounted.")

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

    try requireContains(focus, "FocusIdleView(", "iOS Focus start must use the live idle surface.")
    try requireNotContains(focus, #"return "Website list set""#, "Leftover ready-summary copy must not remain on iOS Focus.")
    try requireNotContains(focus, #"return "\(activeBlockedAppCount + activeBlockedSiteCount) blockers set""#, "Leftover mixed-blocker ready-summary copy must not remain on iOS Focus.")
    try requireNotContains(focus, #"return "Start Focus anytime.""#, "Leftover prepared-detail copy must not remount on iOS Focus.")
    try requireNotContains(focus, #"if isIOSSimulatorBuild { return "Websites saved" }"#, "Leftover simulator notice copy must not remount on iOS Focus.")
    try requireNotContains(focus, "shouldShowAddBlockersPrimary", "Leftover Next/Set setup badge must not remount on iOS Focus.")
    try requireContains(focus, "FocusStartRoutePlanner.startTitle(for: focusStartRoute)", "Live Start must own the primary verb.")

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
