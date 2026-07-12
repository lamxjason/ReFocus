import Foundation

enum PremiumPaywallPurchaseLanguageContractError: Error, CustomStringConvertible {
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

let screenshotPath = "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-paywall-unpaid.png"
let opalAnnualReferencePath = "scratch/qa/paywall-opal-calm-audit-20260625/mobbin/opal-annual.jpg"
let opalOptionReferencePath = "scratch/qa/paywall-opal-calm-audit-20260625/mobbin/opal-option.jpg"
let calmAnnualReferencePath = "scratch/qa/paywall-opal-calm-audit-20260625/mobbin/calm-annual.jpg"
let calmSubscriptionReferencePath = "scratch/qa/paywall-opal-calm-audit-20260625/mobbin/calm-subscription.jpg"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumPaywallPurchaseLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumPaywallPurchaseLanguageContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallPurchaseLanguageContractError.violation(message)
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for path in [screenshotPath, opalAnnualReferencePath, opalOptionReferencePath, calmAnnualReferencePath, calmSubscriptionReferencePath] {
        try requireFile(path)
    }

    try require(
        paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            paywall.contains("return \"Billed by Apple.\"") &&
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            paywall.contains("Text(\"App Store\")") &&
            paywall.contains("Text(\"$99/year\")") &&
            paywall.contains("private var purchaseButtonTitle: String") &&
            paywall.contains("return \"Subscribe for $99/year\""),
        "Premium paywall must use a direct plan/App Store language path: See yearly plan fallback, Subscribe when StoreKit loads, and one short billing note."
    )

    for staleCopy in [
        "See $99/year plan",
        "Sign in once. Your sites appear on Mac and iPhone.",
        "Sign in once. Your sites appear on Mac and iPhone.",
        "return \"Sign in once.\"",
        "Text(\"Then\")",
        "After purchase, sign in to sync.",
        "ready for Mac and iPhone",
        "Saved sites block on Mac and iPhone.",
        "Text(\"After\")"
    ] {
        try require(
            !paywall.contains(staleCopy),
            "Premium paywall source must not contain stale purchase copy: \(staleCopy)"
        )
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Paywall Opal Calm Annual Decision") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
                ledger.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518") &&
                ledger.contains("https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9") &&
                ledger.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
                ledger.contains("https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac"),
            "Design/status/Mobbin/physical ledgers must record the Premium Paywall Opal Calm annual-decision pass with screenshot and live Mobbin references."
        )
    }

    try require(
        physicalQA.contains("does not prove StoreKit sandbox purchase") ||
            physicalQA.contains("does **not** prove StoreKit sandbox purchase"),
        "Physical QA must keep StoreKit purchase proof separate from screenshot/source proof."
    )

    print("Premium Paywall Purchase Language verified: fallback CTA is See yearly plan, loaded StoreKit CTA stays Subscribe, post-CTA trust copy is App Store billing, and ledgers cite Opal/Calm proof.")
} catch {
    let message = "Premium Paywall Purchase Language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
