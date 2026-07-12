import Foundation

enum FocusStartIPhoneTestCopyContractError: Error, CustomStringConvertible {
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
        throw FocusStartIPhoneTestCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartIPhoneTestCopyContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartIPhoneTestCopyContractError.missingContract(message)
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
    let visualLife = try source("Tools/Sync/VerifyFocusStartVisualLifeContract.swift")
    let simulatorCopy = try source("Tools/Enforcement/VerifySimulatorBlockingHandoffPlainCopyContract.swift")
    let safariGate = try source("Tools/Enforcement/VerifyFocusStartSafariSetupGateContract.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(focus, "return \"Start Focus\"", "Focus simulator saved-site primary action must stay Start Focus, not QA handoff copy.")
    try requireContains(focus, "return \"Websites saved.\"", "Focus simulator top proof copy must keep saved state clear.")
    try requireContains(focus, "return \"Start Focus anytime.\"", "Focus simulator supporting copy must stay calm and action-led without ready wording.")
    try requireContains(focus, "return \"Websites saved\"", "Focus simulator compact notice must stay calm and avoid device-handoff wording.")
    try requireContains(focus, "return \"Turn on Safari\"", "Real iPhone saved-site setup must keep the literal Safari setup action.")
    try requireContains(focus, "performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)", "Simulator saved-site start must actually start the Focus session UI instead of routing to diagnostics.")
    try requireContains(focus, "private func performSimulatorSavedSitesStart(allowEmptyProtection: Bool)", "Simulator saved-site start must keep a named honest bypass for the physical Safari setup gate.")
    try requireNotContains(focus, "return \"Test on iPhone\"", "Focus simulator primary action must not return to QA handoff copy.")
    try requireNotContains(focus, "Set up on iPhone", "Focus simulator copy must not sound like the user is on the wrong device.")
    try requireNotContains(focus, "Set up blocking on your iPhone.", "Focus simulator detail must not return to setup-heavy wording.")
    try requireNotContains(focus, "Preview saves sites. iPhone turns blocking on.", "Focus simulator detail must not return to preview/turns-on wording.")

    for verifier in [visualLife, simulatorCopy, safariGate] {
        try requireContains(verifier, "Start Focus", "Adjacent Focus start verifiers must enforce the primary Start Focus copy.")
        try requireContains(verifier, "Websites saved.", "Adjacent Focus start verifiers must enforce the plain saved-sites proof copy.")
        try requireContains(verifier, "Start Focus anytime.", "Adjacent Focus start verifiers must enforce the calm action-led saved-site copy.")
    }

    let screenshotPath = "scratch/qa/focus-opal-calm-first-run-20260625/iphone17-focus-after.png"
    try requireFile(screenshotPath)

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Focus First Run Opal Calm Session Copy", "All ledgers must record this Focus first-viewport copy pass.")
        try requireContains(ledger, "iphone17-focus-after.png", "All ledgers must record the updated Focus screenshot evidence.")
        try requireContains(ledger, "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f", "All ledgers must cite the inspected Opal start-session reference.")
        try requireContains(ledger, "https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02", "All ledgers must cite the inspected Calm session-start reference.")
    }

    try requireContains(physicalQA, "does **not** prove real Screen Time shields", "Physical QA must keep the real-device proof boundary visible.")
    try requireContains(physicalQA, "physical runtime proof still blocked", "Physical QA must not overclaim live blocking or sync.")

    print("Focus simulator start copy verified: simulator saved-site copy says Websites saved and Start Focus anytime, real iPhone keeps Turn on Safari, adjacent contracts and ledgers are aligned.")
} catch {
    let message = "Focus simulator start copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
