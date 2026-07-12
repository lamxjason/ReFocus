import Foundation

enum PremiumRestoreTruthfulnessError: Error, CustomStringConvertible {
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
        throw PremiumRestoreTruthfulnessError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumRestoreTruthfulnessError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumRestoreTruthfulnessError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw PremiumRestoreTruthfulnessError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let purchaseTrustContract = try source("Tools/StoreKit/VerifyPremiumPurchaseTrustStateContract.swift")
let setupCompletionContract = try source("Tools/StoreKit/VerifyPremiumSetupCompletionContract.swift")
let subscriptionControlContract = try source("Tools/StoreKit/VerifyPremiumSubscriptionControlContract.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    premiumManager,
    "@discardableResult\n    func restorePurchases() async -> Bool",
    "PremiumManager.restorePurchases must return whether Premium is active after App Store sync."
)

let managerRestore = try section(
    premiumManager,
    from: "func restorePurchases() async -> Bool",
    to: "/// Activate the cross-device sync"
)
try requireContains(
    managerRestore,
    "return isPremium",
    "restorePurchases must report the actual entitlement state, not just that AppStore.sync finished."
)
try requireContains(
    managerRestore,
    "purchaseError = \"No active subscription found for this Apple ID.\"",
    "restorePurchases must explain the no-entitlement state in plain language."
)

try requireContains(
    paywall,
    "@State private var restoreCheckedAt: Date?",
    "The paywall must track restore checks separately from verified Premium restores."
)
try requireContains(
    paywall,
    "@State private var restoreMissingAt: Date?",
    "The paywall must track no-entitlement restore checks without showing a green verified state."
)

let restoreFlow = try section(
    paywall,
    from: "private func restoreOrRefreshPurchases() async",
    to: "private func planName"
)
try requireContains(
    restoreFlow,
    "let restoredPremium = await premiumManager.restorePurchases()",
    "The paywall restore flow must inspect the restored entitlement result."
)
try requireContains(
    restoreFlow,
    "restoreCheckedAt = Date()",
    "The paywall restore flow must still record that a check happened."
)
try requireContains(
    restoreFlow,
    "if restoredPremium, premiumManager.isPremium",
    "The paywall must only mark restoreCompletedAt after Premium is actually active."
)
try requireContains(
    restoreFlow,
    "restoreMissingAt = Date()",
    "The paywall must mark missing entitlement separately from successful restore."
)

try requireContains(
    paywall,
    "if purchaseMissingAt != nil || restoreMissingAt != nil { return ReFocusIconography.Premium.billingSupport }",
    "No-entitlement restore checks must not use the green verified purchase icon."
)
try requireContains(
    paywall,
    "if purchaseMissingAt != nil || restoreMissingAt != nil { return DesignSystem.Colors.warning }",
    "No-entitlement restore checks must show a warning state, not success."
)
try requireContains(
    paywall,
    "No active subscription found",
    "The paywall must explain restore checks that find no active purchase."
)
try requireContains(
    paywall,
    "Purchase finished, but your plan is not active yet",
    "The paywall must also explain completed purchases that do not activate a plan."
)
try requireContains(
    paywall,
    "\"Last restore check: \\(paywallReportDate(restoreCheckedAt))\"",
    "Support reports must include restore checks separately from successful restore refreshes."
)

for contract in [purchaseTrustContract, setupCompletionContract, subscriptionControlContract] {
    try require(
        !contract.contains("restoreCompletedAt = Date()") ||
            contract.contains("restoreCheckedAt = Date()") ||
            contract.contains("restoredPremium"),
        "Existing StoreKit contracts must not keep requiring unconditional restore success feedback."
    )
}

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Premium Restore Truthfulness",
        "Ledgers must record the Premium restore truthfulness audit."
    )
}

try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
    "Mobbin references must cite the inspected Opal subscription reference for this restore-state pass."
)

print("Premium restore truthfulness verified: restore checks only show verified success when Premium is active, and missing purchases get a plain warning state.")
