import Foundation

enum PremiumPaywallOpalCalmValueSequenceContractError: Error, CustomStringConvertible {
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
        throw PremiumPaywallOpalCalmValueSequenceContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallOpalCalmValueSequenceContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumPaywallOpalCalmValueSequenceContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw PremiumPaywallOpalCalmValueSequenceContractError.violation("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(paywall, "struct PaywallValueStepList", "Premium paywall must keep a compact value sequence.")
    try requireContains(paywall, #"("Sites", "Add the pages you keep reopening.")"#, "Value sequence must begin with the buyer's repeated habit.")
    try requireContains(paywall, #"("Devices", "Use them on Mac and iPhone.")"#, "Value sequence must keep the paid cross-device promise concrete without list jargon.")
    try requireContains(paywall, #"("Focus", "Start Focus where you are.")"#, "Value sequence must stay honest that blocking starts with Focus.")

    let fallbackSection = try section(paywall, from: "private func productsFallbackSection", to: "private var premiumPrimaryActionFill")
    let productRowSection = try section(paywall, from: "struct ProductRow: View", to: "struct SecondaryProductRow")

    try requireContains(fallbackSection, "PaywallValueStepList()", "The plan-loading fallback must not collapse to price-only copy.")
    try requireContains(productRowSection, "PaywallValueStepList()", "The loaded StoreKit product row must keep the same value sequence.")

    for stalePhrase in [
        "Unlock everything",
        "Unlimited blocking",
        "Sync magic",
        "Works on all devices",
        "Blocks everywhere",
        "The same site list appears on both.",
        "Ready devices block the list."
    ] {
        try requireNotContains(paywall, stalePhrase, "Premium paywall must not overclaim blocking or use vague paid-plan language.")
    }

    let screenshotPath = "scratch/qa/goal-continuation-20260626/paywall-unpaid-after-macos.png"
    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Missing refreshed paywall screenshot evidence: \(screenshotPath)"
    )

    let ledgerNeedles = [
        "Premium Paywall Opal Calm Value Sequence",
        "VerifyPremiumPaywallOpalCalmValueSequenceContract.swift",
        "paywall-unpaid-after-macos.png",
        "Add sites once",
        "Saved sites appear on both.",
        "Focus blocks saved sites.",
        "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d",
        "https://mobbin.com/screens/7020174d-74a8-4552-8734-7ff0ec82ac49",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm premium value-sequence pass.")
        }
    }

    try require(
        physicalQA.contains("does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep purchase and live-sync proof boundaries explicit."
    )

    print("Premium paywall Opal/Calm value sequence verified: annual card explains the paid value before the CTA, avoids broad blocking claims, and records fresh screenshot/Mobbin evidence.")
} catch {
    let message = "Premium paywall Opal/Calm value sequence verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
