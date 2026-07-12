import Foundation

enum FocusStartFriendlyProtectionCheckContractError: Error, CustomStringConvertible {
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
let focusStartCalmScreenshotPath = "scratch/qa/focus-start-opal-calm-20260625/iphone17-focus-saved-sites-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartFriendlyProtectionCheckContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartFriendlyProtectionCheckContractError.missingContract(message)
    }
}

func requireFileExists(_ path: String, _ message: String) throws {
    let url = root.appendingPathComponent(path)
    try require(FileManager.default.fileExists(atPath: url.path), message)
}

func markdownSection(_ source: String, header: String) throws -> String {
    guard let start = source.range(of: header) else {
        throw FocusStartFriendlyProtectionCheckContractError.missingContract("Missing markdown section: \(header)")
    }

    let remaining = source[start.upperBound..<source.endIndex]
    if let next = remaining.range(of: "\n## ") {
        return String(source[start.lowerBound..<next.lowerBound])
    }

    return String(source[start.lowerBound..<source.endIndex])
}

func run() throws {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let focusStartContract = try source("Tools/Sync/VerifyFocusStartSyncReadinessContract.swift")
    let macStartContract = try source("Tools/Sync/VerifyMacFocusStartReadinessContract.swift")
    let preparedCopyContract = try source("Tools/Sync/VerifyStartPreflightPreparedCopyContract.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let rejectedReferenceTerms = ["water" + "llama", "wter" + "llama"]

    func containsRejectedReference(_ source: String) -> Bool {
        let lowercasedSource = source.lowercased()
        return rejectedReferenceTerms.contains { lowercasedSource.contains($0) }
    }

    try require(
        focus.contains("private var focusSelectedProtectionLine: String") &&
            focus.contains("private var focusActiveProtectionLine: String") &&
            focus.contains("Text(remainingTimeString)") &&
            focus.contains("Text(focusHeroLine)") &&
            focus.contains("Text(\"Nothing selected\")") &&
            focus.contains("if hasFocusProtectionTargets { return \"Blocks selected.\" }") &&
            focus.contains("if isIOSSimulatorBuild { return \"Websites saved.\" }") &&
            focus.contains("if isIOSSimulatorBuild { return \"Websites saved\" }") &&
            focus.contains("return \"Start Focus\"") &&
            focus.contains("return \"\\(activeBlockedSiteCount) saved site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\")\"") &&
            focus.contains("return \"Saved for Mac and iPhone.\"") &&
            focus.contains("return \"Update Mac and iPhone.\"") &&
            focus.contains("return \"Turn on Safari to block sites.\"") &&
            focus.contains("return focusSelectedProtectionLine") &&
            focus.contains("ReFocusScreenTimeTargetIcon(") &&
            focus.contains("WebsiteFavicon(domain: domain") &&
            focus.contains("openFocusProtectionSummary") &&
            focus.contains("EmptyProtectionStartSheet(") &&
            !focus.contains("Text(\"Block together\")") &&
            !focus.contains("Text(\"Add a site once. Use it on Mac and iPhone.\")") &&
            !focus.contains("Use real iPhone") &&
            !focus.contains("return \"Use iPhone\"") &&
            !focus.contains("return \"Saved. Use iPhone to block.\"") &&
            !focus.contains("return \"Set Up iPhone\"") &&
            !focus.contains("Text(\"Preflight\")") &&
            !focus.contains("Text(\"Protection preflight\")") &&
            !focus.contains("Review the yellow rows before trusting protection.") &&
            contentView.contains("return \"Start Focus now.\"") &&
            contentView.contains("return \"Start Focus\"") &&
            contentView.contains("return \"Turn on Safari first.\""),
        "iOS Focus start must use Opal/Calm plain timer-first copy, real object icons, and repair copy only when setup is actually missing."
    )

    try require(
        macFocus.contains("private var macMetricStrip: some View") &&
            macFocus.contains("private var macHeroProtectionTargetText: String") &&
            macFocus.contains("return macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on Mac\"") &&
            macFocus.contains("return hasTimerProtectionTargets ? \"Start Focus\" : \"Choose what to block\"") &&
            macFocus.contains("if macWebsiteBlockingNeedsSetupForActiveSites { return \"Sites selected\" }") &&
            macFocus.contains("Chrome still opens until Mac is set up.") &&
            macFocus.contains("title: \"Time\"") &&
            macFocus.contains("title: \"Blocks\"") &&
            macFocus.contains("title: syncMetricTitle") &&
            macFocus.contains("EmptyProtectionStartSheet(") &&
            !macFocus.contains("localAppsLabel: \"Mac apps\"") &&
            !macFocus.contains(".confirmationDialog(\n            \"Start without blocking?\"") &&
            !macFocus.contains("return isTimerActive || macSetupAttention != nil || sessionIsStrict") &&
            !macFocus.contains("if !isTimerActive {\n                modeSelector") &&
            !macFocus.contains("modeSelector\n                macProtectionPreflightPanel") &&
            !macFocus.contains("Text(\"Mac protection preflight\")") &&
            !macFocus.contains("Review the yellow rows before trusting Mac protection."),
        "macOS Focus start must use Opal/Calm Time/Blocks/Sync rows and let setup own the first viewport before Start Focus appears."
    )

    try require(
            focusStartContract.contains("repair details stay hidden") &&
            focusStartContract.contains("focusNoticeTitle") &&
            macStartContract.contains("Time, Blocks, and Sync") &&
            preparedCopyContract.contains("Focus Start Opal Calm Session Language"),
        "Adjacent Focus start contracts must guard the simplified Focus start copy."
    )

    let referenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-25: Focus Start Opal Calm Session Language")
    try require(
            referenceSection.contains("[Start session](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)") &&
            referenceSection.contains("[Session player](https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5)") &&
            referenceSection.contains("Start Focus anytime.") &&
            !containsRejectedReference(referenceSection),
        "MOBBIN_REFERENCES.md must record the inspected Opal/Calm focus-start references and exclude rejected references."
    )

    let designSection = try markdownSection(designQA, header: "## 2026-06-25 Focus Start Opal Calm Session Language")
    let developmentSection = try markdownSection(developmentStatus, header: "### 2026-06-25 Focus Start Opal Calm Session Language")

    try require(
        designSection.contains("Focus Start Opal Calm Session Language") &&
            designSection.contains(focusStartCalmScreenshotPath) &&
            designSection.contains("VerifyFocusStartFriendlyProtectionCheckContract.swift") &&
            designSection.contains("Current direction: only Opal and Calm wording/design language was used for this pass.") &&
            !containsRejectedReference(designSection),
        "DESIGN_QA.md must record the Opal/Calm Focus start screenshot and verifier without rejected references."
    )

    try require(
        developmentSection.contains("Focus Start Opal Calm Session Language") &&
            developmentSection.contains("VerifyFocusStartFriendlyProtectionCheckContract.swift") &&
            developmentSection.contains(focusStartCalmScreenshotPath) &&
            !containsRejectedReference(developmentSection),
        "DEVELOPMENT_STATUS.md must record the Opal/Calm Focus start copy pass without rejected references."
    )

    try requireFileExists(
        focusStartCalmScreenshotPath,
        "Fresh iPhone simulator after screenshot must exist for the calm Focus start state."
    )

    for ledger in [mobbinReferences, designQA, developmentStatus, physicalQA] {
        try require(
            ledger.contains(focusStartCalmScreenshotPath) &&
                ledger.contains("VerifyFocusStartOpalCalmStartLanguageContract.swift"),
            "Mobbin, design, status, and physical QA ledgers must cite the fresh Focus start screenshot and Opal/Calm guardrail."
        )
    }

    print("Focus start friendly start verified: iOS and macOS use Opal/Calm start language, keep repair-only proof-honest copy, and document current screenshot evidence.")
}

do {
    try run()
} catch {
    let message = "Focus start friendly Protection check verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
