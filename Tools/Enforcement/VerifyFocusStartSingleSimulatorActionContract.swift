import Foundation

enum FocusStartSingleSimulatorActionContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/focus-start-single-action-20260620/iphone17-focus-after-single-action.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartSingleSimulatorActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartSingleSimulatorActionContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartSingleSimulatorActionContractError.missingFile(path)
    }
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw FocusStartSingleSimulatorActionContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    try requireFile(screenshotPath)

    try requireContains(
        focus,
        "private var shouldShowCompactPreflightStrip: Bool",
        "Focus Start needs a named visibility rule for the compact repair strip."
    )

    try requireOrder(
        focus,
        [
            "private var shouldShowCompactPreflightStrip: Bool",
            "if needsSafariWebsiteBlockingSetup && isIOSSimulatorBuild",
            "return false",
            "return !isTimerActive && viewMode == .timer && preflightNeedsRepair"
        ],
        "Simulator saved-site setup must hide the repeated repair strip while real repair states still show it."
    )

    try requireContains(
        focus,
        "if shouldShowCompactPreflightStrip",
        "Focus hero must use the named strip rule instead of repeating the raw preflight condition inline."
    )

    try requireContains(
        focus,
        "return \"Start Focus\"",
        "Simulator saved-site state must keep one plain primary Start Focus action."
    )

    try requireContains(
        focus,
        "Websites saved.",
        "The simulator proof boundary must remain available in source and diagnostics."
    )

    try requireContains(
        focus,
        "Start Focus anytime.",
        "The simulator proof boundary must stay calm without vague Use-this copy."
    )

    try requireContains(
        focus,
        "performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)",
        "The simulator primary action must start the Focus session UI instead of sending users to diagnostics."
    )

    try requireNotContains(
        focus,
        "return \"Test on iPhone\"",
        "Simulator saved-site state must not return to QA handoff copy."
    )

    try requireNotContains(
        focus,
        "Use real iPhone",
        "Simulator saved-site state must not return to the clunky QA phrase."
    )

    try requireNotContains(
        focus,
        "Set up on iPhone",
        "Simulator saved-site state must not sound like the user is on the wrong device."
    )

    try requireOrder(
        focus,
        [
            "private var focusHeroSiteLabel: String",
            "activeSyncedWebsiteCount > 0 && activeLocalWebDomainTokenCount == 0 && savedWebsitesCanUseMacAndIPhone",
            "return \"\\(siteText) on Mac and iPhone\"",
            "return siteText"
        ],
        "Focus hero must not claim Mac and iPhone saved-site use unless Premium sync is actually available."
    )

    try requireContains(
        focus,
        "private var savedWebsitesCanUseMacAndIPhone: Bool",
        "Focus Start must have a named product-truth gate for cross-device website labels."
    )

    try requireContains(
        focus,
        "premiumManager.isPremium && supabaseManager.isAuthenticated",
        "Mac and iPhone saved-site labels must require Premium plus signed-in sync."
    )

    try requireContains(
        focus,
        "return \"\\(activeBlockedSiteCount) saved site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\")\"",
        "Unpaid or sign-in-needed saved-site summaries must fall back to plain saved-site language."
    )

    try require(
        !focus.contains("if !isTimerActive && viewMode == .timer && preflightNeedsRepair {\n                compactPreflightStrip"),
        "Focus hero must not show the compact repair strip for every repair state inline, because simulator proof needs a single-action exception."
    )

    try requireContains(
        mobbinReferences,
        "Focus Start Single Simulator Action",
        "Mobbin ledger must record the single-action Focus Start pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918",
        "Mobbin ledger must cite the Opal setup-gate reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02",
        "Mobbin ledger must cite the Calm session-start reference."
    )

    for ledger in [designQA, developmentStatus, physicalQA] {
        try requireContains(
            ledger,
            "Focus Start Single Simulator Action",
            "Design, development, and physical QA ledgers must record the Focus single-action pass."
        )
        try requireContains(
            ledger,
            "iphone17-focus-after-single-action.png",
            "Ledgers must record the fresh iPhone 17 simulator screenshot."
        )
        try requireContains(
            ledger,
            "VerifyFocusStartSingleSimulatorActionContract.swift",
            "Ledgers must record the single-action verifier."
        )
    }

    try requireContains(
        physicalQA,
        "does not prove physical Safari, Network Filter, or Screen Time enforcement",
        "Physical QA must preserve the signed-device proof boundary."
    )

    print("Focus Start single simulator action verified: saved-site simulator state keeps one primary Start Focus action, while real repair states still show the compact strip.")
} catch {
    let message = "Focus Start single simulator action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
