import Foundation

enum PremiumPaywallSeeYearlyPlanFallbackError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/goal-continuation-20260626/paywall-see-yearly-plan-macos.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumPaywallSeeYearlyPlanFallbackError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallSeeYearlyPlanFallbackError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        paywall,
        #"Text(isLoading ? "Loading yearly plan" : "See yearly plan")"#,
        "StoreKit-unavailable paywall fallback must point to the yearly plan instead of a vague continue action."
    )
    try requireNotContains(
        paywall,
        #"Text(isLoading ? "Loading plan" : "Continue")"#,
        "StoreKit-unavailable paywall fallback must not regress to vague Continue copy."
    )
    try requireContains(paywall, #"return "Subscribe for $99/year""#, "Loaded annual product rows must keep the App Store purchase action explicit.")
    try requireContains(paywall, #"return "Billed by Apple.""#, "Paywall billing note must stay short and App Store-native.")
    try requireContains(paywall, "Add sites once. They appear on Mac and iPhone.", "Paywall value strip must keep the one-list Mac/iPhone promise.")

    let ledgerNeedles = [
        "Premium Paywall See Yearly Plan Fallback",
        "VerifyPremiumPaywallSeeYearlyPlanFallbackContract.swift",
        "See yearly plan",
        screenshotPath,
        "https://mobbin.com/screens/d0e1b80e-c7b5-4554-a5a8-72f3f592288d",
        "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm yearly-plan fallback pass.")
        }
        try requireContains(ledger, "does **not** prove", "Ledgers must preserve the physical proof boundary.")
    }

    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Fresh paywall yearly-plan screenshot must exist."
    )

    print("Premium paywall See yearly plan fallback verified: fallback opens the yearly plan, loaded StoreKit rows still subscribe, Opal/Calm references are ledgered, and physical proof remains gated.")
} catch {
    let message = "Premium paywall See yearly plan fallback verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
