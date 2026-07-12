import Foundation

enum PremiumSyncGatingVerificationError: Error, CustomStringConvertible {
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
        throw PremiumSyncGatingVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSyncGatingVerificationError.missingContract(message)
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken)?.lowerBound else {
        throw PremiumSyncGatingVerificationError.missingContract("Missing section start: \(startToken)")
    }

    guard let end = text.range(of: endToken, range: start..<text.endIndex)?.lowerBound else {
        throw PremiumSyncGatingVerificationError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(text[start..<end])
}

let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let contentView = try source("ReFocus/App/ContentView.swift")
let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
let syncCoordinator = try source("ReFocus/Core/Managers/SyncCoordinator.swift")
let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
let websiteSyncManager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
let focusModeSyncManager = try source("ReFocus/Core/Managers/FocusModeSyncManager.swift")
let scheduleSyncManager = try source("ReFocus/Core/Managers/ScheduleSyncManager.swift")
let timerSyncManager = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
let userSettingsSyncManager = try source("ReFocus/Core/Managers/UserSettingsSyncManager.swift")
let userStatsSyncManager = try source("ReFocus/Core/Managers/UserStatsSyncManager.swift")
let focusSessionSyncManager = try source("ReFocus/Core/Managers/FocusSessionSyncManager.swift")
let websitePlanner = try source("ReFocus/Core/Models/WebsiteSyncMutationPlanner.swift")
let settingsDeviceSyncSection = try section(
    settings,
    from: "private var deviceSyncSection: some View",
    to: "if !shouldPrioritizeConnectedDevicesRoutePanel"
)

try require(
    syncSignIn.contains("@ObservedObject private var premiumManager = PremiumManager.shared"),
    "SyncAppleSignInButton must observe PremiumManager so Apple sign-in can fail closed when premium is inactive."
)
try require(
    syncSignIn.contains("private var premiumActivationIsAvailable: Bool") &&
        syncSignIn.contains("premiumManager.isPremium || startsInSyncRecoveryForQA") &&
        syncSignIn.contains("if !premiumActivationIsAvailable") &&
        syncSignIn.contains("premiumRequiredPanel"),
    "SyncSignInSheet must show a premium-required state instead of Apple sign-in when premium is inactive."
)
try require(
    syncSignIn.contains("guard premiumManager.isPremium || startsInSyncRecoveryForQA else") &&
        syncSignIn.contains("Saved sites require the yearly plan."),
    "SyncAppleSignInButton must guard authorization handling behind premium before calling Supabase sign-in."
)
try require(
    syncSignIn.contains("guard premiumManager.isPremium || startsInSyncRecoveryForQA else") &&
        syncSignIn.contains("See yearly plan for saved sites.") &&
        !syncSignIn.contains("Premium is required before ReFocus can link this device."),
    "SyncAppleSignInButton must guard device-sync bootstrap behind premium using plain setup language."
)

try require(
    settings.contains("readinessButton(premiumManager.isPremium ? \"Sign in\" : \"See yearly plan\")"),
    "Settings readiness must show the yearly plan instead of Sign In when premium is inactive."
)
try require(
    settings.contains("readinessButton(premiumManager.isPremium ? \"Sign in\" : \"See yearly plan\")") &&
        settings.contains("showingSyncSignIn = true") &&
        settings.contains("showingPaywall = true"),
    "Settings readiness Sign In action must branch to paywall when premium is inactive."
)
try require(
    settings.contains("if premiumManager.isPremium && !supabaseManager.isAuthenticated"),
    "Protection diagnostics must only add the sign-in recovery step after premium is active."
)
try require(
    settings.contains("guard premiumManager.isPremium else {\n                showingPaywall = true\n                return\n            }"),
    "Diagnostics sign-in recovery action must fail closed to the paywall when premium is inactive."
)

try require(
    contentView.contains("private func openPaidSyncSignIn()") &&
        contentView.contains("if PremiumManager.shared.isPremium") &&
        contentView.contains("showingPaywall = true"),
    "ContentView deep-link sync requests must route through a paid sync helper instead of opening sign-in directly."
)

try require(
    premiumManager.contains("guard isPremium else") &&
        premiumManager.contains("Subscription required for Mac and iPhone saved sites."),
    "PremiumManager.activatePremiumSync must keep sync activation guarded by verified premium entitlement."
)
try require(
    premiumManager.contains("if Self.isSubscriptionProductId(transaction.productID), isPremium") &&
        premiumManager.contains("await activatePremiumSync()"),
    "PremiumManager must only auto-activate sync after verified subscription transactions."
)

try require(
    websitePlanner.contains("canUsePremiumSync: Bool") &&
        !websitePlanner.contains("isAuthenticated: Bool") &&
        websitePlanner.contains("return canUsePremiumSync ? .addOptimisticallyAndSync : .addLocalOnly"),
    "WebsiteSyncMutationPlanner must plan remote writes from premium sync eligibility, not raw authentication."
)

