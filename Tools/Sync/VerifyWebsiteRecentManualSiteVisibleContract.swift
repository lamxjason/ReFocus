import Foundation

enum WebsiteRecentManualSiteVisibleContractError: Error, CustomStringConvertible {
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
        throw WebsiteRecentManualSiteVisibleContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteRecentManualSiteVisibleContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw WebsiteRecentManualSiteVisibleContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw WebsiteRecentManualSiteVisibleContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw WebsiteRecentManualSiteVisibleContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func verifyWebsiteView(
    _ text: String,
    name: String,
    bodyEndToken: String,
    displayedWebsitesEndToken: String,
    listForEachToken: String
) throws {
    let body = try section(text, from: "var body: some View", to: bodyEndToken)
    try requireOrder(
        body,
        [
            "websiteCommandHeader",
            "addWebsiteSection",
            "if displayedWebsiteCount > 0",
            "websiteList"
        ],
        "\(name) must let users add first, then show counted saved sites as rows."
    )
    try require(
        !body.contains("emptyState") &&
            !body.contains("emptyPremiumSyncPrompt") &&
            !body.contains("websitePresetPacksSection"),
        "\(name) live Sites must not remount leftover empty Premium or starter packs."
    )
    try require(
        !body.contains("manualWebsiteAddedHandoffCard"),
        "\(name) must not duplicate a just-saved manual site with a separate receipt card once the saved row is visible."
    )

    let displayedWebsites = try section(text, from: "private var displayedWebsites: [BlockedWebsite]", to: displayedWebsitesEndToken)
    try requireOrder(
        displayedWebsites,
        [
            "let savedWebsites = websiteSyncManager.blockedWebsites",
            "recentlyAddedManualWebsiteDomain",
            "recentAlreadySaved",
            "BlockedWebsite(",
            "return [pendingWebsite] + savedWebsites"
        ],
        "\(name) must include an optimistic saved-site row when a recent domain is counted but not persisted yet."
    )

    try requireContains(
        text,
        "@State private var pendingManualWebsiteID = UUID()",
        "\(name) must keep the optimistic saved-site row identity stable across body renders."
    )
    try requireContains(
        text,
        "private var displayedWebsiteCount: Int {\n        displayedWebsites.count\n    }",
        "\(name) saved-site count must come from the same list that renders rows."
    )
    try requireContains(
        text,
        listForEachToken,
        "\(name) saved-site section must render the same optimistic list used by the count."
    )
}

func run() throws {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try verifyWebsiteView(
        sharedWebsites,
        name: "iOS Websites",
        bodyEndToken: "private var commandHeaderTopPadding",
        displayedWebsitesEndToken: "private var isIOSSimulatorBuild",
        listForEachToken: "ForEach(displayedWebsites)"
    )
    try verifyWebsiteView(
        macWebsites,
        name: "macOS Websites",
        bodyEndToken: "// MARK: - Network Extension Notice",
        displayedWebsitesEndToken: "// MARK: - Network Extension Notice",
        listForEachToken: "return displayedWebsites"
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Recent Manual Site Visible",
            "Ledgers must record the recent manual saved-site visibility guard."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58",
        "Mobbin references must cite the Opal block-list row hierarchy used for this guard."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "Mobbin references must cite the Calm settings-row reference used for the cross-device saved-site model."
    )

    print("Website recent manual site visibility verified: add-site stays first and counted saved sites render as rows before starter lists on iOS and macOS.")
}

do {
    try run()
} catch {
    let message = "Website recent manual site visibility verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
