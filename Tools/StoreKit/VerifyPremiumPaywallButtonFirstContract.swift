import Foundation

enum PremiumPaywallButtonFirstContractError: Error, CustomStringConvertible {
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
        throw PremiumPaywallButtonFirstContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallButtonFirstContractError.violation(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PremiumPaywallButtonFirstContractError.violation("Missing section start: \(start)")
    }
    let rest = source[startRange.lowerBound...]
    guard let endRange = rest.range(of: end) else {
        throw PremiumPaywallButtonFirstContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(rest[..<endRange.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let productRow = try section(paywall, from: "struct ProductRow: View", to: "struct SecondaryProductRow: View")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
            paywall.contains("private var planHeaderRow: some View") &&
            !paywall.contains("struct PaywallSyncValueStrip") &&
            !paywall.contains("Text(valueText)") &&
            !paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("struct PaywallValueStepList: View") &&
            !paywall.contains("private func valueColumn(") &&
            !paywall.contains("private var annualPlanValueStrip: some View") &&
            !paywall.contains("private func annualPlanValuePill(_ title: String) -> some View") &&
            !paywall.contains("annualPlanValuePill(") &&
            paywall.contains("Button(action: onPurchase)") &&
            paywall.contains("Text(isPurchasing ? \"Confirming\" : purchaseButtonTitle)") &&
            paywall.contains("private var purchaseButtonTitle: String") &&
            paywall.contains("\"Subscribe for $99/year\"") &&
            !paywall.contains("return \"Start annual\"") &&
            !paywall.contains("return \"Start monthly\"") &&
            paywall.contains("Text(annualPlanSummaryText)") &&
            paywall.contains("Text(\"$99/year\")") &&
            !paywall.contains("private func premiumProofLine(icon: String, title: String) -> some View") &&
            !paywall.contains("private func productProofLine(icon: String, title: String) -> some View") &&
            !paywall.contains("title: \"Apps stay on each device\"") &&
            !productRow.contains("ReFocusLinkMark(size: 34"),
        "Premium paywall must render one compact annual plan, one quiet value line, no decorative 34pt plan icon, and an explicit Subscribe purchase button."
    )

    try require(
        !paywall.contains("paywallValueRow(") &&
            !paywall.contains("private enum PaywallValueMark") &&
            !paywall.contains("Text(\"ANNUAL\")") &&
            !paywall.contains("ZStack(alignment: .topTrailing)"),
        "Premium paywall must not regress to the old grey proof-row stack or badge-heavy plan card."
    )

    let screenshotPath = "scratch/qa/premium-paywall-button-first-20260617/ios-paywall-unpaid.png"
    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Missing iOS paywall screenshot evidence at \(screenshotPath)."
    )

    try require(
        mobbinReferences.contains("Premium Paywall Button-First Plan") &&
            mobbinReferences.contains("Premium Paywall Quiet Annual Decision") &&
            mobbinReferences.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
            mobbinReferences.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518") &&
            mobbinReferences.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
            mobbinReferences.contains("https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1"),
        "Mobbin ledger must record the Opal and WhatsApp references for the button-first paywall pass."
    )

    try require(
        designQA.contains("Premium Paywall Button-First Plan") &&
            designQA.contains("Premium Paywall Quiet Annual Decision") &&
            designQA.contains(screenshotPath) &&
            designQA.contains("VerifyPremiumPaywallButtonFirstContract.swift"),
        "Design QA must record the button-first paywall screenshot and verifier."
    )

    try require(
        developmentStatus.contains("Premium Paywall Button-First Plan") &&
            developmentStatus.contains("Premium Paywall Quiet Annual Decision") &&
            developmentStatus.contains("VerifyPremiumPaywallButtonFirstContract.swift") &&
            developmentStatus.contains("/tmp/refocus-dd-paywall-button-ios") &&
            developmentStatus.contains("/tmp/refocus-dd-paywall-button-macos"),
        "Development status must record button-first paywall verification and build paths."
    )

    try require(
        physicalQA.contains("Premium Paywall Button-First Plan") &&
            physicalQA.contains("Premium Paywall Quiet Annual Decision") &&
            physicalQA.contains("This does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains(screenshotPath),
        "Physical QA must keep this paywall screenshot separate from StoreKit purchase and real blocking proof."
    )

    print("Premium paywall button-first plan verified: annual value is one compact card with a visible purchase action, Mobbin references, screenshot evidence, and physical-proof boundary.")
} catch {
    let message = "Premium paywall button-first verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
