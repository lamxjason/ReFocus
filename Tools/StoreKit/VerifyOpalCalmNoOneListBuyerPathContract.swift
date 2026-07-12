import Foundation

enum OpalCalmNoOneListBuyerPathContractError: Error, CustomStringConvertible {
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
        throw OpalCalmNoOneListBuyerPathContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmNoOneListBuyerPathContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let activeBuyerFiles = [
        "ReFocus/App/ContentView.swift",
        "ReFocus/Features/Premium/SyncSignInView.swift",
        "ReFocus/Features/Premium/PremiumPaywallView.swift"
    ]

    let bannedBuyerPhrases = [
        "One list",
        "One website list",
        "Same saved sites",
        "Same list",
        "$99/year for Mac and iPhone."
    ]

    for path in activeBuyerFiles {
        let text = try source(path)
        for phrase in bannedBuyerPhrases {
            try requireNotContains(text, phrase, "\(path) must keep paid Mac/iPhone copy in plain Opal/Calm language.")
        }
    }

    let contentView = try source("ReFocus/App/ContentView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(contentView, #"Text(premiumManager.isPremium ? "Use one account." : "$99/year. Sites on Mac and iPhone.")"#, "Onboarding paid plan rows must use a sparse annual price/detail line.")
    try requireNotContains(contentView, #"Text(premiumManager.isPremium ? "Sign in once." : "$99/year. Mac and iPhone.")"#, "Onboarding paid plan rows must not repeat the device pair in the old generic row.")
    try requireContains(contentView, #"return "$99/year. Sites on Mac and iPhone.""#, "Onboarding fallback price detail must match the plan row.")
    try requireContains(syncSignIn, #"return "Saved sites""#, "Sync Sign-In unpaid title must name the saved-sites object without list jargon.")
    try requireContains(syncSignIn, #"Text("$99/year. Sites on Mac and iPhone.")"#, "Sync Sign-In yearly-plan row must name the paid outcome without list jargon.")
    try requireContains(paywall, #"return "Block sites on Mac and iPhone""#, "Premium paywall headline must name the paid outcome without list jargon.")
    try requireContains(paywall, #"return "Add sites once. Use them on Mac and iPhone.""#, "Premium paywall annual row must name the paid outcome without list jargon.")
    try requireContains(paywall, #"return "Sites saved.""#, "Premium setup completion must use concrete saved-sites device copy without implying runtime blocking proof.")
    try requireNotContains(paywall, #"return "Block sites on both devices""#, "Premium paywall must not drift back to vague both-device copy.")
    try requireNotContains(paywall, #"return "Add sites once. Both devices can use them.""#, "Premium paywall must not drift back to vague both-device copy.")
    try requireContains(paywall, #"Text("$99/year")"#, "Premium paywall must keep the price as a simple plan value.")

    let ledgerNeedles = [
        "Buyer Path No List Jargon",
        "Current design reference rule: new wording and design-language passes use Opal and Calm only.",
        "VerifyOpalCalmNoOneListBuyerPathContract.swift",
        "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a",
        "https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99",
        "does **not** prove StoreKit sandbox purchase",
        "live Mac/iPhone runtime sync"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the current Opal/Calm no-list buyer-path pass.")
        }
    }

    print("Opal/Calm no-list buyer path verified: active paid/onboarding copy says Mac and iPhone without list jargon, ledgers cite Opal and Calm only, and runtime proof boundaries remain explicit.")
} catch {
    let message = "Opal/Calm no-list buyer path verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
