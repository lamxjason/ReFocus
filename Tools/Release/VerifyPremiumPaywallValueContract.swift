import Foundation

enum PremiumPaywallValueContractError: Error, CustomStringConvertible {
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
        throw PremiumPaywallValueContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallValueContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw PremiumPaywallValueContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
    let storeKit = try source("ReFocus/StoreKit/ReFocus.storekit")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try requireContains(premiumManager, #"static let yearlyProductId = "com.refocus.premium.yearly""#, "PremiumManager must keep the annual product id stable.")
    try requireContains(premiumManager, #"static let monthlyProductId = "com.refocus.premium.monthly""#, "PremiumManager must keep the monthly product id stable.")
    try requireContains(premiumManager, "static let subscriptionProductIds = [\n        yearlyProductId,\n        monthlyProductId\n    ]", "PremiumManager must load annual before monthly for the paid value path.")
    try requireContains(premiumManager, "await activatePremiumSync()", "A confirmed premium subscription must activate the paid sync setup path.")

    try requireContains(storeKit, #""productID" : "com.refocus.premium.yearly""#, "StoreKit config must include the annual subscription.")
    try requireContains(storeKit, #""displayPrice" : "99.00""#, "StoreKit config must keep the annual subscription at 99.00 for local testing.")
    try requireContains(storeKit, #""recurringSubscriptionPeriod" : "P1Y""#, "StoreKit config must make the annual product yearly.")
    try requireContains(storeKit, #""productID" : "com.refocus.premium.monthly""#, "StoreKit config must include the monthly fallback subscription.")
    try requireContains(storeKit, #""displayPrice" : "12.99""#, "StoreKit config must keep the monthly fallback at 12.99 for local testing.")

    try requireContains(paywall, #"if premiumManager.isPremium { return "Plan is on" }"#, "Paywall headline must confirm the active plan plainly.")
    try requireContains(paywall, #"return "Block sites on Mac and iPhone""#, "Paywall headline must name the paid outcome plainly.")
    try requireContains(paywall, #"return "Add sites once. Start Focus on Mac or iPhone.""#, "Unpaid paywall subtitle must explain the simple action without repeating the device slogan.")
    try requireContains(paywall, #"Text("App Store")"#, "Paywall must keep App Store billing trust visible without implying saved sites already block.")
    try requireContains(paywall, #"private var premiumPurchaseNextStepPreviewText: String"#, "Paywall must keep the pre-purchase setup copy centralized and guarded.")
    try requireContains(paywall, #"private var purchaseButtonTitle: String"#, "Paywall must keep a single purchase CTA source.")
    try requireContains(paywall, #""Subscribe""#, "Loaded StoreKit product rows must use Apple's direct Subscribe CTA.")
    try requireContains(paywall, #"private var primarySubscriptionProduct: Product?"#, "Paywall must choose one primary subscription before rendering fallback options.")
    try requireContains(paywall, #"private var secondarySubscriptionProducts: [Product]"#, "Paywall must keep non-annual subscriptions secondary.")
    try requireContains(paywall, #"SecondaryProductRow"#, "Paywall must demote fallback subscriptions to a compact secondary row.")
    try require(!paywall.contains(#"return "Start annual""#), "Annual CTA must not drift back to custom Start annual copy.")
    try require(!paywall.contains(#"return "Start monthly""#), "Monthly CTA must not drift back to custom Start monthly copy.")
    try requireContains(paywall, #"return "Annual""#, "Annual product row must have a clean plan title.")
    try requireContains(paywall, #"return "Monthly option""#, "Monthly fallback must be presented as a quiet option.")
    try requireContains(paywall, #"return "Add sites once. Use them on Mac and iPhone.""#, "Annual product row must keep the Mac and iPhone value attached to the plan without abstract saved-sites copy.")
    try requireContains(paywall, #"return "Billed monthly.""#, "Monthly row must stay clear without overselling annual value.")
    try require(!paywall.contains(#"$99/year. Add sites once."#), "Paywall subtitle must not drift back to the older price-plus-setup sentence.")
    try require(!paywall.contains(#"Add sites once for Mac and iPhone."#), "Value strip must not drift back to the older repeated device sentence.")
    try require(!paywall.contains(#"$99/year for your saved sites."#), "Paywall subtitle must not drift back to the older saved-sites price sentence.")
    try require(!paywall.contains(#"return "One website list.""#), "Annual product row must not drift back to the old website-list label.")
    try require(!paywall.contains(#"return "Same list, billed monthly.""#), "Monthly row must not drift back to the old list wording.")
    try requireContains(paywall, #""Sites", "Add the pages you keep reopening.""#, "Paywall steps must name the saved-site action.")
    try requireContains(paywall, #""Devices", "Use them on Mac and iPhone.""#, "Paywall steps must name the device outcome.")
    try requireContains(paywall, #""Focus", "Start Focus where you are.""#, "Paywall steps must name the blocking action.")
    try requireContains(paywall, #"Saved sites work on Mac and iPhone. Apps stay on each device."#, "Hidden Help copy must explain the app-choice boundary plainly.")
    try requireContains(paywall, #"return "Sites saved.""#, "Premium setup completion must use the concrete saved-sites result copy without implying runtime blocking proof.")
    try require(!paywall.contains("premiumSetupNextStepTitle") && !paywall.contains("premiumPaidWebsiteListText"), "Leftover unused premiumSetupNextStepTitle / premiumPaidWebsiteListText stay deleted. Live paywall setup titles stay.")
    try require(!paywall.contains(#"return "\(savedWebsiteCountText) included.""#), "Annual product row must not make $99/year feel like it is priced around today's saved-site count.")
    try require(!paywall.contains(#"will block on Mac and iPhone"#), "Annual value strip must not anchor the buyer on the current saved-site count.")
    try require(!paywall.contains(#"Same saved sites on Mac and iPhone"#), "Paywall must not drift back to the weaker same-saved-sites headline.")
    try require(!paywall.contains(#"Same sites on Mac and iPhone. Pick locally"#), "Annual quiet value line must not repeat the headline's Mac/iPhone promise.")
    try requireContains(paywall, #"Text("App Store")"#, "Paywall must keep App Store trust copy.")
    try requireContains(paywall, #"return "Billed by Apple.""#, "Paywall must keep compact Apple billing copy.")
    try requireContains(paywall, #"Restore purchase"#, "Paywall must keep restore available for subscription recovery.")
    try requireContains(paywall, #"Subscriptions automatically renew unless cancelled"#, "Paywall must keep renewal terms visible.")

    try requireOrder(
        paywall,
        [
            "headerSection",
            "productsSection",
            "restoreButton",
            "termsSection"
        ],
        "Paywall layout must lead with value, then plans, then restore, then terms."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(ledger, "Premium Paywall Value", "Status/design/physical/Mobbin ledgers must record the premium paywall value pass.")
        try requireContains(ledger, "Premium Annual Primary Choice", "Status/design/physical/Mobbin ledgers must record the annual-primary paywall simplification.")
        try requireContains(ledger, "Premium Paywall Current Value Reconciliation", "Status/design/physical/Mobbin ledgers must record the current premium paywall value reconciliation.")
    }

    try requireContains(mobbinReferences, "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518", "Mobbin ledger must cite the Opal premium paywall reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9", "Mobbin ledger must cite the Opal annual plan reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a", "Mobbin ledger must cite the Opal subscription detail reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a", "Mobbin ledger must cite the Calm Premium benefits reference used for the paid sync promise.")

    print("Premium paywall value verified: $99/year StoreKit config, Subscribe CTA, restore trust, and Mac+iPhone blocking value are guarded.")
}

do {
    try run()
} catch {
    let message = "Premium paywall value verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
