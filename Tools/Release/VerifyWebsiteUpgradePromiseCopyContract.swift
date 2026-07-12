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

    let websiteTogetherTitle = try section(
        websiteList,
        from: "private var websiteTogetherTitle: String",
        to: "private var websiteTogetherSubtitle: String"
    )
    let websiteTogetherSubtitle = try section(
        websiteList,
        from: "private var websiteTogetherSubtitle: String",
        to: "private var currentDeviceSetupIcon"
    )
    let emptyPrompt = try section(
        websiteList,
        from: "private var emptyPremiumSyncPrompt: some View",
        to: "private var emptyState: some View"
    )
    let macWebsiteTogetherTitle = try section(
        macWebsites,
        from: "private var websiteTogetherTitle: String",
        to: "private var websiteTogetherSubtitle: String"
    )
    let macWebsiteTogetherSubtitle = try section(
        macWebsites,
        from: "private var websiteTogetherSubtitle: String",
        to: "private var otherDeviceStatusDetail"
    )
    let macEmptyPrompt = try section(
        macWebsites,
        from: "private var emptyPremiumSyncPrompt: some View",
        to: "private var emptyState: some View"
    )

    try requireFile(screenshot)

    for sourceText in [websiteList, macWebsites] {
        try require(
                !sourceText.contains("Use them on Mac and iPhone.") &&
                !sourceText.contains("Use this list on Mac and iPhone.") &&
                !sourceText.contains("Upgrade once to use these sites on Mac and iPhone.") &&
                !sourceText.contains("Upgrade once. Websites share") &&
                !sourceText.contains("One list for both."),
            "Website screens must not regress to the old vague or technical upgrade copy."
        )
    }

    try require(
        websiteTogetherTitle.contains("if !premiumManager.isPremium { return \"Saved sites\" }") &&
            macWebsiteTogetherTitle.contains("if !premiumManager.isPremium { return \"Saved sites\" }"),
        "The unpaid Websites command row must lead with the simple saved-sites object."
    )
    try require(
        websiteTogetherSubtitle.contains("return \"Saved sites on Mac and iPhone.\"") &&
            macWebsiteTogetherSubtitle.contains("return \"Saved sites on Mac and iPhone.\""),
        "The Websites command row must explain the cross-device value in one short line."
    )
    try require(
            emptyPrompt.contains("Image(systemName: ReFocusIconography.Website.devicePair)") &&
            emptyPrompt.contains("Text(\"Mac and iPhone\")") &&
            emptyPrompt.contains("Text(\"Add sites once. They appear on Mac and iPhone.\")") &&
            emptyPrompt.contains("Text(\"See plan\")") &&
            emptyPrompt.contains(".accessibilityLabel(\"Mac and iPhone. Add sites once. They appear on Mac and iPhone. See plan.\")") &&
            macEmptyPrompt.contains("Image(systemName: ReFocusIconography.Website.devicePair)") &&
            macEmptyPrompt.contains("Text(\"Mac and iPhone\")") &&
            macEmptyPrompt.contains("Text(\"Add sites once. They appear on Mac and iPhone.\")") &&
            macEmptyPrompt.contains("Text(\"See plan\")") &&
            macEmptyPrompt.contains(".accessibilityLabel(\"Mac and iPhone. Add sites once. They appear on Mac and iPhone. See plan.\")") &&
            !emptyPrompt.contains("ReFocusSharedListObject") &&
            !macEmptyPrompt.contains("ReFocusSharedListObject"),
        "The empty Websites paid row must stay Opal/Calm-simple: one device-pair mark, one value line, one calm action, and no decorative repeated object."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Website Empty Premium Row Opal Calm") &&
                ledger.contains("VerifyWebsiteUpgradePromiseCopyContract.swift") &&
                ledger.contains(screenshot) &&
                ledger.contains("https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f") &&
                ledger.contains("https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33"),
            "All ledgers must record the Website empty premium row pass, screenshot, verifier, and Opal/Calm Mobbin references."
        )
    }

    try require(
        physicalQA.contains("physical blocking and live sync proof still blocked"),
        "Physical QA must keep simulator copy proof separate from real blocking and sync proof."
    )

    print("Website upgrade promise copy verified: Websites keeps the command-row promise and uses the calmer Mac and iPhone paid row, with Mobbin and screenshot evidence ledgered.")
} catch {
    let message = "Website upgrade promise copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
