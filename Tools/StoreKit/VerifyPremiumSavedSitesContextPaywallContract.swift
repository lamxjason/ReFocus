import Foundation

enum PremiumSavedSitesContextPaywallContractError: Error, CustomStringConvertible {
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
        throw PremiumSavedSitesContextPaywallContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSavedSitesContextPaywallContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try requireContains(
        paywall,
        "private var savedWebsiteCount: Int",
        "PremiumPaywallView must derive the current saved-site count for contextual paid conversion."
    )
    try requireNotContains(
        paywall,
        "private var savedWebsiteCountText: String",
        "Premium paywall must not anchor buyer-facing copy on singular/plural saved-site counts."
    )
    try requireNotContains(
        paywall,
        #"return "Same saved sites""#,
        "Unpaid paywall headline must not fall back to vague saved-list language."
    )
    try requireContains(
        paywall,
        #"return "Block sites on Mac and iPhone""#,
        "Unpaid paywall headline must carry the full Mac and iPhone blocking value without anchoring to the current saved-site count."
    )
    try requireContains(
        paywall,
        #"return "Add sites once. Start Focus on Mac or iPhone.""#,
        "Unpaid paywall subtitle must explain the paid website flow without vague both-device language."
    )
    try requireContains(
        paywall,
        #"return "Add sites once. Use them on Mac and iPhone.""#,
        "Annual product row must explain the paid website flow without vague both-device language."
    )
    try requireNotContains(
        paywall,
        #"return "Saved sites on Mac and iPhone.""#,
        "Premium paywall must not drift back to the repeated saved-sites device subtitle."
    )
    try requireContains(
        paywall,
        "private var savedWebsiteDomains: [String]",
        "Premium paywall must carry saved website domains for real favicon rendering."
    )
    try requireContains(
        paywall,
        "primarySubscriptionProduct",
        "Loaded StoreKit products must pick one primary annual subscription before showing fallback options."
    )
    try requireContains(
        paywall,
        "secondarySubscriptionProducts",
        "Loaded StoreKit products must keep non-primary products as secondary options."
    )
    try requireContains(
        paywall,
        "private var premiumSavedWebsiteSetupIcon: some View",
        "The paywall setup detail row must own saved-site favicon rendering."
    )
    try requireContains(
        paywall,
        "domains: savedWebsiteDomains",
        "The paywall setup detail row must render the user's saved domains when they exist."
    )
    try requireNotContains(
        paywall,
        "domains: paywallWebsitePreviewDomains",
        "The paywall hero should not repeat saved or starter domains as decorative icon proof."
    )
    try requireNotContains(
        paywall,
        "previewWebsiteDomains:",
        "StoreKit and fallback plan rows should stay text-first instead of receiving repeated icon-preview props."
    )
    try requireContains(
        paywall,
        "Add sites once. They appear on Mac and iPhone.",
        "Annual product row must sell capacity instead of reflecting the buyer's current saved-site count."
    )
    try requireNotContains(
        paywall,
        "return \"\\(savedWebsiteCountText) included.\"",
        "Annual product row must not make $99/year feel like it is priced around one saved site."
    )
    try requireNotContains(
        paywall,
        "will block on Mac and iPhone",
        "Annual value strip must not anchor the premium promise on the current saved-site count."
    )
    try requireContains(paywall, "Apps stay on each device", "Annual help copy must keep the local app-choice boundary scannable after the headline carries the Mac+iPhone value.")
    try requireContains(
        paywall,
        #"return "Billed monthly.""#,
        "Monthly fallback row must stay contextual without overselling annual value."
    )
    try requireNotContains(
        paywall,
        #"$99/year for your saved sites."#,
        "Premium paywall should not drift back to the older saved-sites price sentence."
    )
    try requireNotContains(
        paywall,
        #"return "Same list, billed monthly.""#,
        "Monthly fallback row should not drift back to the old list wording."
    )
    try requireContains(
        paywall,
        #"return "Monthly option""#,
        "Monthly plan must be presented as a quiet option, not a second primary purchase card."
    )
    try requireContains(
        paywall,
        #"Text("App Store")"#,
        "Premium paywall must preview the post-purchase setup path in plain language."
    )
    try requireContains(
        paywall,
        #"return "Billed by Apple.""#,
        "Signed-out buyers must see compact App Store billing trust."
    )
    try requireContains(
        paywall,
        #"Text("App Store")"#,
        "Saved-site paywall helper should stay purchase-trust oriented."
    )
    try requireContains(
        paywall,
        #"return "Billed by Apple.""#,
        "Empty paywall helper should keep App Store trust in the purchase card."
    )
    try requireNotContains(
        paywall,
        #"return "Checkout stays in the App Store.""#,
        "Premium paywall should not drift back to the older checkout wording."
    )
    try requireNotContains(
        paywall,
        #"Text("One saved list. Blocking turns on per device.")"#,
        "Premium paywall should not fall back to the old technical proof line."
    )
    try requireNotContains(
        paywall,
        "selectedDomain",
        "Paywall should use aggregate saved-site context, not leak a specific distracting domain."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Premium Saved Sites Context Paywall",
            "All ledgers must record the Mobbin-backed saved-sites paywall context pass."
        )
        try requireContains(
            ledger,
            "Premium Annual Primary Choice",
            "All ledgers must record the annual-primary paid choice simplification."
        )
        try requireContains(
            ledger,
            "Premium Real Saved Target Icons",
            "All ledgers must record the real saved-target icon pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
        "Mobbin references must cite the Opal setup-aware subscription paywall."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite WhatsApp linked-device clarity."
    )
    try requireContains(
        physicalQA,
        "does **not** prove StoreKit sandbox purchase",
        "Physical QA must keep subscription and signed-device proof boundaries explicit."
    )

    print("Premium saved-sites context paywall verified: unpaid buyers with saved sites see their current list as the $99/year Mac+iPhone value.")
} catch {
    let message = "Premium saved-sites context paywall verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
