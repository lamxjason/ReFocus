import Foundation

enum BillingAccessReportContractError: Error, CustomStringConvertible {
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
        throw BillingAccessReportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BillingAccessReportContractError.missingContract(message)
    }
}

func run() throws {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        settings.contains("@State private var lastSubscriptionAccessRefreshAt: Date?") &&
            settings.contains("@State private var billingAccessReportCopiedAt: Date?") &&
            settings.contains("lastSubscriptionAccessRefreshAt = Date()") &&
            settings.contains("Last purchase check: \\(supportReportDate(lastSubscriptionAccessRefreshAt))"),
        "Settings billing controls must remember and show when purchase access was last refreshed."
    )

    try require(
        settings.contains("private var billingAccessReport: String") &&
            settings.contains("ReFocus Billing Summary") &&
            settings.contains("\"Generated: \\(supportReportDate(Date()))\"") &&
            settings.contains("\"Support ID: \\(supportPublicIdentifier)\"") &&
            settings.contains("\"Plan: \\(premiumManager.isPremium ? \"active\" : \"inactive\")\"") &&
            !settings.contains("\"Premium: \\(premiumManager.isPremium ? \"active\" : \"inactive\")\"") &&
            settings.contains("\"Account: \\(supabaseManager.isAuthenticated ? \"connected\" : \"not connected\")\"") &&
            settings.contains("\"Available plans: \\(billingProductCatalogSummary)\"") &&
            settings.contains("\"Purchase error: \\(premiumManager.purchaseError ?? \"none\")\"") &&
            settings.contains("\"Purchase detail: \\(premiumManager.purchaseSystemDetail ?? \"none\")\"") &&
            settings.contains("\"Sync activation: \\(premiumManager.syncActivationError ?? \"available or not attempted\")\"") &&
            settings.contains("\"Current device registered: \\(deviceRegistry.currentDeviceIsRegistered ? \"yes\" : \"no\")\"") &&
            settings.contains("\"Recent paired device: \\(deviceRegistry.hasRecentlySeenOtherDevice ? \"yes\" : \"no\")\"") &&
            settings.contains("\"Last purchase check: \\(supportReportDate(lastSubscriptionAccessRefreshAt))\"") &&
            settings.contains("\"Last successful sync: \\(supportReportDate(latestSuccessfulSyncAt))\"") &&
            settings.contains("Apple manages renewal, cancellation, refunds, and receipts."),
        "Billing Support must send a structured billing summary with entitlement, catalog, account, device, sync, and Apple ownership proof."
    )

    try require(
        settings.contains("private var billingProductCatalogSummary: String") &&
            settings.contains("premiumManager.products.map(\\.id).sorted()") &&
            settings.contains("return \"\\(productIds.count) loaded: \\(productIds.joined(separator: \", \"))\"") &&
            settings.contains("return \"none loaded\""),
        "Billing summary must summarize the StoreKit product catalog state instead of hiding plan-loading failures."
    )

    try require(
        settings.contains("private var billingAccessReportCopiedText: String") &&
            settings.contains("Copy when needed") &&
            settings.contains("private func copyBillingAccessReport()") &&
            settings.contains("copyToPasteboard(billingAccessReport)") &&
            settings.contains("billingAccessReportCopiedAt = Date()") &&
            settings.contains("\"Billing summary\"") &&
            settings.contains("billingAccessReportCopiedText") &&
            settings.contains("DisclosureGroup(isExpanded: $billingSupportDetailsExpanded)") &&
            settings.contains("Only if support asks") &&
            settings.contains("premiumSubscriptionActionLabel(\"Copy summary\", icon: \"doc.on.clipboard\")") &&
            settings.contains("ShareLink(item: billingAccessReport)") &&
            settings.contains("premiumSubscriptionActionLabel(\"Share summary\", icon: \"square.and.arrow.up\")"),
        "Premium billing controls must let users copy or share the billing summary outside the Mail handoff."
    )

    try require(
        settings.contains("private var billingSupportMailURL: URL") &&
            settings.contains("URLQueryItem(name: \"body\", value: billingAccessReport)") &&
            !settings.contains("\"ReFocus Billing Support\",\n                    \"Support ID: \\(supportPublicIdentifier)\",\n                    \"Premium: \\(premiumManager.isPremium ? \"active\" : \"inactive\")\""),
        "Billing Support mailto must use the structured billing access report, not the old sparse handoff."
    )

    try require(
        mobbinReferences.contains("Premium Paid Path Opal Calm Simplification") &&
            mobbinReferences.contains("Premium Opal Calm Billing Summary Language") &&
            mobbinReferences.contains("Billing Summary") &&
            mobbinReferences.contains("https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d") &&
            mobbinReferences.contains("https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm subscription and billing support rationale."
    )

    try require(
        designQA.contains("Premium Opal Calm Billing Summary Language") &&
            designQA.contains("VerifyBillingAccessReportContract.swift"),
        "DESIGN_QA.md must record design QA and verifier coverage for billing summaries."
    )

    try require(
        developmentStatus.contains("Premium Opal Calm Billing Summary Language") &&
            developmentStatus.contains("VerifyBillingAccessReportContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Premium billing summary implementation and verifier."
    )

    print("Premium Billing Summary verified: billing support includes entitlement, catalog, account, device, sync, refresh, and Apple subscription ownership proof.")
}

do {
    try run()
} catch {
    let message = "Premium Billing Summary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
