import Foundation

enum PremiumPaywallOpalCalmAnnualDecisionError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-paywall-unpaid.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumPaywallOpalCalmAnnualDecisionError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallOpalCalmAnnualDecisionError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumPaywallOpalCalmAnnualDecisionError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumPaywallOpalCalmAnnualDecisionError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw PremiumPaywallOpalCalmAnnualDecisionError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let storeKit = try source("ReFocus/StoreKit/ReFocus.storekit")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let headerTitle = try section(paywall, from: "private var premiumHeaderTitle: String", to: "private var premiumHeaderSubtitle: String")
    let headerSubtitle = try section(paywall, from: "private var premiumHeaderSubtitle: String", to: "private var savedWebsiteCount: Int")
    let fallbackPlan = try section(paywall, from: "private var planHeaderRow: some View", to: "// MARK: - Restore")
    let productRow = try section(paywall, from: "struct ProductRow: View", to: "struct SecondaryProductRow: View")
    let valueStrip = try section(paywall, from: "struct PaywallValueStepList: View", to: "// MARK: - Product Row")

    try requireFile(screenshotPath)

    try requireContains(headerTitle, "return \"Block sites on Mac and iPhone\"", "Paywall headline must name the buyer problem in plain Opal/Calm-style language.")
    try requireContains(headerSubtitle, "return \"Add sites once. Start Focus on Mac or iPhone.\"", "Paywall subtitle must keep the cross-device promise short.")
    try requireContains(fallbackPlan, "return \"Add sites once. Use them on Mac and iPhone.\"", "Fallback annual card must keep the device value short and grammatical.")
    try requireContains(productRow, "return \"Add sites once. Use them on Mac and iPhone.\"", "Loaded annual ProductRow must match the fallback annual card.")
    try requireContains(productRow, "return \"Subscribe for $99/year\"", "Loaded StoreKit row must keep the annual purchase action explicit.")
    try require(!paywall.contains("struct PaywallSyncValueStrip"), "Leftover unused PaywallSyncValueStrip stays deleted.")
    try requireContains(valueStrip, "Use them on Mac and iPhone.", "Live value step list must avoid repeating the header promise.")
    try requireContains(paywall, "Text(\"App Store\")", "Paywall trust label must use App Store language instead of generic checkout copy.")
    try requireContains(paywall, "return \"Billed by Apple.\"", "Paywall trust copy must stay compact and buyer-facing.")
    try requireNotContains(paywall, "Purchase is handled in the App Store.", "Paywall trust copy must not read like internal billing documentation.")
    try requireContains(paywall, "Text(\"After purchase\")", "Device-boundary copy must live behind the Help disclosure.")
    try requireContains(paywall, "Saved sites work on Mac and iPhone. Apps stay on each device.", "Hidden Help copy must keep the honest app-selection boundary.")
    try requireNotContains(paywall, "return \"Saved sites on Mac and iPhone.\"", "Paywall must not repeat the old saved-sites device subtitle.")
    try requireNotContains(paywall, "Same saved sites on Mac and iPhone", "Paywall must not repeat the old same-saved-sites line across the first viewport.")

    for oldPhrase in [
        "Block distracting sites on Mac and iPhone",
        "Add distracting sites once. Block them on Mac and iPhone.",
        "Block every distracting site you add.",
        "Block sites on Mac and iPhone. Apps stay on each device.",
        "Websites are ready on Mac and iPhone."
    ] {
        try requireNotContains(paywall, oldPhrase, "Paywall source must not keep the old heavy purchase copy.")
    }

    try requireContains(storeKit, "\"description\" : \"Saved sites on Mac and iPhone.\"", "Annual StoreKit description must match the visible paywall language.")
    try requireContains(storeKit, "\"description\" : \"Saved sites on Mac and iPhone, billed monthly.\"", "Monthly StoreKit description must match the visible paywall language.")
    try requireNotContains(storeKit, "Same saved sites on Mac and iPhone", "StoreKit product descriptions must not keep stale repeated paywall language.")
    try requireNotContains(storeKit, "Block the sites you keep opening", "StoreKit must not show stale paywall language in the Apple purchase sheet.")

    let ledgerNeedles = [
        "Premium Paywall Opal Calm Annual Decision",
        "VerifyPremiumPaywallOpalCalmAnnualDecisionContract.swift",
        screenshotPath,
        "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
        "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518",
        "https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac",
        "Opal Calm App Store Billing Line"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm paywall annual decision pass.")
        }
    }

    print("Premium paywall Opal/Calm annual decision verified: problem-first headline, one saved-sites promise, quiet annual card, hidden device boundary, and matching StoreKit descriptions.")
} catch {
    let message = "Premium paywall Opal/Calm annual decision verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
