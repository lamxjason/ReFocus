import Foundation

enum PremiumSetupCompletionContractError: Error, CustomStringConvertible {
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
        throw PremiumSetupCompletionContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSetupCompletionContractError.missingContract(message)
    }
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        paywall.contains("@StateObject private var syncCoordinator = SyncCoordinator.shared") &&
            paywall.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared"),
        "PremiumPaywallView must observe sync and device registry state for post-purchase setup."
    )

    try require(
        paywall.contains("if premiumManager.isPremium {\n                            premiumSetupSection") &&
            paywall.contains("private var premiumSetupSection: some View"),
        "PremiumPaywallView must switch from plan picker to setup completion once Premium is active."
    )

    try require(
        paywall.contains("\"Plan is on\"") &&
            paywall.contains("Setup") &&
            paywall.contains("Plan") &&
            paywall.contains("Apple account") &&
            paywall.contains("Text(currentDeviceName)"),
        "Premium setup section must expose subscription, Apple account, and this-device steps in customer language without making them first-viewport clutter."
    )

    try require(
        paywall.contains("private var isPremiumSetupComplete: Bool") &&
            paywall.contains("premiumManager.isPremium &&") &&
            paywall.contains("supabaseManager.isAuthenticated &&") &&
            paywall.contains("syncCoordinator.syncStatus == .synced &&") &&
            paywall.contains("deviceRegistry.currentDeviceIsRegistered"),
        "Premium setup completion must require subscription, account, realtime sync, and current-device registration."
    )

    try require(
        paywall.contains("SyncAppleSignInButton(") &&
            paywall.contains("Text(isRetryingPremiumSetupSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")") &&
            paywall.contains("private func retryPremiumSetupSync() async") &&
            paywall.contains("await premiumManager.activatePremiumSync()"),
        "Premium setup must provide Apple sign-in and device setup actions from the paid setup panel."
    )

    try require(
            paywall.contains("Block sites on Mac and iPhone") &&
            paywall.contains("Add sites once. Use them on Mac and iPhone.") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            paywall.contains("Text(\"Annual\")") &&
            paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            paywall.contains("if premiumManager.isPremium {\n                            premiumSetupSection") &&
            !paywall.contains("private var paidSetupPreviewSection: some View") &&
            !paywall.contains("Text(\"After subscribing\")") &&
            !paywall.contains("annualValueProofSection\n                            includedFeaturesDisclosure\n                            paidSetupPreviewSection"),
        "Premium paywall must keep the unpaid viewport purchase-first while routing paid users into the real setup completion panel."
    )

    try require(
        paywall.contains("private func purchasePremiumProduct(_ product: Product) async") &&
            paywall.contains("let success = await premiumManager.purchase(product)") &&
            paywall.contains("await refreshPremiumSetupState()\n        if success, premiumManager.isPremium") &&
            paywall.contains("purchaseCompletedAt = Date()") &&
            paywall.contains("purchaseMissingAt = nil") &&
            paywall.contains("} else if success {\n            purchaseCompletedAt = nil") &&
            paywall.contains("purchaseMissingAt = Date()") &&
            paywall.contains("isPurchasing: purchasingProductID == product.id") &&
            !paywall.contains("if success, premiumManager.syncActivationError == nil {\n                                dismiss()"),
        "Subscription purchase success must keep users in the setup completion flow, refresh entitlement state before verified success, and show support state if the plan does not activate."
    )

    try require(
        paywall.contains("private func restoreOrRefreshPurchases() async") &&
            paywall.contains("let restoredPremium = await premiumManager.restorePurchases()") &&
            paywall.contains("restoreCheckedAt = Date()") &&
            paywall.contains("if restoredPremium, premiumManager.isPremium {\n            restoreCompletedAt = Date()") &&
            paywall.contains("await refreshPremiumSetupState()") &&
            paywall.contains("premiumManager.isPremium ? \"Check purchase\" : \"Restore purchase\""),
        "Restored premium status must also route into setup completion with visible refresh state instead of dismissing immediately."
    )

    try require(
        premiumManager.contains("if Self.isSubscriptionProductId(transaction.productID), isPremium") &&
            premiumManager.contains("await activatePremiumSync()") &&
            premiumManager.contains("Could not save this device. Try again."),
        "PremiumManager must still attempt activation and preserve retry copy for failed paid sync setup."
    )

    try require(
        developmentStatus.contains("swift Tools/StoreKit/VerifyPremiumSetupCompletionContract.swift"),
        "Development status must list the premium setup completion contract in the verification checklist."
    )

    print("Premium setup completion contract verified: Premium purchase flows into account/device sync setup instead of ending at purchase.")
}

do {
    try run()
} catch {
    let message = "Premium setup completion contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
