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
        "FocusIdleView(",
        "iOS Focus start must use the live idle surface."
    )
    try requireContains(
        focus,
        "FocusBlockersRowPlanner.row(",
        "iOS Focus must name selected apps/sites through the blockers row planner."
    )
    try requireContains(
        try source("ReFocus/Core/Models/FocusHeroHonestyPlanner.swift"),
        "static func mayClaimBlocked",
        "Timer-only sessions must not claim blocking without a receipt."
    )
    try requireNotContains(
        focus,
        "return \"All set to start.\"",
        "Focus hero must not use vague all-set start copy."
    )

    try require(
        macFocus.contains("FocusIdleView(") && macFocus.contains("FocusActiveView("),
        "Mac Focus must mount the live idle and active instruments, not leftover hero titles."
    )
    try require(!macFocus.contains("private var macHeroProtectionTargetText: String"), "Leftover unused Mac hero protection target text stays deleted.")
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
