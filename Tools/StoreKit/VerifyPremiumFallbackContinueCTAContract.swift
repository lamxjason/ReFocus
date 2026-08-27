import Foundation

enum PremiumFallbackPlanCTAContractError: Error, CustomStringConvertible {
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
            throw PremiumFallbackPlanCTAContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
            throw PremiumFallbackPlanCTAContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
            throw PremiumFallbackPlanCTAContractError.violation(message)
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/premium-fallback-continue-cta-20260620/iphone17-paywall-continue-final.png"

    try requireFile(screenshotPath)

    try require(
        paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            paywall.contains("await premiumManager.loadProducts()") &&
            paywall.contains("Text(\"Yearly plan did not load\")") &&
            paywall.contains("Text(isShowingProductCatalogHelp ? \"Hide help\" : \"Help\")") &&
            paywall.contains("Text(isPurchasing ? \"Confirming\" : purchaseButtonTitle)") &&
            paywall.contains("private var purchaseButtonTitle: String") &&
            paywall.contains("\"Subscribe\"") &&
            !paywall.contains("Text(\"Load annual plan\")") &&
            !paywall.contains("Text(\"Load yearly plan\")") &&
            !paywall.contains("Text(\"Check Apple Plan\")"),
        "The visible unpaid fallback must read like a normal premium path: open the visible yearly plan, keep diagnostics behind Help, and reserve Subscribe for loaded StoreKit products."
    )

    try require(
            paywall.contains("WebsiteFaviconStack(") &&
            !paywall.contains("PaywallSyncValueStrip") &&
            paywall.contains("PaywallValueStepList") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("return \"Billed by Apple.\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !paywall.contains("Same sites on Mac and iPhone. Apps stay on each device") &&
            !paywall.contains("return \"Same saved sites on Mac and iPhone.\"") &&
            !paywall.contains("annualPlanValuePill("),
        "The $99/year plan fallback must keep the concrete saved-site value, local app boundary, and short App Store trust copy."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Fallback Continue CTA") &&
                ledger.contains("VerifyPremiumFallbackContinueCTAContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
                ledger.contains("https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a"),
            "Development, design, Mobbin, and physical ledgers must record the $99/year plan CTA pass with screenshots and fresh Opal references."
        )
    }

    try require(
        physicalQA.contains("does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("real Screen Time shields") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must preserve the runtime proof boundary for this visual paywall pass."
    )

    print("Premium fallback plan CTA verified: the unpaid StoreKit fallback uses a buyer-facing See yearly plan action, hides diagnostics behind Help, preserves real target icons, cites Mobbin, and keeps runtime proof boundaries explicit.")
} catch {
    let message = "Premium fallback plan CTA verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
