import Foundation

enum FocusStartOpalCalmStartLanguageContractError: Error, CustomStringConvertible {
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
let afterScreenshotPath = "scratch/qa/focus-start-opal-calm-20260625/iphone17-focus-saved-sites-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartOpalCalmStartLanguageContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartOpalCalmStartLanguageContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartOpalCalmStartLanguageContractError.missingFile(path)
    }
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let activeStartSources = [focus, contentView]
    let rejectedPhrases = [
        "Ready for a one-minute app-blocking test.",
        "Start a one-minute app-blocking test.",
        "Your blockers are ready for a quick test.",
        "Start here. Use them on Mac when you are ready.",
        "Start here. Use them on iPhone when you are ready.",
        "Start here. Add Mac later.",
        "Start here. Add iPhone later.",
        "Finish Mac and iPhone setup after this test.",
        "Choose which saved sites to keep before using them on Mac and iPhone.",
        "Start Focus, then try a saved site.",
        "Start Focus, then try one saved website.",
        "These are the blockers Focus will use.",
        "These sites can be used on Mac and iPhone."
    ]

    for phrase in rejectedPhrases {
        try require(
            !activeStartSources.contains { $0.contains(phrase) },
            "Active Focus/onboarding copy must not contain stale setup/test phrase: \(phrase)"
        )
    }

    try require(
        focus.contains("if hasFocusProtectionTargets { return \"Blocks selected.\" }") &&
            focus.contains("if isIOSSimulatorBuild { return \"Websites saved.\" }") &&
            focus.contains("return \"Start Focus\"") &&
            focus.contains("return \"\\(activeBlockedSiteCount) saved site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\")\"") &&
            focus.contains("return \"Saved\"") &&
            focus.contains("return \"Saved for Mac and iPhone.\"") &&
            focus.contains("return \"Update Mac and iPhone.\""),
        "Focus start must use one calm ready state, one Start Focus action, saved-site count copy, and simple device-match repair language."
    )

    try require(
            contentView.contains("return \"Start Focus now.\"") &&
            contentView.contains("return \"Start Focus anytime.\"") &&
            contentView.contains("return \"Selected for Focus.\"") &&
            contentView.contains("Start Focus on Mac.") &&
            contentView.contains("return \"Turn on Safari first.\"") &&
            contentView.contains("return \"Start here. Mac can wait.\"") &&
            contentView.contains("return \"Start here. iPhone can wait.\"") &&
            contentView.contains("Update saved sites") &&
            contentView.contains("return \"Start Focus\"") &&
            contentView.contains("return \"Sign in once.\""),
        "Onboarding ready states must avoid test/setup narration and use the same plain Opal/Calm start language on iOS and macOS."
    )

    try requireFile(afterScreenshotPath)

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Focus Start Opal Calm Session Language") &&
                ledger.contains(afterScreenshotPath) &&
                ledger.contains("VerifyFocusStartOpalCalmStartLanguageContract.swift") &&
                ledger.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
                ledger.contains("https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5"),
            "Design/status/Mobbin/physical QA ledgers must cite the Opal/Calm Focus start pass, screenshot, and guardrail."
        )
    }

    try require(
        physicalQA.contains("does **not** prove physical Screen Time app shielding") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep the signed-device blocking and live-sync boundary explicit."
    )

    print("Focus Start Opal/Calm language verified: start state is calm, one-action, source-honest, and ledgered with screenshot evidence.")
} catch {
    let message = "Focus Start Opal/Calm language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
