import Foundation

enum WebsiteBrowserStillOpensPlainStateContractError: Error, CustomStringConvertible {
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
        throw WebsiteBrowserStillOpensPlainStateContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteBrowserStillOpensPlainStateContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw WebsiteBrowserStillOpensPlainStateContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw WebsiteBrowserStillOpensPlainStateContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(text[start.lowerBound..<end.lowerBound])
}

func verifyWebsiteSurface(_ text: String, name: String, browserToken: String) throws {
    let header = try section(text, from: "private var websiteCommandHeader: some View", to: "private var websiteProtectionStateBadge: some View")
    try requireNotContains(
        header,
        "shouldShowWebsiteLinkedDevicesCompactLine",
        "\(name) first viewport header must not show the Mac/iPhone relationship line before the add-site action."
    )
    try requireNotContains(
        header,
        "shouldShowWebsiteProtectionStateBadge",
        "\(name) first viewport header must not show a separate status chip before the add-site action."
    )

    let lineGate = try section(text, from: "private var shouldShowWebsiteLinkedDevicesCompactLine: Bool", to: "private var websiteProtectionBadgeColor")
    try requireContains(
        lineGate,
        "guard premiumManager.isPremium, supabaseManager.isAuthenticated else",
        "\(name) first viewport must not show the paid device line before the account can actually use it."
    )
    try requireContains(
        lineGate,
        "return deviceRegistry.hasRecentlySeenOtherDevice || websitePolicyProofIsReady",
        "\(name) first viewport must only show the device line after the other device is relevant."
    )

    let subtitle = try section(text, from: "private var websiteCommandSubtitle: String", to: "private var savedWebsiteBrowserOpenDetail: String")
    if name == "Mac Websites" {
        try requireContains(
            subtitle,
            "return savedWebsiteMacSetupDetail",
            "\(name) saved-but-not-blocking subtitle must lead with the setup action."
        )
    } else {
        try requireContains(
            subtitle,
            "return savedWebsiteBrowserOpenDetail",
            "\(name) saved-but-not-blocking subtitle must use the concrete browser-open state."
        )
    }
    try requireNotContains(
        subtitle,
        "return \"Saved. Chrome still opens.\"",
        "\(name) saved-but-not-blocking subtitle must not use vague not-blocked copy."
    )

    if name == "Mac Websites" {
        let setupDetail = try section(text, from: "private var savedWebsiteMacSetupDetail: String", to: "private var displayedWebsiteCount: Int")
        try requireContains(
            setupDetail,
            "Set up Mac to block it.",
            "\(name) saved-but-not-blocking helper must tell the user the next setup action."
        )
        try requireContains(
            text,
            "Chrome still opens.",
            "\(name) must keep the browser outcome in the supporting setup row."
        )
    } else {
        let browserDetail = try section(text, from: "private var savedWebsiteBrowserOpenDetail: String", to: "private var displayedWebsiteCount: Int")
        try requireContains(
            browserDetail,
            browserToken,
            "\(name) saved-but-not-blocking helper must name the browser that will still open."
        )
        try requireContains(
            browserDetail,
            "will still open it.",
            "\(name) saved-but-not-blocking helper must tell the user the saved site still opens."
        )
    }
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try verifyWebsiteSurface(sharedWebsites, name: "Shared Websites", browserToken: "let browserName = \"Chrome\"")
    try verifyWebsiteSurface(macWebsites, name: "Mac Websites", browserToken: "Chrome will still open it.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Browser Still Opens State",
            "Ledgers must record the Mobbin-backed saved-but-browser-still-opens simplification."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc",
        "Mobbin references must cite the inspected Opal setup gate."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the inspected WhatsApp linked devices pattern."
    )

    print("Website setup-first state verified: saved sites no longer look blocked before local setup, Mac setup leads with the action, and browser truth stays in the supporting row.")
} catch {
    let message = "Website browser-still-opens state verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
