import Foundation

enum PremiumAnnualCardScanCleanupError: Error, CustomStringConvertible {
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
        throw PremiumAnnualCardScanCleanupError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw PremiumAnnualCardScanCleanupError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumAnnualCardScanCleanupError.violation(message)
    }
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var start = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: start..<source.endIndex) else {
            throw PremiumAnnualCardScanCleanupError.violation(message)
        }
        start = range.upperBound
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let oneListContract = try source("Tools/StoreKit/VerifyPremiumOneWebsiteListBuyerPathContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/premium-annual-card-scan-cleanup-20260620/iphone17-paywall-after.png"

    try requireFile(screenshotPath)

    try require(
        paywall.contains("if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)") &&
            paywall.contains("WebsiteFaviconStack(") &&
            !paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98") &&
            !paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 92 : 118"),
        "The unpaid paywall must remove abstract hero chrome so the plan decision rises in the first viewport, while saved-site favicons remain available in setup rows."
    )

    try requireOrder(
        paywall,
        [
            "private var planHeaderRow: some View",
            "Text(\"Annual\")",
            "Text(annualPlanSummaryText)",
            "Text(\"$99/year\")",
            "private var annualPlanSummaryText: String",
            "struct PaywallValueStepList: View"
        ],
        "The fallback purchase card must read as a plan choice first, with device nuance demoted into one quiet value line."
    )

    try require(
            !paywall.contains("annualPlanBadgeText") &&
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            !paywall.contains("Same sites on Mac and iPhone. Apps stay on each device") &&
            paywall.contains("return \"Billed by Apple.\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !paywall.contains("return \"Same saved sites on Mac and iPhone.\"") &&
            !paywall.contains("ready for Mac and iPhone") &&
            !paywall.contains("return \"$99/year. Add sites once. Use one list on Mac and iPhone.\""),
        "Annual card copy must stay contextual for saved-site buyers without restoring a duplicate badge or another card title."
    )

    try require(
            oneListContract.contains("ReFocusSharedListObject(size: 84, tone: .synced") &&
            !oneListContract.contains("PaywallSyncValueStrip") &&
            oneListContract.contains("PaywallValueStepList") &&
            oneListContract.contains("return \\\"Block sites on Mac and iPhone\\\"") &&
            oneListContract.contains("return \\\"Add sites once. Use them on Mac and iPhone.\\\"") &&
            oneListContract.contains("\\\"Sites\\\", \\\"Add the pages you keep reopening.\\\"") &&
            oneListContract.contains("\\\"Devices\\\", \\\"Use them on Mac and iPhone.\\\"") &&
            oneListContract.contains("\\\"Focus\\\", \\\"Start Focus where you are.\\\"") &&
            !oneListContract.contains("Text(annualPlanBadgeText)") &&
            !oneListContract.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 92 : 118"),
        "The older one-website-list buyer-path contract must be aligned to the tighter annual-card design."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Annual Card Scan Cleanup") &&
                ledger.contains("VerifyPremiumAnnualCardScanCleanupContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a") &&
                ledger.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2"),
            "Development, design, Mobbin, and physical QA ledgers must record this paywall scan cleanup with screenshots and references."
        )
    }

    try require(
        physicalQA.contains("does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep StoreKit and signed-device proof boundaries explicit."
    )

    print("Premium annual-card scan cleanup verified: the paywall keeps one outcome headline, tightens the hero, turns the card into a plan choice, cites Mobbin, and preserves physical-proof boundaries.")
} catch {
    let message = "Premium annual-card scan cleanup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
