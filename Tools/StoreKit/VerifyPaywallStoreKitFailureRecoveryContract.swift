import Foundation

enum PaywallStoreKitFailureRecoveryError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractViolation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractViolation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PaywallStoreKitFailureRecoveryError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PaywallStoreKitFailureRecoveryError.contractViolation(message)
    }
}

let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    paywall.contains("@State private var productCatalogReportCopiedAt: Date?") &&
        paywall.contains("private let supportEmailAddress = \"support@refocus.app\""),
    "Premium paywall must keep local copy-state and support email for StoreKit catalog failures."
)

try require(
        paywall.contains("@State private var isShowingProductCatalogHelp = false") &&
        paywall.contains("Block sites on Mac and iPhone") &&
        paywall.contains("Add sites once. Start Focus on Mac or iPhone.") &&
        paywall.contains("Text(\"Annual\")") &&
        paywall.contains("Text(\"$99/year\")") &&
        paywall.contains("Text(annualPlanSummaryText)") &&
        paywall.contains("Text(\"App Store\")") &&
        paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
        paywall.contains("premiumPurchaseNextStepPreviewText") &&
        !paywall.contains("PaywallSyncValueStrip") &&
        paywall.contains("PaywallValueStepList") &&
        paywall.contains("Text(\"After purchase\")") &&
        paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
        !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
        !paywall.contains("Same sites on Mac and iPhone. Apps stay on each device") &&
        !paywall.contains("annualPlanValuePill(") &&
        paywall.contains("Text(\"Yearly plan did not load\")") &&
        paywall.contains("Text(\"Try again to see the yearly plan.\")") &&
        paywall.contains("Text(isShowingProductCatalogHelp ? \"Hide help\" : \"Help\")") &&
        paywall.contains("isShowingProductCatalogHelp.toggle()") &&
        paywall.contains("if isShowingProductCatalogHelp") &&
        paywall.contains("Text(\"App Store\")") &&
        paywall.contains("Text(productCatalogStatusText)") &&
        paywall.contains("Text(productCatalogReportCopiedText)") &&
        paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
        !paywall.contains("Load Plan") &&
        paywall.contains("Copy summary") &&
        paywall.contains("ShareLink(item: productCatalogReport)") &&
        paywall.contains("Share") &&
        paywall.contains("Contact Support") &&
        paywall.contains("await premiumManager.loadProducts()"),
    "Products unavailable state must keep the plan promise and retry first, with App Store billing/support details tucked behind help."
)

try require(
    paywall.contains("private var productCatalogReport: String") &&
        paywall.contains("ReFocus Paywall StoreKit Report") &&
        paywall.contains("\"Expected subscription ids: \\(PremiumManager.subscriptionProductIds.joined(separator: \", \"))\"") &&
        paywall.contains("\"Loaded subscription ids: \\(loadedProductIds)\"") &&
        paywall.contains("\"Purchase error: \\(premiumManager.purchaseError ?? \"none\")\"") &&
        paywall.contains("\"Purchase detail: \\(premiumManager.purchaseSystemDetail ?? \"none\")\"") &&
        paywall.contains("\"Subscription active: \\(premiumManager.isPremium ? \"yes\" : \"no\")\"") &&
        paywall.contains("\"App Store manages billing, renewal, cancellation, refunds, and receipts.\""),
    "Paywall catalog report must include expected products, loaded products, current error, entitlement state, and App Store ownership copy."
)

try require(
    paywall.contains("private var productCatalogSupportMailURL: URL") &&
        paywall.contains("URLQueryItem(name: \"body\", value: productCatalogReport)") &&
        paywall.contains("private func copyProductCatalogReport()") &&
        paywall.contains("copyToPasteboard(productCatalogReport)") &&
        paywall.contains("productCatalogReportCopiedAt = Date()") &&
        paywall.contains("private func copyToPasteboard(_ text: String)"),
    "Paywall catalog recovery must support Mail handoff and local copy without requiring Settings navigation."
)

try require(
    developmentStatus.contains("Paywall StoreKit Failure Recovery") &&
        developmentStatus.contains("VerifyPaywallStoreKitFailureRecoveryContract.swift"),
    "DEVELOPMENT_STATUS.md must record the paywall StoreKit failure recovery pass."
)

try require(
    designQA.contains("Paywall StoreKit Failure Recovery") &&
        (designQA.contains("Yearly plan did not load") || designQA.contains("See $99/year plan")) &&
        (designQA.contains("Hide help") || designQA.contains("Help")),
    "DESIGN_QA.md must record the paywall StoreKit failure recovery design audit."
)

try require(
    mobbinReferences.contains("Paywall StoreKit Failure Recovery") &&
        mobbinReferences.contains("billing support"),
    "MOBBIN_REFERENCES.md must tie the failure recovery pass to billing/support references."
)

print("Paywall StoreKit failure recovery verified: unavailable plans stay friendly while preserving retry, copy/share report, and support.")
