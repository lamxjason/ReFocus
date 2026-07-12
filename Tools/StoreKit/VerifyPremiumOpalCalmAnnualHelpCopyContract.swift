import Foundation

enum PremiumOpalCalmAnnualHelpCopyError: Error, CustomStringConvertible {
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
        throw PremiumOpalCalmAnnualHelpCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumOpalCalmAnnualHelpCopyError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(paywall, "Add sites once. They appear on Mac and iPhone.", "Annual card must use one short value line.")
    try requireContains(paywall, "Text(\"After purchase\")", "Device/app boundary must stay behind help.")
    try requireContains(paywall, "Saved sites work on Mac and iPhone. Apps stay on each device.", "Hidden help must explain the local app-choice boundary plainly.")
    try requireContains(paywall, "Text(\"App Store\")", "Plan-loading help must use App Store language.")
    try requireContains(paywall, "Text(\"Yearly plan did not load\")", "Plan-load failure title must be singular and buyer-facing.")
    try requireContains(paywall, "Text(\"Try again to see the yearly plan.\")", "Plan-load failure recovery must avoid price repetition.")
    try requireContains(paywall, "return \"The App Store is loading the yearly plan.\"", "Plan-load status must be App Store-facing.")
    try requireContains(paywall, "return \"The App Store could not load the plan. Try again.\"", "Plan-load error status must offer one plain recovery.")
    try requireContains(paywall, "return \"The yearly plan has not loaded yet.\"", "Plan-load empty status must avoid catalog wording.")
    try requireContains(paywall, "return \"Help details are available if support asks.\"", "Support export copy must not feel like the main buyer flow.")
    try requireContains(paywall, "return \"Help copied \\(relativeStatusTime(productCatalogReportCopiedAt)).\"", "Support export confirmation must stay friendly, not report-led.")
    try requireContains(premiumManager, "purchaseError = \"Yearly plan did not load. Try again.\"", "PremiumManager must use the same buyer-facing plan-load error.")
    try requireContains(settings, "Saved sites work on Mac and iPhone. Apps stay on each device.", "Settings setup boundary must match the calmer paid vocabulary.")

    for stalePhrase in [
        "Save sites once. Apps stay on each device.",
        "Saved sites on Mac and iPhone. Apps stay on each device.",
        "Text(\"Good to know\")",
        "Text(\"Plan status\")",
        "Text(\"Plans did not load\")",
        "Try again to see the $99/year plan.",
        "ReFocus is loading annual and monthly plans.",
        "Annual and monthly plans have not loaded yet.",
        "Report available if support needs it."
    ] {
        try requireNotContains(paywall, stalePhrase, "Premium paywall must not keep the previous annual-card wording.")
    }

    let ledgerNeedles = [
        "Premium Opal Calm Annual Help Copy",
        "VerifyPremiumOpalCalmAnnualHelpCopyContract.swift",
        "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518",
        "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d",
        "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "https://mobbin.com/flows/79ce4841-55da-4728-9ea4-29b3b162ba02",
        "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm annual help copy pass.")
        }
    }

    try require(
        physicalQA.contains("does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep purchase, blocking, and sync proof boundaries explicit."
    )

    print("Premium Opal/Calm annual help copy verified: annual value line is simpler, help copy explains the app/device boundary, App Store errors are plain, and ledgers cite only Opal/Calm references.")
} catch {
    let message = "Premium Opal/Calm annual help copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
