import Foundation

enum MacWebsiteOneTapBlockingStartError: Error, CustomStringConvertible {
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
        throw MacWebsiteOneTapBlockingStartError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsiteOneTapBlockingStartError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw MacWebsiteOneTapBlockingStartError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw MacWebsiteOneTapBlockingStartError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw MacWebsiteOneTapBlockingStartError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let primaryAction = try section(
        macWebsites,
        from: "private func runWebsiteBlockingTestPrimaryAction()",
        to: "@ViewBuilder"
    )
    try requireOrder(
        primaryAction,
        [
            "else if !networkManager.isEnabled",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "else if !premiumManager.isPremium"
        ],
        "Mac Websites primary action must turn on the Mac filter and continue into guarded Focus start instead of making the user discover a second tap."
    )

    let openProtectionTest = try section(
        macWebsites,
        from: "private func openProtectionTest(for domain: String)",
        to: "private var websiteBlockingTestRow"
    )
    try requireOrder(
        openProtectionTest,
        [
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "return",
            "guard blockEnforcementManager.isEnforcing else"
        ],
        "Mac saved-site test action must not stop at setup when the user's intent is to prove blocking."
    )

    try requireContains(
        macWebsites,
        "private func startFocusFromPresetHandoff()",
        "Mac Websites must keep the existing guarded focus-start route after setup succeeds."
    )
    try requireContains(
        macWebsites,
        "ReFocusDeepLinkKey.screen: \"start-session\"",
        "Mac Websites one-tap setup must continue through the existing Focus start deep link."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Mac Website One-Tap Blocking Start",
            "Status, design, Mobbin, and physical QA ledgers must record the Mac website one-tap blocking-start correction."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the Opal setup-to-start screen used for the one-tap blocking-start correction."
    )

    print("Mac Website one-tap blocking start verified: Mac-off website actions turn on the filter and continue into guarded Focus start, while physical Network Filter proof stays separate.")
} catch {
    let message = "Mac Website one-tap blocking start verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
