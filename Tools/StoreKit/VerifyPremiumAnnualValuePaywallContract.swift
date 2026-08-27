import Foundation

enum PremiumAnnualValuePaywallContractError: Error, CustomStringConvertible {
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
        throw PremiumAnnualValuePaywallContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumAnnualValuePaywallContractError.missingContract(message)
    }
}

func requireOrder(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw PremiumAnnualValuePaywallContractError.missingContract(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PremiumAnnualValuePaywallContractError.missingContract("Missing section start: \(start)")
    }
    let rest = source[startRange.lowerBound...]
    guard let endRange = rest.range(of: end) else {
        throw PremiumAnnualValuePaywallContractError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(rest[..<endRange.lowerBound])
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let productRow = try section(paywall, from: "struct ProductRow: View", to: "struct SecondaryProductRow: View")

    try require(
            paywall.contains("Block sites on Mac and iPhone") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("Text(\"Annual\")") &&
            paywall.contains("Text(\"$99/year\")") &&
            paywall.contains("Text(annualPlanSummaryText)") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            paywall.contains("private var purchaseButtonTitle: String") &&
            paywall.contains("\"Subscribe\"") &&
            !paywall.contains("return \"Start annual\"") &&
            !paywall.contains("return \"Start monthly\""),
        "Premium paywall must lead with one clear buyer outcome and keep the $99/year Mac+iPhone value attached to the plan action."
    )

    try requireOrder(
        paywall,
        "headerSection",
        "productsUnavailableSection",
        "Premium paywall must surface the plan action immediately after the short buyer promise."
    )

    try require(
        !paywall.contains("if !premiumManager.isPremium {\n                            annualValueProofSection") &&
            !paywall.contains("if !premiumManager.isPremium {\n                            annualValueProofSection\n                            includedFeaturesDisclosure\n                            paidSetupPreviewSection\n                        }") &&
            !paywall.contains("syncPromiseSection\n            }"),
        "Premium paywall must not stack separate promise/proof/setup cards into the unpaid first viewport."
    )

    try require(
            paywall.contains("private var planHeaderRow: some View") &&
            !paywall.contains("struct PaywallSyncValueStrip") &&
            paywall.contains("struct PaywallValueStepList: View") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            !paywall.contains("Same sites on Mac and iPhone. Pick locally") &&
            !paywall.contains("private var annualPlanValueStrip: some View") &&
            !paywall.contains("private func annualPlanValuePill(_ title: String) -> some View") &&
            !paywall.contains("annualPlanValuePill(") &&
            !paywall.contains("private func premiumProofLine(icon: String, title: String) -> some View") &&
            !paywall.contains("private func productProofLine(icon: String, title: String) -> some View") &&
            !paywall.contains("title: \"Pick locally\"") &&
            paywall.contains("Text(isShowingProductCatalogHelp ? \"Hide help\" : \"Help\")") &&
            !paywall.contains("paywallValueRow(") &&
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !paywall.contains("$99/year. One website list.") &&
            !paywall.contains("$99/year. Add sites once.") &&
            !paywall.contains("Each device blocks from the same list.") &&
            !paywall.contains("Text(\"Load Plan\")"),
        "Annual value proof must be one quiet visible line attached to the plan/loading card without the old grey proof-row stack, chip row, or runtime overclaims."
    )

    try require(
        paywall.contains("Button(action: onPurchase)") &&
            paywall.contains("Text(isPurchasing ? \"Confirming\" : purchaseButtonTitle)") &&
            paywall.contains("private var purchaseButtonTitle: String") &&
            paywall.contains("\"Subscribe\"") &&
            !paywall.contains("return \"Start annual\"") &&
            !paywall.contains("return \"Start monthly\"") &&
            !productRow.contains("ReFocusLinkMark(size: 34") &&
            paywall.contains(".minimumScaleFactor(0.82)") &&
            !paywall.contains("ZStack(alignment: .topTrailing)"),
        "Annual product row must show an explicit Subscribe purchase button and compact proof without a decorative 34pt plan icon."
    )

    try require(
            !paywall.contains("Text(\"Choose a plan\")") &&
            !paywall.contains("Text(\"How it works\")") &&
            !paywall.contains("Text(\"After subscribing\")"),
        "Post-upgrade setup and extra feature detail must not compete with the first purchase decision."
    )

    try require(
        paywall.contains("Text(\"App Store\")") &&
            paywall.contains("premiumPurchaseNextStepPreviewText") &&
            paywall.contains("\"Block sites on Mac and iPhone\"") &&
            !paywall.contains("Text(\"Choose a plan\")") &&
            !paywall.contains("Text(\"How it works\")"),
        "Annual plan copy must stay oriented around daily distracting-site blocking with App Store billing trust instead of setup sequencing."
    )

    try require(
        references.contains("Premium Paywall Friendly Subscription Path") &&
            references.contains("Premium Buyer Decision Simplification") &&
            references.contains("Paid Handoff Simplicity") &&
            references.contains("Premium Subscription Clarity Reset") &&
            references.contains("Premium Paywall Quiet Annual Decision") &&
            references.contains("Opal Calm App Store Billing Line") &&
            references.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518") &&
            references.contains("https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9") &&
            references.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
            references.contains("https://mobbin.com/screens/37016f85-5aa3-42d7-982b-454b97668360") &&
            references.contains("https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b") &&
            references.contains("subscription decisions sparse"),
        "Mobbin reference ledger must record the Opal and Calm references for the simpler buyer path."
    )

    try require(
        developmentStatus.contains("swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift") &&
            developmentStatus.contains("Premium Annual Value Paywall") &&
            developmentStatus.contains("Premium Paywall Quiet Annual Decision") &&
            developmentStatus.contains("Paid Handoff Simplicity") &&
            developmentStatus.contains("Premium Subscription Clarity Reset") &&
            developmentStatus.contains("one outcome, one plan action") &&
            developmentStatus.contains("ios-paywall-unpaid-final.png"),
        "Development status must list and describe the annual value paywall verifier."
    )

    try require(
            designQA.contains("VerifyPremiumAnnualValuePaywallContract.swift") &&
            designQA.contains("Premium Paywall Quiet Annual Decision") &&
            designQA.contains("Premium Subscription Clarity Reset") &&
            designQA.contains("Paid Handoff Simplicity") &&
            designQA.contains("one outcome, one plan action") &&
            designQA.contains("paid-handoff-simplicity-20260617") &&
            designQA.contains("premium-subscription-clarity-20260617"),
        "Design QA ledger must record Mobbin-backed annual value paywall verification."
    )

    try require(
        physicalQA.contains("Premium Subscription Clarity Reset") &&
            physicalQA.contains("Premium Paywall Quiet Annual Decision") &&
            physicalQA.contains("physical runtime proof blocked") &&
            physicalQA.contains("This does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("ios-paywall-unpaid-final.png"),
        "Physical QA ledger must keep simulator paywall proof separate from StoreKit and runtime blocking proof."
    )

    print("Premium annual value paywall contract verified: annual purchase now carries compact cross-device website proof, no-green paywall clarity, and Mobbin-backed conversion references.")
}

do {
    try run()
} catch {
    let message = "Premium annual value paywall contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
