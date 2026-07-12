import Foundation

enum FocusSavedSiteTruthCopyContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/focus-opal-calm-first-run-20260625/iphone17-focus-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusSavedSiteTruthCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusSavedSiteTruthCopyContractError.missingContract(message)
    }
}

func requireFile(_ path: String, _ message: String) throws {
    let url = root.appendingPathComponent(path)
    try require(FileManager.default.fileExists(atPath: url.path), message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusSavedSiteTruthCopyContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw FocusSavedSiteTruthCopyContractError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let friendlyFocusVerifier = try source("Tools/Sync/VerifyFocusStartFriendlyProtectionCheckContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let topSubtitle = try section(focus, from: "private var focusTopBarSubtitle: String", to: "private var syncStatusButton: some View")
    try require(
        topSubtitle.contains("if activeBlockedSiteCount > 0 && needsSafariWebsiteBlockingSetup") &&
            topSubtitle.contains("return \"Websites saved.\"") &&
            topSubtitle.contains("return \"Turn on Safari to block.\"") &&
            topSubtitle.contains("return \"Blocks selected.\"") &&
            !topSubtitle.contains("return \"Sites saved.\""),
        "Focus top subtitle must separate saved websites from actual local blocking."
    )

    let heroSubtitle = try section(focus, from: "private var heroSubtitle: String", to: "private var scheduleMetricValue: String")
    try require(
        heroSubtitle.contains("if needsSafariWebsiteBlockingSetup") &&
            heroSubtitle.contains("return \"Websites saved\"") &&
            heroSubtitle.contains("return \"Turn on Safari to block\"") &&
            !heroSubtitle.contains("return \"Saved sites are ready\"") &&
            !heroSubtitle.contains("return \"Sites saved\""),
        "Focus hero subtitle must keep simulator copy calm while real iPhone setup still names Safari."
    )

    let accessibilityLabel = try section(focus, from: "private var focusProtectionAccessibilityLabel: String", to: "private var focusSetupWebsiteListRow: some View")
    try require(
        accessibilityLabel.contains("if needsSafariWebsiteBlockingSetup") &&
            accessibilityLabel.contains("return \"\\(focusProtectionSummaryText). \\(focusProtectionActionLabel).\"") &&
            accessibilityLabel.contains("isTimerActive ? \"Blocking\" : \"Selected\""),
        "VoiceOver must not announce saved-only website rows as blocking."
    )

    try require(
        friendlyFocusVerifier.contains("Websites saved") &&
            !friendlyFocusVerifier.contains("Saved sites are ready"),
        "Adjacent Focus first-scan verifier must protect the new saved-site truth copy."
    )

    try requireFile(screenshotPath, "Fresh iPhone 17 saved-site Focus screenshot must exist.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Focus Saved-Site Truth Copy") &&
                ledger.contains("Focus First Run Opal Calm Session Copy") &&
                ledger.contains("VerifyFocusSavedSiteTruthCopyContract.swift") &&
                ledger.contains("iphone17-focus-after.png") &&
                ledger.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
                ledger.contains("https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02"),
            "Ledgers must record this Focus saved-site truth pass with Mobbin references and screenshot proof."
        )
    }

    try require(
        physicalQA.contains("does **not** prove real Screen Time shields") &&
            physicalQA.contains("Safari Content Blocker enforcement") &&
            physicalQA.contains("signed macOS Network Filter"),
        "Physical QA must keep the signed-device blocking boundary explicit."
    )

    print("Focus saved-site truth copy verified: saved websites no longer read as blocking, simulator copy stays calm, and evidence is ledgered.")
} catch {
    let message = "Focus saved-site truth copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