for (name, text) in [
    ("WebsiteSyncManager", websiteSyncManager),
    ("FocusModeSyncManager", focusModeSyncManager),
    ("ScheduleSyncManager", scheduleSyncManager),
    ("TimerSyncManager", timerSyncManager),
    ("UserSettingsSyncManager", userSettingsSyncManager),
    ("UserStatsSyncManager", userStatsSyncManager)
] {
    try require(
        text.contains("private let premium = PremiumManager.shared"),
        "\(name) must depend on PremiumManager for paid sync write gates."
    )
    try require(
        text.contains("private var canUsePremiumSync: Bool") &&
            text.contains("supabase.isAuthenticated && premium.isPremium"),
        "\(name) must expose one auth-plus-premium sync eligibility predicate."
    )
    try require(
        text.contains("private func requirePremiumSyncEntitlement() throws") &&
            text.contains("throw SyncCoordinatorError.premiumRequired"),
        "\(name) must throw before remote sync writes when premium entitlement is inactive."
    )
}

try require(
    focusSessionSyncManager.contains("private let premium = PremiumManager.shared") &&
        focusSessionSyncManager.contains("private var canUsePremiumSync: Bool") &&
        focusSessionSyncManager.contains("supabase.isAuthenticated && premium.isPremium") &&
        focusSessionSyncManager.contains("guard canUsePremiumSync else"),
    "FocusSessionSyncManager must keep remote session history/stats writes behind premium sync eligibility."
)

try require(
    syncCoordinator.contains("private let premium = PremiumManager.shared"),
    "SyncCoordinator must depend on PremiumManager so realtime subscriptions cannot be controlled by auth state alone."
)
try require(
    syncCoordinator.contains("Publishers.CombineLatest") &&
        syncCoordinator.contains("supabase.$isAuthenticated") &&
        syncCoordinator.contains("premium.$isPremium"),
    "SyncCoordinator must react to combined auth and premium state so legacy sessions cannot subscribe unpaid, and restored premium can subscribe after entitlement loads."
)
try require(
    syncCoordinator.contains("guard premium.isPremium else") &&
        syncCoordinator.contains("throw SyncCoordinatorError.premiumRequired"),
    "SyncCoordinator subscription/bootstrap paths must throw before syncing when premium entitlement is inactive."
)
try require(
    syncCoordinator.contains("private func canSyncNow(authenticated isAuthenticated: Bool, premium isPremium: Bool) -> Bool"),
    "SyncCoordinator auth listener must use one paid-sync predicate for auth plus premium state."
)

for (name, text) in [
    ("WebsiteListView", websiteList),
    ("BlocksOverviewView", blocksOverview),
    ("MacWebsitesView", macWebsites)
] {
    let hasSharedCardPaywallPrimaryAction =
        text.contains("ReFocusTogetherSetupCard(") &&
            text.contains("if !premiumManager.isPremium { return \"See plan\" }") &&
            text.contains("if !premiumManager.isPremium {\n            showingPaywall = true")

    let hasLegacySyncStatusPaywallButton =
            text.contains("if !premiumManager.isPremium") &&
            text.contains("showingPaywall = true") &&
            text.contains("Text(\"See plan\")")

    let hasCompactSharedListPaywallPrimaryAction =
            (text.contains("Text(websiteTogetherTitle)") || text.contains("Text(\"Mac and iPhone\")")) &&
            text.contains("Text(websiteTogetherPrimaryActionTitle)") &&
            text.contains("if !premiumManager.isPremium { return \"See plan\" }") &&
            text.contains("if !premiumManager.isPremium {\n            showingPaywall = true")

    try require(
        hasSharedCardPaywallPrimaryAction || hasLegacySyncStatusPaywallButton || hasCompactSharedListPaywallPrimaryAction,
        "\(name) sync status CTA must route non-premium users to the plan before considering authenticated retry state."
    )
    try require(
        text.contains("guard premiumManager.isPremium else {\n            showingPaywall = true\n            return\n        }"),
        "\(name) manual sync retry must fail closed to the paywall when premium is inactive."
    )
    try require(
        text.contains("if !premiumManager.isPremium { return"),
        "\(name) sync status copy must evaluate the non-premium state before authenticated/preparing sync copy."
    )
}

try require(
    settings.contains("if !premiumManager.isPremium { return \"Saved sites on Mac and iPhone\" }") &&
        settings.contains("Saved sites on Mac and iPhone.") &&
        settings.contains("runSyncHealthPrimaryAction()") &&
        settings.contains("private var shouldShowSettingsDeviceSyncSection: Bool") &&
        settings.contains("premiumManager.isPremium") &&
        settings.contains("supabaseManager.isAuthenticated") &&
        settings.contains("if shouldShowSettingsDeviceSyncSection {\n                deviceSyncSection") &&
        settingsDeviceSyncSection.contains("Text(\"Mac and iPhone\")") &&
            settingsDeviceSyncSection.contains("Text(\"Active\")") &&
        !settingsDeviceSyncSection.contains("Button(\"Sign In\")") &&
        !settingsDeviceSyncSection.contains("Button(\"Upgrade\")") &&
        !settingsDeviceSyncSection.contains("Text(\"Premium\")"),
    "Settings must keep one sync action in the first row, then reserve the detailed Mac and iPhone module for signed-in active Premium."
)

print("Premium sync gating verified: Apple sign-in, diagnostics, deep links, and sync bootstrap all fail closed behind active premium entitlement.")
