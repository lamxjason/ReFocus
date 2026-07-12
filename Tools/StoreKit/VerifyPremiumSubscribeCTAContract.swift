import Foundation

enum PremiumSubscribeCTAContractError: Error, CustomStringConvertible {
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
        throw PremiumSubscribeCTAContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSubscribeCTAContractError.violation(message)
    }
}

let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try require(
        paywall.contains("Text(isPurchasing ? \"Confirming\" : purchaseButtonTitle)") &&
        paywall.contains("Button(action: onPurchase)") &&
        paywall.contains("private var purchaseButtonTitle: String") &&
    paywall.contains("\"Subscribe\"") &&
    paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
    paywall.contains("await premiumManager.loadProducts()") &&
    paywall.contains("return \"Block sites on Mac and iPhone\"") &&
    paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
    paywall.contains("Text(annualPlanSummaryText)") &&
    paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
    paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
    paywall.contains("return \"Billed by Apple.\"") &&
    !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
    !paywall.contains("return \"Same saved sites on Mac and iPhone.\"") &&
    !paywall.contains("Add a site once."),
    "Loaded StoreKit products must use Apple's direct Subscribe CTA while the unavailable fallback keeps a buyer-facing yearly-plan action."
)

try require(
    !paywall.contains("return \"Start annual\"") &&
        !paywall.contains("return \"Start monthly\"") &&
        !paywall.contains("Text(isPurchasing ? \"Confirming\" : \"Get Premium\")"),
    "Loaded StoreKit product rows must not drift back to custom Start annual/monthly wording or the vague Get Premium purchase CTA."
)

let screenshotPath = "scratch/qa/premium-subscribe-cta-20260617/ios-paywall-unpaid.png"
try require(
    FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
    "Missing Premium Subscribe CTA screenshot evidence: \(screenshotPath)"
)

try require(
    developmentStatus.contains("Premium Subscribe CTA") &&
        developmentStatus.contains("Premium Subscribe Standard CTA") &&
        developmentStatus.contains("VerifyPremiumSubscribeCTAContract.swift") &&
        developmentStatus.contains(screenshotPath),
    "DEVELOPMENT_STATUS.md must record the current Subscribe CTA pass, verifier, and screenshot evidence."
)

try require(
    designQA.contains("Premium Subscribe CTA") &&
        designQA.contains("Premium Subscribe Standard CTA") &&
        designQA.contains("VerifyPremiumSubscribeCTAContract.swift") &&
        designQA.contains(screenshotPath),
    "DESIGN_QA.md must record the current Subscribe CTA design decision and screenshot evidence."
)

try require(
    mobbinReferences.contains("Premium Subscribe CTA") &&
        mobbinReferences.contains("Premium Subscribe Standard CTA") &&
        mobbinReferences.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
        mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2"),
    "MOBBIN_REFERENCES.md must cite the Opal subscription and WhatsApp linked-device references for this paywall CTA pass."
)

try require(
    physicalQA.contains("Premium Subscribe CTA") &&
        physicalQA.contains("Premium Subscribe Standard CTA") &&
        physicalQA.contains("This pass does **not** prove StoreKit sandbox purchase") &&
        physicalQA.contains(screenshotPath),
    "PHYSICAL_DEVICE_QA.md must keep Subscribe CTA proof separate from physical StoreKit and blocking proof."
)

print("Premium plan CTA verified: loaded StoreKit rows say Subscribe, fallback plan loading says See yearly plan, Mobbin references and screenshot evidence are ledgered, and physical proof remains gated.")
