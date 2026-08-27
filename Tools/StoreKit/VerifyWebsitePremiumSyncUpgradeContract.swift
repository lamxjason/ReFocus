import Foundation

enum WebsitePremiumSyncUpgradeContractError: Error, CustomStringConvertible {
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
        throw WebsitePremiumSyncUpgradeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePremiumSyncUpgradeContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsitePremiumSyncUpgradeContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsitePremiumSyncUpgradeContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let premiumPaywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for (name, text) in [("iOS Websites", iosWebsites), ("macOS Websites", macWebsites)] {
        try require(
            !text.contains("emptyPremiumSyncPrompt") &&
                !text.contains("Add sites once. They appear on Mac and iPhone."),
            "\(name) must not remount leftover empty Premium chrome that claims Mac and iPhone."
        )
        try require(!text.contains("private static let emptyPremiumPreviewDomains = ["), "\(name) must not keep fake starter website domains.")
    }

    try require(
            premiumPaywall.contains("Text(\"App Store\")") &&
            premiumPaywall.contains("premiumPurchaseNextStepPreviewText") &&
            premiumPaywall.contains("Billed by Apple.") &&
            premiumPaywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            !premiumPaywall.contains("Checkout stays in the App Store.") &&
            !iosWebsites.contains("Apps are chosen on each device.") &&
            !macWebsites.contains("Apps are chosen on each device."),
        "Paid setup must keep the honest distinction that app choices stay per-device while websites are the paid shared value, without forcing that boundary into the Websites first-scan row."
    )

    try require(
        contentView.contains("\"websites-unpaid\", \"website-unpaid\", \"websites-empty-unpaid\", \"website-empty-unpaid\"") &&
            contentView.contains("prepareUnpaidPaywallPreviewForQA()") &&
            contentView.contains("openBlocksRoute(.websites)") &&
            contentView.contains("selectedSectionRaw = MacSection.websites.rawValue"),
        "QA routing must expose an unpaid Websites state on iOS and macOS so the first-viewport upgrade row is screenshot-verifiable."
    )

    try require(
        !designSystem.contains("struct ReFocusTogetherSetupCard") &&
            !designSystem.contains("title: String = \"Mac and iPhone\""),
        "Leftover Together setup card must stay gone. Paid Mac and iPhone copy lives on the paywall, not a default leftover title."
    )

    for ledger in [mobbinReferences, designQA, developmentStatus, physicalQA] {
        try requireContains(ledger, "Website Empty Premium Row Opal Calm", "Ledgers must record the current Opal/Calm empty paid Websites row pass.")
        try requireContains(ledger, "VerifyWebsitePremiumSyncUpgradeContract.swift", "Ledgers must mention the verifier protecting this pass.")
        try requireContains(ledger, "scratch/qa/websites-empty-premium-row-opal-calm-20260625/iphone17-websites-empty-premium-row-after.png", "Ledgers must record the current screenshot evidence.")
        try requireContains(ledger, "https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f", "Ledgers must cite the inspected Opal block-list reference.")
        try requireContains(ledger, "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33", "Ledgers must cite the inspected Calm settings-list reference.")
    }

    try requireContains(
        physicalQA,
        "This pass does **not** prove StoreKit purchase",
        "Physical QA must keep StoreKit and runtime proof boundaries explicit for the empty paid prompt pass."
    )

    print("Website premium sync upgrade prompt verified: iOS and macOS sell paid cross-device websites with one quiet device-pair mark and current Opal/Calm evidence.")
}

do {
    try run()
} catch {
    let message = "Website premium sync upgrade verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
