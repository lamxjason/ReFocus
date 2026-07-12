import Foundation

enum FocusHeroSelectedProtectionCopyContractError: Error, CustomStringConvertible {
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

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusHeroSelectedProtectionCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusHeroSelectedProtectionCopyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        focus,
        "private var focusSelectedProtectionLine: String",
        "iOS/shared Focus hero must have a selected-protection line instead of generic all-set copy."
    )
    try requireContains(
        focus,
        "return \"\\(focusHeroProtectionTargetText) selected.\"",
        "iOS/shared Focus hero must name selected apps/sites before Start Focus."
    )
    try requireContains(
        focus,
        "private var focusActiveProtectionLine: String",
        "iOS/shared active Focus hero must distinguish active blocking from timer-only sessions."
    )
    try requireContains(
        focus,
        "Timer running. Nothing is blocked.",
        "Timer-only sessions must not claim blocking."
    )
    try requireNotContains(
        focus,
        "return \"All set to start.\"",
        "Focus hero must not use vague all-set start copy."
    )

    try requireContains(
        macFocus,
        "return hasTimerProtectionTargets ? \"Start Focus\" : \"Choose what to block\"",
        "Mac Focus hero must replace inactive Ready with an action-oriented state."
    )
    try requireContains(
        macFocus,
        "private var macHeroProtectionTargetText: String",
        "Mac Focus hero must name the selected protection target."
    )
    try requireContains(
        macFocus,
        "if macWebsiteBlockingNeedsSetupForActiveSites { return \"Sites selected.\" }",
        "Mac Focus hero must name selected sites before setup."
    )
    try requireContains(
        macFocus,
        "return \"Chrome still opens.\"",
        "Mac Focus hero must keep the signed-runtime browser boundary visible before setup."
    )
    try requireNotContains(
        macFocus,
        "return isTimerActive ? \"Blocking now\" : \"Ready\"",
        "Mac Focus hero must not fall back to generic Ready copy."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Focus Hero Selected Protection Copy",
            "Ledgers must record the Mobbin-backed Focus hero selected-protection pass."
        )
    }
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the inspected Opal start-session setup screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4",
        "Mobbin references must cite the inspected Opal active-session screen."
    )

    print("Focus hero selected-protection copy verified: Start surfaces name selected blockers, active sessions do not overclaim timer-only blocking, and Mac keeps the Chrome setup boundary visible.")
} catch {
    let message = "Focus hero selected-protection copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
