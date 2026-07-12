import Foundation

enum PremiumPaywallStarterSiteIconsContractError: Error, CustomStringConvertible {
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
        throw PremiumPaywallStarterSiteIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallStarterSiteIconsContractError.violation(message)
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        !paywall.contains("private var paywallExampleWebsiteDomains: [String]") &&
            !paywall.contains("paywallWebsitePreviewDomains") &&
            !paywall.contains("domains: paywallExampleWebsiteDomains") &&
            !paywall.contains("domains: paywallWebsitePreviewDomains"),
        "Premium empty paid states must not show fake starter website favicons in the hero or setup chrome."
    )

    try require(
        paywall.contains("private var premiumHeaderIdentityMark: some View") &&
            paywall.contains("if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)") &&
            !paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98") &&
            !paywall.contains("if premiumManager.isPremium && savedWebsiteDomains.isEmpty"),
        "Premium must keep the shared-list product mark only for the active paid state; the unpaid paywall should stay text-first."
    )

    try require(
        paywall.contains("private var premiumSetupLeadingMark: some View") &&
            !paywall.contains("if !savedWebsiteDomains.isEmpty {\n            WebsiteFaviconStack("),
        "Premium setup card header must not repeat saved-site favicons above the setup rows."
    )

    try require(
        paywall.contains("private var premiumSavedWebsiteSetupIcon: some View") &&
            paywall.contains("if savedWebsiteDomains.isEmpty") &&
            paywall.contains("premiumSetupSymbolIcon(ReFocusIconography.Premium.websitePolicyEmpty") &&
            paywall.contains("domains: savedWebsiteDomains"),
        "Premium setup website target row must use a symbolic empty state, then real saved favicons only after domains exist."
    )

    try require(
        !paywall.contains("var previewWebsiteDomains: [String] = []") &&
            !paywall.contains("private var websitePreviewDomains: [String]") &&
            paywall.contains("struct ProductRow: View") &&
            paywall.contains("struct SecondaryProductRow: View"),
        "Primary and secondary StoreKit rows must stay text-first and avoid dead preview-icon props."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Paywall Opal Calm Hero Simplification") &&
                ledger.contains("VerifyPremiumPaywallStarterSiteIconsContract.swift") &&
                ledger.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
                ledger.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
                ledger.contains("https://mobbin.com/screens/d29cda7f-2539-42e7-b7da-a35636e42e19") &&
                ledger.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
            "All QA ledgers must record the Opal/Calm paywall simplification with the focused verifier."
        )
    }

    try require(
        physicalQA.contains("This source/build pass does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("signed physical Screen Time shields") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep runtime proof boundaries explicit for the paywall icon restraint pass."
    )

    print("Premium paywall Opal/Calm hero simplification verified: unpaid paywall avoids fake favicons and abstract hero chrome, active Premium keeps one shared-list mark, saved rows use real domains, and plan rows stay text-first.")
} catch {
    let message = "Premium paywall starter site icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
