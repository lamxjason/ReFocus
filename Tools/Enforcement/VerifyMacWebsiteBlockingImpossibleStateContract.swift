import Foundation

enum MacWebsiteBlockingImpossibleStateContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected Mac website blocking impossible-state contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacWebsiteBlockingImpossibleStateContractError.missingFile(relativePath)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw MacWebsiteBlockingImpossibleStateContractError.missingPattern(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func run() throws {
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try requireContains(
        macWebsites,
        "private var macBlockingSetupActionTitle: String",
        "Mac Websites setup row must use one state-derived action label instead of always saying Turn on."
    )
    try requireContains(
        macWebsites,
        "if macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "Mac Websites must send impossible signed-build states to Set up Mac."
    )
    try requireContains(
        macWebsites,
        "if macBlockingNeedsSignedBuild { return \"Set up Mac\" }\n        return networkManager.isEnabled ? \"On\" : \"Set up\"",
        "Mac Websites scope chips must not shorten the fix action to vague `Fix` copy."
    )
    try requireContains(
        macWebsites,
        "return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\"",
        "Mac Websites must use a short Turn on Mac action when macOS can actually enable the filter."
    )
    try requireContains(
        macWebsites,
        "return \"Set up Mac\"",
        "Mac Websites must lead signed-build setup states with one clear setup title instead of using failure copy as the headline."
    )
    try requireContains(
        macWebsites,
        "return \"Chrome still opens.\"",
        "Mac Websites must explain the signed ReFocus requirement without Network Extension jargon."
    )
    try requireContains(
        macWebsites,
        "if !networkManager.isEnabled { return nil }\n        if !blockEnforcementManager.isEnforcing { return nil }\n        return \"Try site\"",
        "Saved website rows must stay informational until blocking is active; the global row owns Set up Mac, Turn on, and Start."
    )

    try requireContains(
        macFocus,
        "Set up Mac",
        "Mac Focus must match the action-first signed-build wording from the Websites tab."
    )
    try requireContains(
        macFocus,
        "Chrome still opens.",
        "Mac Focus must keep the same plain-language enforcement failure copy."
    )

    for ledger in [developmentStatus, designQA, physicalQA] {
        try requireContains(
            ledger,
            "Mac Website Blocking Impossible State",
            "Development, design, and physical QA ledgers must record the signed-build impossible-state fix."
        )
        try requireContains(
            ledger,
            "Premium Diagnostic Icon And Fix Label",
            "Development, design, and physical QA ledgers must record the `Fix Mac` label consistency pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "Mac Website Blocking Impossible State",
        "Mobbin references must record the reference pass for the signed-build impossible-state fix."
    )
    try requireContains(
        mobbinReferences,
        "Premium Diagnostic Icon And Fix Label",
        "Mobbin references must record the `Fix Mac` label consistency pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/0e07e3ed-753e-4593-8680-2de04517f4e2",
        "Mobbin references must cite the inspected Opal permission/setup reference."
    )

    print("Mac website blocking impossible state verified: unsigned builds lead with Set up Mac, keep Chrome-still-opens detail, and saved-site rows stay informational until blocking is active.")
}

do {
    try run()
} catch {
    let message = "Mac website blocking impossible state verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
