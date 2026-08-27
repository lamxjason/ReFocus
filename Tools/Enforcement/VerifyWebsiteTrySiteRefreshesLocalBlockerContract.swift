import Foundation

enum WebsiteTrySiteRefreshesLocalBlockerContractError: Error, CustomStringConvertible {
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
        throw WebsiteTrySiteRefreshesLocalBlockerContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteTrySiteRefreshesLocalBlockerContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw WebsiteTrySiteRefreshesLocalBlockerContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw WebsiteTrySiteRefreshesLocalBlockerContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw WebsiteTrySiteRefreshesLocalBlockerContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func verifyTrySiteFlow(_ source: String, name: String, openToken: String, receiptGuard: String) throws {
    let openProtectionTest = try section(
        source,
        from: "private func openProtectionTest(for domain: String)",
        to: "private var savedWebsiteRowStatus"
    )

    try requireContains(
        openProtectionTest,
        "await networkManager.loadFilterConfiguration()",
        "\(name) must refresh macOS Network Filter state before opening a saved site."
    )

    try requireOrder(
        openProtectionTest,
        [
            "Task { @MainActor in",
            "await networkManager.loadFilterConfiguration()",
            "guard !macBlockingNeedsSignedBuild else",
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            receiptGuard,
            "startFocusFromWebsiteSyncStatus()",
            openToken
        ],
        "\(name) Try site must refresh live blocker state, repair Mac setup, require active Focus, and only then open the domain."
    )
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try verifyTrySiteFlow(
        sharedWebsites,
        name: "Shared Websites",
        openToken: "NSWorkspace.shared.open(url)",
        receiptGuard: "guard isCurrentWebsiteProtectionVerified else"
    )
    try verifyTrySiteFlow(
        macWebsites,
        name: "Mac Websites",
        openToken: "NSWorkspace.shared.open(url)",
        receiptGuard: "guard macWebsiteTrySiteMayOpen else"
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Try Site Refreshes Mac Blocker",
            "All ledgers must record the stale-filter guard for saved-site try actions."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/4aaa3151-44d3-48ad-a506-2a493cdced98",
        "Mobbin references must cite the Opal block-list setup screen used for this guard."
    )

    print("Website Try Site refresh contract verified: saved-site proof actions refresh Mac blocker state before opening a domain.")
} catch {
    let message = "Website Try Site refresh contract failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
