import Foundation

enum PremiumPurchaseTrustStateContractError: Error, CustomStringConvertible {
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
        throw PremiumPurchaseTrustStateContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPurchaseTrustStateContractError.missingContract(message)
    }
}

let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
        paywall.contains("@State private var purchasingProductID: String?") &&
        paywall.contains("@State private var isRestoringPurchases = false") &&
        paywall.contains("@State private var purchaseCompletedAt: Date?") &&
        paywall.contains("@State private var purchaseMissingAt: Date?") &&
        paywall.contains("@State private var restoreCompletedAt: Date?") &&
        paywall.contains("@State private var restoreCheckedAt: Date?") &&
        paywall.contains("@State private var restoreMissingAt: Date?"),
    "Premium paywall must track purchase, purchase-without-plan, restore, and verified status state locally."
)

try require(
        paywall.contains("purchaseTrustStatusStrip") &&
        paywall.contains("Text(\"App Store\")") &&
        paywall.contains("return \"Billed by Apple.\"") &&
        paywall.contains("return \"Confirming \\(planName(for: purchasingProductID)) with the App Store.\"") &&
        paywall.contains("Checking App Store purchases.") &&
        paywall.contains("private var premiumPostPurchaseNextStepText: String") &&
        paywall.contains("Next: sign in once.") &&
        paywall.contains("Next: add \\(currentDeviceName).") &&
        paywall.contains("return \"Purchase verified \\(relativeStatusTime(purchaseCompletedAt)). \\(premiumPostPurchaseNextStepText)\"") &&
        paywall.contains("return \"Purchase finished, but your plan is not active yet \\(relativeStatusTime(purchaseMissingAt)). Restore purchases or contact support.\"") &&
        paywall.contains("return \"Purchase refreshed \\(relativeStatusTime(restoreCompletedAt)). \\(premiumPostPurchaseNextStepText)\""),
    "Premium paywall must explain App Store billing, route verified purchases to one plain next setup action, and explain purchase-without-plan without technical wording."
)

try require(
    paywall.contains("private func purchasePremiumProduct(_ product: Product) async") &&
        paywall.contains("purchasingProductID = product.id") &&
        paywall.contains("defer { purchasingProductID = nil }") &&
        paywall.contains("let success = await premiumManager.purchase(product)") &&
        paywall.contains("await refreshPremiumSetupState()") &&
        paywall.contains("if success, premiumManager.isPremium") &&
        paywall.contains("purchaseCompletedAt = Date()") &&
        paywall.contains("purchaseMissingAt = nil") &&
        paywall.contains("} else if success {") &&
        paywall.contains("purchaseCompletedAt = nil") &&
        paywall.contains("purchaseMissingAt = Date()"),
    "Premium purchase taps must set a per-product in-progress state, refresh StoreKit state, mark verified only when Premium is active, and show a plain support state when purchase finishes without an active plan."
)

try require(
    paywall.contains("private func restoreOrRefreshPurchases() async") &&
        paywall.contains("isRestoringPurchases = true") &&
        paywall.contains("let restoredPremium = await premiumManager.restorePurchases()") &&
        paywall.contains("restoreCheckedAt = Date()") &&
        paywall.contains("if restoredPremium, premiumManager.isPremium") &&
        paywall.contains("purchaseMissingAt = nil") &&
        paywall.contains("restoreMissingAt = Date()") &&
        paywall.contains(".disabled(premiumManager.isLoading || isRestoringPurchases || purchasingProductID != nil)"),
    "Restore/refresh purchase status must show progress and prevent overlapping purchase or restore actions."
)

try require(
        paywall.contains("var isPurchasing: Bool = false") &&
        paywall.contains("isPurchasing: purchasingProductID == product.id") &&
        paywall.contains("Text(\"Confirming\")") &&
        paywall.contains(".accessibilityValue(isPurchasing ? \"Confirming purchase\" : \"Available\")") &&
        paywall.contains(".disabled(premiumManager.isLoading || isPurchasing)"),
    "Each plan row must expose focused purchase progress and accessibility state."
)

try require(
    mobbinReferences.contains("Premium Purchase Trust State") &&
        mobbinReferences.contains("Premium Opal Calm Billing Summary Language") &&
        mobbinReferences.contains("Billed by Apple") &&
        mobbinReferences.contains("https://mobbin.com/screens/ec638378-159b-4234-8e0c-e6e1db7fe5f9") &&
        mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
    "MOBBIN_REFERENCES.md must record Opal/Calm purchase-status and subscription trust references."
)

try require(
    designQA.contains("Premium Purchase Trust State") &&
        designQA.contains("Confirming") &&
        designQA.contains("VerifyPremiumPurchaseTrustStateContract.swift"),
    "DESIGN_QA.md must record the Premium purchase trust-state QA pass."
)

try require(
    developmentStatus.contains("Premium Purchase Trust State") &&
        developmentStatus.contains("Confirming") &&
        developmentStatus.contains("VerifyPremiumPurchaseTrustStateContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Premium purchase trust-state implementation and verifier."
)

print("Premium Purchase Trust State verified: paywall shows App Store billing, per-plan confirmation, restore progress, and verified entitlement feedback.")
