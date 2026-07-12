import Foundation

enum PremiumPaywallNoCountAnchoringError: Error, CustomStringConvertible {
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
        throw PremiumPaywallNoCountAnchoringError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw PremiumPaywallNoCountAnchoringError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallNoCountAnchoringError.violation(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ source: String, title: String) throws -> String {
    guard let startRange = source.range(of: title) else {
        throw PremiumPaywallNoCountAnchoringError.violation("Missing ledger section: \(title)")
    }

    let rest = source[startRange.lowerBound...]
    if let nextHeading = rest.dropFirst(title.count).range(of: "\n## ") {
        return String(source[startRange.lowerBound..<nextHeading.lowerBound])
    }

    return String(rest)
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let storeKit = try source("ReFocus/StoreKit/ReFocus.storekit")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let screenshotBefore = "scratch/qa/premium-paywall-value-audit-20260625/iphone17-paywall-before.png"
    let screenshotAfter = "scratch/qa/premium-paywall-value-audit-20260625/iphone17-paywall-after.png"
    let opalTrial = "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d"
    let opalPaywall = "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518"
    let calmBenefits = "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"
    let calmPlan = "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c"

    try requireFile(screenshotBefore)
    try requireFile(screenshotAfter)
    try requireFile("scratch/qa/premium-paywall-value-audit-20260625/mobbin-opal-1.jpg")
    try requireFile("scratch/qa/premium-paywall-value-audit-20260625/mobbin-opal-2.jpg")
    try requireFile("scratch/qa/premium-paywall-value-audit-20260625/mobbin-calm-1.jpg")
    try requireFile("scratch/qa/premium-paywall-value-audit-20260625/mobbin-calm-2.jpg")

    try requireContains(paywall, #"return "Block sites on Mac and iPhone""#, "Unpaid paywall headline must sell the full paid blocker value.")
    try requireContains(paywall, #"return "Add sites once. Start Focus on Mac or iPhone.""#, "Unpaid paywall subtitle must avoid repeating the saved-sites promise.")
    try requireContains(paywall, #"return "Add sites once. Use them on Mac and iPhone.""#, "Annual row must sell capacity instead of today's saved-site count.")
    try requireNotContains(paywall, #"return "Saved sites on Mac and iPhone.""#, "Premium paywall must not drift back to the repeated saved-sites device subtitle.")
    try requireContains(paywall, #"Add sites once. They appear on Mac and iPhone."#, "Value strip must keep the website value without current-count anchoring.")
    try requireContains(paywall, #"Text("App Store")"#, "Post-CTA helper must read like a calm follow-up, not setup sequencing.")
    try requireContains(paywall, #"return "Billed by Apple.""#, "Signed-out helper must keep App Store trust short.")
    try requireContains(paywall, #"Text(isLoading ? "Loading yearly plan" : "See yearly plan")"#, "StoreKit fallback must keep one normal buyer-facing action.")
    try requireContains(paywall, #"return "Subscribe for $99/year""#, "Loaded annual StoreKit row must keep a direct subscription CTA.")

    for staleCopy in [
        #"if savedWebsiteCount > 0 { return "Block saved sites on Mac and iPhone" }"#,
        #"return "\(savedWebsiteCountText) included.""#,
        #"saved site included"#,
        #"saved sites included"#,
        #"will block on Mac and iPhone"#,
        #"Add a site once. It appears on Mac and iPhone."#,
        #"Add sites once for Mac and iPhone."#,
        #"Keep the same saved sites on Mac and iPhone."#,
        #"return "Same saved sites on Mac and iPhone.""#,
        #"Text("Apple")"#,
        #"return "Checkout stays in the App Store.""#,
        #"Text("Then")"#,
        #"return "Sign in once.""#
    ] {
        try requireNotContains(paywall, staleCopy, "Premium paywall must not frame the annual plan around the current saved-site count or vague both-device copy.")
    }

    try requireContains(storeKit, #""description" : "Saved sites on Mac and iPhone.""#, "Annual StoreKit product description must match the buyer-facing blocker language.")
    try requireContains(storeKit, #""description" : "Saved sites on Mac and iPhone, billed monthly.""#, "Monthly StoreKit product description must match the buyer-facing blocker language.")
    try requireNotContains(storeKit, #"Block saved sites on Mac and iPhone"#, "StoreKit copy must not drift back to saved-list mechanics.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        let currentSection = try section(ledger, title: "Premium Paywall No Count Anchoring")
        try requireContains(currentSection, "Premium Paywall No Count Anchoring", "Ledger must name the current paywall pass.")
        try requireContains(currentSection, opalTrial, "Ledger must cite the inspected Opal trial explainer.")
        try requireContains(currentSection, opalPaywall, "Ledger must cite the inspected Opal subscription paywall.")
        try requireContains(currentSection, calmBenefits, "Ledger must cite the inspected Calm benefits paywall.")
        try requireContains(currentSection, calmPlan, "Ledger must cite the inspected Calm annual plan card.")
        try requireContains(currentSection, screenshotBefore, "Ledger must keep before screenshot evidence.")
        try requireContains(currentSection, screenshotAfter, "Ledger must keep after screenshot evidence.")
        try requireContains(currentSection, "VerifyPremiumPaywallNoCountAnchoringContract.swift", "Ledger must name the focused verifier.")
        try requireNotContains(currentSection, "Todoist", "This paywall wording/design-language pass must stay limited to Opal and Calm.")
        try requireNotContains(currentSection, "WhatsApp", "This paywall wording/design-language pass must stay limited to Opal and Calm.")
    }

    try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep StoreKit proof separate from simulator design proof.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must keep live sync proof separate from simulator design proof.")

    print("Premium paywall no-count anchoring verified: the annual plan sells full Mac+iPhone website blocking, uses Opal/Calm references only for this pass, and rejects current-count copy.")
} catch {
    let message = "Premium paywall no-count anchoring verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
