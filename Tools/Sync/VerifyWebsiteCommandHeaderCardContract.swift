import Foundation

enum WebsiteCommandHeaderCardContractError: Error, CustomStringConvertible {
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
        throw WebsiteCommandHeaderCardContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteCommandHeaderCardContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw WebsiteCommandHeaderCardContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw WebsiteCommandHeaderCardContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(text[start.lowerBound..<end.lowerBound])
}

func verifyHeader(_ text: String, name: String, endToken: String) throws {
    let header = try section(text, from: "private var websiteCommandHeader: some View", to: endToken)

    try requireContains(
        header,
        "VStack(alignment: .leading, spacing: 5)",
        "\(name) command header must be one slim editor header, not a large framed card."
    )
    try requireContains(
        header,
        "WebsiteInteriorHonestyPlanner.title",
        "\(name) command header must keep the saved website object visible."
    )
    try requireContains(
        header,
        ".lineLimit(1)",
        "\(name) command header title must not wrap in the first viewport."
    )
    try requireContains(
        header,
        ".minimumScaleFactor(0.78)",
        "\(name) command header title must shrink before wrapping."
    )
    try requireContains(
        header,
        "websiteCommandSubtitle",
        "\(name) command header must keep one plain subtitle in the first scan."
    )
    try require(
        !header.contains("websiteProtectionStateBadge") &&
            !header.contains("shouldShowWebsiteProtectionStateBadge"),
        "\(name) command header must keep the local blocking state out of the first scan."
    )
    try require(
        !header.contains("websiteLinkedDevicesCompactLine") &&
            !header.contains("shouldShowWebsiteLinkedDevicesCompactLine"),
        "\(name) command header must keep the Mac/iPhone relationship out of the first scan."
    )
    try requireContains(
        header,
        "websiteCommandSubtitle",
        "\(name) command header must use one plain subtitle instead of status chips."
    )
    try requireNotContains(
        header,
        "DesignSystem.Colors.backgroundCard.opacity(0.72)",
        "\(name) command header must not restore the old framed hero-card background."
    )
    try requireNotContains(
        header,
        ".strokeBorder(DesignSystem.Colors.borderSubtle",
        "\(name) command header must not restore bordered card chrome."
    )
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try verifyHeader(
        sharedWebsites,
        name: "Shared Websites",
        endToken: "private var shouldShowWebsitePolicyConflictResolutionCard: Bool"
    )
    try verifyHeader(
        macWebsites,
        name: "Mac Websites",
        endToken: "private var macWebsiteTrySiteMayOpen: Bool"
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Command Header Card",
            "Ledgers must record the Mobbin-backed Websites command header simplification."
        )
        try requireContains(
            ledger,
            "Website Slim Editor Header",
            "Ledgers must record the latest Mobbin-backed Websites slim editor header pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/3ad2ad02-3dd4-4a0a-8ad3-ca81a76256f0",
        "Mobbin references must cite the inspected Opal blocking status sheet."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "Mobbin references must cite the inspected Calm settings-row screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/flows/79ce4841-55da-4728-9ea4-29b3b162ba02",
        "Mobbin references must cite the inspected Opal setup flow."
    )

    print("Website slim editor header verified: iOS/shared and macOS Websites use an unframed first-scan header with a non-wrapping title, count, and plain subtitle.")
} catch {
    let message = "Website slim editor header verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
