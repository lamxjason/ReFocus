import Foundation

enum PaywallCalmFallbackDecisionContractError: Error, CustomStringConvertible {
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
        throw PaywallCalmFallbackDecisionContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PaywallCalmFallbackDecisionContractError.missingContract(message)
    }
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
            paywall.contains("if premiumManager.isPremium { return \"Plan is on\" }") &&
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\""),
        "Premium header must sell one simple paid product without shrinking the value to the current saved-site count."
    )

    try require(
            paywall.contains("Text(\"Annual\")") &&
            paywall.contains("Text(\"$99/year\")") &&
            paywall.contains("Text(annualPlanSummaryText)") &&
            paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            !paywall.contains("PaywallSyncValueStrip") &&
            !paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("PaywallValueStepList") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("Text(\"App Store\")") &&
            paywall.contains("return \"Billed by Apple.\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !paywall.contains("Same sites on Mac and iPhone. Pick locally") &&
            !paywall.contains("return \"Same saved sites on Mac and iPhone.\"") &&
            !paywall.contains("annualPlanValuePill(") &&
            paywall.contains("Text(isShowingProductCatalogHelp ? \"Hide help\" : \"Help\")"),
        "StoreKit fallback must keep the annual value visible while using a direct buyer-facing plan action."
    )

    try require(
        !paywall.contains("Block the same sites") &&
            !paywall.contains("Text(\"Load Plan\")") &&
            !paywall.contains("See $99/year plan") &&
            !paywall.contains("Having trouble?") &&
            !paywall.contains("PlanProofChip(icon: ReFocusIconography.Premium.websitePolicy, title: \"Websites\")") &&
            !paywall.contains("PlanProofChip(icon: ReFocusIconography.Premium.devicePair, title: \"Mac and iPhone\")") &&
            !paywall.contains("$99/year. One website list.") &&
            !paywall.contains("$99/year. Add sites once.") &&
            !paywall.contains("Add sites once for Mac and iPhone.") &&
            !paywall.contains("$99/year. One list on Mac and iPhone.") &&
            !paywall.contains("$99/year keeps those sites on Mac and iPhone.") &&
            !paywall.contains("return \"\\(savedWebsiteCountText) included.\"") &&
            !paywall.contains("will block on Mac and iPhone"),
        "Paywall fallback must remove repeated chips and debug-like loading language from the first buyer scan."
    )

    try require(
        references.contains("Premium Paywall Opal Calm Hero Simplification") &&
            references.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
            references.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
            references.contains("https://mobbin.com/screens/d29cda7f-2539-42e7-b7da-a35636e42e19") &&
            references.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "Mobbin reference ledger must record the fresh Opal and Calm references for the calmer paywall fallback."
    )

    try require(
        designQA.contains("Premium Paywall Opal Calm Hero Simplification") &&
            designQA.contains("See yearly plan") &&
            developmentStatus.contains("Premium Paywall Opal Calm Hero Simplification") &&
            physicalQA.contains("Premium Paywall Opal Calm Hero Simplification"),
        "Design, development, and physical QA ledgers must record the paywall calm fallback pass."
    )

    print("Paywall calm fallback decision verified: the unavailable StoreKit state still reads as one premium buyer decision.")
}

do {
    try run()
} catch {
    let message = "Paywall calm fallback decision verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
