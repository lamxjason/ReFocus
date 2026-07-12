import Foundation

enum PremiumSetupCountFreeRowsContractError: Error, CustomStringConvertible {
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
        throw PremiumSetupCountFreeRowsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSetupCountFreeRowsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let app = try source("ReFocus/App/ReFocusApp.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(paywall, "Text(premiumProtectionStatusLabel)", "Visible Premium setup chip must be a calm state label.")
    try requireContains(paywall, #"private var premiumProtectionStatusLabel: String"#, "Premium setup must centralize the visible setup state.")
    try requireContains(paywall, #"premiumProtectionReadyCount == premiumProtectionTotal ? "Done" : "Choose apps""#, "Premium setup state label must stay count-free and action-clear.")
    try requireNotContains(paywall, #"premiumProtectionReadyCount == premiumProtectionTotal ? "Ready" : "Set up""#, "Premium setup chip must not use generic Ready/Set up copy.")
    try requireContains(paywall, #"Text("What's included")"#, "Active Premium detail disclosure must name the account value, not generic details.")
    try requireNotContains(paywall, #"Text("Details")"#, "Active Premium disclosure must not regress to vague Details copy.")
    try requireContains(paywall, #".accessibilityValue(isPurchasing ? "Confirming purchase" : "Available")"#, "Product row accessibility value must avoid generic Ready copy.")
    try requireContains(paywall, #".accessibilityValue(isLoading ? "Loading Apple subscription" : "Available")"#, "Fallback plan accessibility value must avoid generic Ready copy.")
    try requireContains(paywall, #"? "Apps selected.""#, "iOS selected app setup detail must avoid selected-count copy.")
    try requireContains(paywall, #": "Mac apps selected.""#, "macOS selected app setup detail must avoid selected-count copy.")
    try requireContains(paywall, #""Protection: \(premiumProtectionReadyCount)/\(premiumProtectionTotal)""#, "Support help can still include diagnostic setup counts after the user asks for help.")
    try requireContains(app, #"case "paywall", "upgrade", "premium-active", "subscription-active":"#, "macOS QA snapshots must be able to render active Premium directly.")
    try requireContains(app, "PremiumManager.shared.seedPreviewPremiumAccessForQA()", "Active Premium snapshots must seed paid access before rendering.")
    try requireContains(app, "SupabaseManager.shared.seedPreviewAuthenticatedSessionForQA()", "Active Premium snapshots must seed a signed-in account state before rendering.")

    for forbidden in [
        #"Text("\(premiumProtectionReadyCount)/\(premiumProtectionTotal)")"#,
        "app or category selection",
        "Mac app\\(macAppBlocker.blockedApps.count == 1 ? \"\" : \"s\") selected.",
        "Mac app selected.",
        "Mac apps selected by count",
        "visible plain count"
    ] {
        try requireNotContains(paywall, forbidden, "Visible Premium setup must not sell setup as a count.")
    }

    let ledgerNeedles = [
        "Premium Setup Count-Free Rows",
        "VerifyPremiumSetupCountFreeRowsContract.swift",
        "Done",
        "Choose apps",
        "What's included",
        "Apps selected.",
        "Mac apps selected.",
        "https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471",
        "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm count-free Premium setup pass.")
        }
    }

    print("Premium setup count-free rows verified: visible paid setup uses Done/Choose apps and selected-state copy, while diagnostic counts stay behind Help.")
} catch {
    let message = "Premium setup count-free rows verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
