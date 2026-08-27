import Foundation

enum WebsiteUpgradePromiseCopyContractError: Error, CustomStringConvertible {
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
let screenshot = "scratch/qa/websites-empty-premium-row-opal-calm-20260625/iphone17-websites-empty-premium-row-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteUpgradePromiseCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw WebsiteUpgradePromiseCopyContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteUpgradePromiseCopyContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteUpgradePromiseCopyContractError.violation("Missing section start: \(start)")
    }
    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw WebsiteUpgradePromiseCopyContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(rest[..<endRange.lowerBound])
}

do {
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let liveIOSHeader = try section(
        websiteList,
        from: "private var websiteCommandHeader: some View",
        to: "private var shouldShowWebsitePolicyConflictResolutionCard"
    )
    let liveMacHeader = try section(
        macWebsites,
        from: "private var websiteCommandHeader: some View",
        to: "private var macWebsiteTrySiteMayOpen"
    )
    let liveIOSBody = try section(
        websiteList,
        from: "var body: some View",
        to: "private var websiteCommandHeader"
    )
    let liveMacBody = try section(
        macWebsites,
        from: "var body: some View",
        to: "private var websiteCommandHeader"
    )

    for sourceText in [websiteList, macWebsites] {
        try require(
                !sourceText.contains("Use them on Mac and iPhone.") &&
                !sourceText.contains("Use this list on Mac and iPhone.") &&
                !sourceText.contains("Upgrade once to use these sites on Mac and iPhone.") &&
                !sourceText.contains("Upgrade once. Websites share") &&
                !sourceText.contains("One list for both.") &&
                !sourceText.contains("websiteTogetherTitle") &&
                !sourceText.contains("websiteTogetherSubtitle") &&
                !sourceText.contains("websiteTogetherPrimaryActionTitle") &&
                !sourceText.contains("openWebsiteTogetherPrimaryAction"),
            "Website screens must not remount leftover together copy that sells Mac and iPhone."
        )
    }

    try require(
        liveIOSHeader.contains("WebsiteInteriorHonestyPlanner") &&
            liveMacHeader.contains("WebsiteInteriorHonestyPlanner") &&
            !liveIOSHeader.contains("Mac and iPhone") &&
            !liveMacHeader.contains("Mac and iPhone"),
        "Live Sites header must stay the honesty planner, not leftover together copy."
    )
    try require(
        !liveIOSBody.contains("websiteTogetherNotice") &&
            !liveMacBody.contains("websiteTogetherNotice") &&
            !websiteList.contains("emptyPremiumSyncPrompt") &&
            !macWebsites.contains("emptyPremiumSyncPrompt") &&
            !websiteList.contains("Add sites once. They appear on Mac and iPhone.") &&
            !macWebsites.contains("Add sites once. They appear on Mac and iPhone."),
        "Sites must not remount leftover together or empty Premium chrome that claims Mac and iPhone."
    )

    try require(
        physicalQA.contains("physical blocking and live sync proof still blocked"),
        "Physical QA must keep simulator copy proof separate from real blocking and sync proof."
    )

    print("Website upgrade promise copy verified: leftover together copy is gone; live Sites stays header, add, list, and mismatch.")
} catch {
    let message = "Website upgrade promise copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
