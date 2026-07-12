import Foundation

enum PremiumMacIPhoneLiteralPaywallContractError: Error, CustomStringConvertible {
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
        throw PremiumMacIPhoneLiteralPaywallContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumMacIPhoneLiteralPaywallContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumMacIPhoneLiteralPaywallContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/premium-mac-iphone-literal-copy-20260621/iphone17-paywall-after.png"

    try requireFile(screenshotPath)

    try requireContains(paywall, "return \"Block sites on Mac and iPhone\"", "Paywall headline must sell the full Mac and iPhone blocking product.")
    try requireContains(paywall, "return \"Add sites once. Start Focus on Mac or iPhone.\"", "Paywall subtitle must stay plain without repeating setup language.")
    try requireContains(paywall, "return \"Add sites once. Use them on Mac and iPhone.\"", "Annual row must sell capacity instead of today's saved-site count.")
    try requireNotContains(paywall, "return \"Saved sites on Mac and iPhone.\"", "Paywall must not drift back to the repeated saved-sites device subtitle.")
    try requireContains(paywall, "return \"Billed by Apple.\"", "Paywall preview must keep purchase trust copy short.")
    try requireContains(paywall, "Text(\"App Store\")", "Paywall preview label must be purchase-trust oriented.")
    try requireNotContains(paywall, "return \"Same saved sites on Mac and iPhone.\"", "Paywall must not reintroduce the old same-saved-sites copy.")
    try requireNotContains(paywall, "return \"Checkout stays in the App Store.\"", "Paywall must not over-explain purchase trust.")
    try requireNotContains(paywall, "Text(\"Apple\")", "Paywall purchase trust label must say App Store.")
    try requireNotContains(paywall, "return \"Open ReFocus on Mac. Your sites appear there.\"", "Paywall must not put setup sequencing inside the purchase card.")
    try requireNotContains(paywall, "return \"Open ReFocus on iPhone. Your sites appear there.\"", "Paywall must not put setup sequencing inside the purchase card.")
    try requireContains(paywall, "Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")", "StoreKit-unavailable fallback must keep a normal buyer-facing continuation action.")
    try requireContains(paywall, "private var purchaseButtonTitle: String", "Loaded StoreKit rows must keep the purchase CTA centralized.")
    try requireContains(paywall, "\"Subscribe\"", "Loaded StoreKit rows must keep the Apple purchase action explicit.")

    try requireNotContains(paywall, "$99/year. One list across Mac and iPhone.", "Paywall must not sell the Mac+iPhone product with abstract both-device copy.")
    try requireNotContains(paywall, "$99/year. One list on Mac and iPhone.", "Paywall must not sell the empty-state value with stale one-list copy.")
    try requireNotContains(paywall, "$99/year keeps your saved sites on Mac and iPhone.", "Saved-site paywall subtitle must not use both-device copy.")
    try requireNotContains(paywall, "$99/year keeps your saved sites on Mac and iPhone.", "Saved-site paywall subtitle must not repeat the Mac+iPhone headline.")
    try requireNotContains(paywall, "$99/year. Add sites once. Use them on Mac and iPhone.", "Empty paywall subtitle must not repeat the Mac+iPhone headline.")
    try requireNotContains(paywall, "$99/year. Add sites once.", "Empty paywall subtitle must not drift back to the older price-plus-setup sentence.")
    try requireNotContains(paywall, "$99/year for your saved sites.", "Saved-site paywall subtitle must not drift back to the older price sentence.")
    try requireNotContains(paywall, "return \"\\(savedWebsiteCountText) included.\"", "Annual row must not make the plan feel priced around the current saved-site count.")
    try requireNotContains(paywall, "will block on Mac and iPhone", "Value line must not anchor the premium promise on the current saved-site count.")
    try requireNotContains(paywall, "Sign in once. Your sites appear on Mac and iPhone.", "Post-purchase preview must not use both-device copy.")
    try requireNotContains(paywall, "Sign in once. Your sites appear on Mac and iPhone.", "Post-purchase preview must not repeat the old sign-in-once copy.")
    try requireNotContains(paywall, "return \"Sign in once.\"", "Post-purchase preview must not sound like setup plumbing.")
    try requireNotContains(paywall, "Text(\"Then\")", "Post-purchase preview label must not sound like a technical sequence.")
    try requireNotContains(paywall, "See $99/year plan", "Fallback CTA must not ask buyers to view the plan after the plan is already visible.")
    try requireNotContains(paywall, "Open ReFocus on your other device. Your sites appear there.", "Post-purchase preview must not hide the next device behind other-device copy.")
    try requireNotContains(paywall, "Text(\"Load annual plan\")", "Primary CTA must not sound like a StoreKit debug state.")
    try requireNotContains(paywall, "Text(\"Check Apple Plan\")", "Primary CTA must not sound like a StoreKit debug state.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Premium Mac and iPhone Literal Paywall Copy", "All ledgers must record the literal Mac+iPhone paywall pass.")
        try requireContains(ledger, screenshotPath, "All ledgers must record the fresh paywall screenshot.")
        try requireContains(ledger, "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518", "All ledgers must cite the Opal restore/free-week paywall reference.")
        try requireContains(ledger, "https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9", "All ledgers must cite the Opal trial-choice paywall reference.")
    }

    try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep StoreKit purchase proof separate from simulator paywall polish.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must keep the sync proof boundary explicit.")

    print("Premium Mac and iPhone literal paywall copy verified: the paywall sells Mac+iPhone directly, keeps See yearly plan/Subscribe buyer-facing, cites Mobbin, and leaves physical proof gated.")
} catch {
    let message = "Premium Mac and iPhone literal paywall copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
