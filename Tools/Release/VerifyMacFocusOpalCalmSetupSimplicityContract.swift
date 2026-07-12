import Foundation

enum MacFocusOpalCalmSetupSimplicityContractError: Error, CustomStringConvertible {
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
        throw MacFocusOpalCalmSetupSimplicityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusOpalCalmSetupSimplicityContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(macFocus, #"Text(macFocusHeaderSubtitle)"#, "Mac Focus header should use state-specific plain copy.")
    try requireContains(macFocus, #"if macWebsiteBlockingNeedsSetupForActiveSites { return "Sites selected." }"#, "Mac Focus setup header should lead with the selected blocker state, not repeat setup.")
    try requireContains(macFocus, #"if shouldShowMacHeroSyncSummary {"#, "Mac Focus should be able to remove the extra side summary when setup already owns the state.")
    try requireContains(macFocus, #"private var shouldShowMacHeroSyncSummary: Bool"#, "Mac Focus needs a focused rule for hiding duplicate setup rows.")
    try requireContains(macFocus, #"!macWebsiteBlockingNeedsSetupForActiveSites"#, "Mac Focus should hide the side summary while Mac setup is the primary action.")
    try requireContains(macFocus, #"if macWebsiteBlockingNeedsSetupForActiveSites { return "Sites selected" }"#, "Mac Focus setup state title should describe the selected objects.")
    try requireContains(macFocus, #"Chrome still opens until Mac is set up."#, "Mac Focus setup detail should explain the blocker truth once.")
    try requireContains(macFocus, #"Turn on Mac before Focus can block sites."#, "Mac Focus non-signed setup detail should be plain and direct.")
    try requireContains(macFocus, #"return macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on Mac""#, "The primary action should own the Mac setup language.")
    try requireNotContains(macFocus, #"Sites are saved. Chrome still opens."#, "Mac Focus should not repeat saved/setup status in several places.")
    try requireNotContains(macFocus, #"Sites are saved. Turn on Mac once."#, "Mac Focus should not use wordy saved/setup copy.")

    let ledgerNeedles = [
        "Mac Focus Opal Calm Setup Simplicity",
        "VerifyMacFocusOpalCalmSetupSimplicityContract.swift",
        "focus-saved-sites-setup-simple-macos.png",
        "Chrome still opens until Mac is set up.",
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "https://mobbin.com/screens/c94af1d1-8917-4a10-933e-ba5579871620",
        "https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5",
        "https://mobbin.com/screens/69f9636a-92c3-4730-b7fa-41f62a4626cf",
        "This pass does **not** prove"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Mac Focus Opal/Calm setup simplicity pass.")
        }
    }

    print("Mac Focus Opal/Calm setup simplicity verified: setup appears once as the primary action, with one blocker truth line.")
} catch {
    let message = "Mac Focus Opal/Calm setup simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
