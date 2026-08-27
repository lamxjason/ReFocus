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

    let honesty = try source("ReFocus/Core/Models/FocusHeroHonestyPlanner.swift")
    try require(
        honesty.contains("if safariSetupNeeded") &&
            !honesty.contains("Saved sites are ready") &&
            !focus.contains("return \"Saved for Mac and iPhone.\""),
        "Focus honesty must keep saved sites from reading as blocked, and leftover Mac-and-iPhone claims must stay off Start."
    )

    let blockers = try source("ReFocus/Core/Models/FocusBlockersRowPlanner.swift")
    try require(
        blockers.contains("var accessibilityLabel") &&
            blockers.contains("isSessionActive"),
        "VoiceOver for the blockers row must follow session state, not leftover saved-as-blocked copy."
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
