import Foundation

enum PremiumSubscriptionControlContractError: Error, CustomStringConvertible {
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
        throw PremiumSubscriptionControlContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSubscriptionControlContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let contentView = try source("ReFocus/App/ContentView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var isRefreshingSubscriptionAccess = false"),
    "Settings must track purchase-refresh state for subscription access."
)

try require(
    settings.contains("private var premiumSubscriptionControlPanel: some View") &&
        settings.contains("private var premiumAccountRouteSection: some View") &&
        settings.contains("private var premiumUpgradePromptCard: some View") &&
        settings.contains("} else if shouldPrioritizePremiumRoutePanel {\n                        premiumAccountRouteSection") &&
        settings.contains("premiumProtectionSetupPanel") &&
        settings.contains("Text(\"Subscription\")") &&
        settings.contains("Text(premiumManager.isPremium ? \"Active\" : \"Free plan\")") &&
        settings.contains("premiumManager.isPremium ? \"Manage\" : \"View\"") &&
        settings.contains("Billed by Apple. Saved sites stay in ReFocus.") &&
        settings.contains("Only if support asks") &&
        settings.contains("DisclosureGroup(isExpanded: $billingSupportDetailsExpanded)") &&
        settings.contains("\"Manage subscription\"") &&
        settings.contains("\"Check purchase\"") &&
        settings.contains("\"Billing support\""),
    "Settings must expose a value-first premium route: setup/value first, subscription row collapsed, support details available behind disclosure."
)

guard let routeSectionRange = settings.range(of: "private var premiumAccountRouteSection: some View"),
      let subscriptionPanelRange = settings.range(of: "private var premiumSubscriptionControlPanel: some View") else {
    throw PremiumSubscriptionControlContractError.missingContract("Settings must keep the premium account route section before the subscription control panel.")
}
let routeSection = String(settings[routeSectionRange.lowerBound..<subscriptionPanelRange.lowerBound])

guard let setupRange = routeSection.range(of: "premiumProtectionSetupPanel"),
      let billingRange = routeSection.range(of: "premiumSubscriptionControlPanel") else {
    throw PremiumSubscriptionControlContractError.missingContract("The direct Premium route must include protection setup before account billing.")
}

try require(
    setupRange.lowerBound < billingRange.lowerBound &&
        routeSection.contains("premiumUpgradePromptCard"),
        "The direct Premium route must start with the Mac and iPhone value/setup card, then show collapsed subscription controls."
)

try require(
    settings.contains("shouldPrioritizePremiumRoutePanel") &&
        settings.contains("refocus.qa.premiumSettingsPreview") &&
        contentView.contains("DeviceRegistryManager.shared.seedPreviewDevicesForQA(includePolicyMismatch: false)") &&
        contentView.contains("case \"premium-billing\", \"premium-settings\", \"subscription\", \"billing\":") &&
        contentView.contains("UserDefaults.standard.set(false, forKey: \"refocus.qa.connectedDevicesPreview\")") &&
        contentView.contains("preparePremiumSettingsPreviewForQA()"),
    "Premium account management must have a direct Settings route with a matched-device QA preview so the paid first scan is not poisoned by conflict-recovery state."
)

try require(
    settings.contains("private var appStoreSubscriptionManagementURL: URL") &&
        settings.contains("apps.apple.com/account/subscriptions") &&
        settings.contains("Link(destination: appStoreSubscriptionManagementURL"),
    "Settings must route subscription management to Apple's App Store subscription settings."
)

try require(
    settings.contains("private func refreshSubscriptionAccess() async") &&
        settings.contains("_ = await premiumManager.restorePurchases()") &&
        settings.contains("await retryReadinessSync()"),
    "Settings purchase refresh must restore entitlements and retry paid sync/device readiness."
)

try require(
    settings.contains("private var billingSupportMailURL: URL") &&
        settings.contains("ReFocus billing support") &&
        settings.contains("Support ID: \\(supportPublicIdentifier)"),
    "Settings billing support must include the privacy-safe support identifier in the handoff."
)

try require(
    mobbinReferences.contains("Premium Settings Value-First Reset") &&
        mobbinReferences.contains("https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978") &&
        mobbinReferences.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
        mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
        mobbinReferences.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
    "MOBBIN_REFERENCES.md must record the value-first Premium Settings Opal/Calm references."
)

try require(
    developmentStatus.contains("Premium Account Settings Simplification") &&
        developmentStatus.contains("VerifyPremiumSubscriptionControlContract.swift") &&
        developmentStatus.contains("Subscription") &&
        developmentStatus.contains("Add sites once"),
    "DEVELOPMENT_STATUS.md must record the value-first Premium Settings implementation and verifier."
)

try require(
    designQA.contains("Premium Settings Value-First Reset") &&
        designQA.contains("VerifyPremiumSubscriptionControlContract.swift") &&
        designQA.contains("Subscription") &&
        designQA.contains("Billing summary stays reachable inside the disclosure"),
    "DESIGN_QA.md must record design QA and Mobbin rationale for value-first Premium Settings."
)

print("Premium Subscription Control verified: Settings opens with premium setup/value first, keeps App Store subscription controls collapsed, preserves billing summaries, and records Mobbin/ledger proof.")
