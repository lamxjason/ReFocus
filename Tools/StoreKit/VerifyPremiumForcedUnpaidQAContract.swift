import Foundation

enum PremiumForcedUnpaidQAContractError: Error, CustomStringConvertible {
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
        throw PremiumForcedUnpaidQAContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumForcedUnpaidQAContractError.missingContract(message)
    }
}

func requireOrder(_ text: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = text.range(of: earlier),
          let laterRange = text.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw PremiumForcedUnpaidQAContractError.missingContract(message)
    }
}

do {
    let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")

    try require(
        premiumManager.contains("static let qaPreviewPremiumAccessKey = \"refocus.qa.previewPremiumAccess\"") &&
            premiumManager.contains("static let qaForceUnpaidPremiumAccessKey = \"refocus.qa.forceUnpaidPremiumAccess\""),
        "PremiumManager must keep separate DEBUG keys for preview-premium and forced-unpaid QA states."
    )

    try requireOrder(
        premiumManager,
        "UserDefaults.standard.bool(forKey: Self.qaForceUnpaidPremiumAccessKey)",
        "UserDefaults.standard.bool(forKey: Self.qaPreviewPremiumAccessKey)",
        "Forced-unpaid QA must win before preview-premium access is checked."
    )

    try requireOrder(
        premiumManager,
        "UserDefaults.standard.bool(forKey: Self.qaForceUnpaidPremiumAccessKey)",
        "Transaction.currentEntitlements",
        "Forced-unpaid QA must win before StoreKit current entitlements are read."
    )

    try require(
        premiumManager.contains("func seedPreviewPremiumAccessForQA()") &&
            premiumManager.contains("UserDefaults.standard.set(false, forKey: Self.qaForceUnpaidPremiumAccessKey)") &&
            premiumManager.contains("UserDefaults.standard.set(true, forKey: Self.qaPreviewPremiumAccessKey)") &&
            premiumManager.contains("func seedForcedUnpaidAccessForQA()") &&
            premiumManager.contains("UserDefaults.standard.set(false, forKey: Self.qaPreviewPremiumAccessKey)") &&
            premiumManager.contains("UserDefaults.standard.set(true, forKey: Self.qaForceUnpaidPremiumAccessKey)") &&
            premiumManager.contains("isPremium = false") &&
            premiumManager.contains("UserDefaults.standard.set(false, forKey: Self.strictModeKey)"),
        "PremiumManager QA seeders must explicitly toggle preview/forced-unpaid access and disable Premium-only strict mode when unpaid is forced."
    )

    try require(
        contentView.contains("usesForcedUnpaidPaywallPreview") &&
            contentView.contains("defaults.set(false, forKey: PremiumManager.qaPreviewPremiumAccessKey)") &&
            contentView.contains("defaults.set(true, forKey: PremiumManager.qaForceUnpaidPremiumAccessKey)") &&
            contentView.contains("defaults.removeObject(forKey: PremiumManager.qaForceUnpaidPremiumAccessKey)") &&
            contentView.contains("case \"paywall-unpaid\", \"upgrade-unpaid\", \"premium-unpaid\", \"subscription-unpaid\"") &&
            contentView.contains("private func prepareUnpaidPaywallPreviewForQA()") &&
            contentView.components(separatedBy: "prepareUnpaidPaywallPreviewForQA()\n            showingPaywall = true").count >= 5,
        "ContentView must route unpaid paywall QA aliases on iOS and macOS while clearing stale forced-unpaid state outside that route."
    )

    print("Premium forced-unpaid QA verified: debug paywall screenshots can show the unpaid buyer state even when simulator StoreKit has an active entitlement.")
} catch {
    let message = "Premium forced-unpaid QA verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
