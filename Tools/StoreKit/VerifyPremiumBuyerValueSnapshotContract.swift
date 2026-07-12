import Foundation

enum PremiumBuyerValueSnapshotContractError: Error, CustomStringConvertible {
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
let screenshotPaths = [
    "scratch/qa/premium-decision-first-20260620/iphone17-paywall-before.png",
    "scratch/qa/premium-decision-first-20260620/iphone17-paywall-after.png"
]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumBuyerValueSnapshotContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumBuyerValueSnapshotContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumBuyerValueSnapshotContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw PremiumBuyerValueSnapshotContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    for path in screenshotPaths { try requireFile(path) }

    try require(
        !paywall.contains("private var premiumBuyerValueSnapshot: some View") &&
            !paywall.contains("private func premiumBuyerValueRow(icon: String, title: String, detail: String) -> some View"),
        "Premium paywall must not restore the separate buyer-value snapshot above the purchase decision."
    )
    try require(
        !paywall.contains("private func premiumBuyerValueRow(icon: String, title: String, detail: String, status: String) -> some View") &&
            !paywall.contains("status: savedWebsiteCount > 0 ? \"\\(savedWebsiteCount)\" : \"Included\"") &&
            !paywall.contains("status: \"Local\""),
        "Premium buyer-value snapshot must not use tiny trailing status badges that clip on iPhone."
    )
    try requireContains(
        paywall,
        "Add sites once. They appear on Mac and iPhone.",
        "The annual card must keep the saved-site value clear without repeating the headline."
    )
    try requireContains(
        paywall,
        "Apps stay on each device",
        "The annual card must preserve the app-choice boundary without technical language."
    )
    try require(!paywall.contains("Same sites on Mac and iPhone. Pick locally"), "The annual card must not repeat the headline's Mac/iPhone promise in the boundary line.")
    try requireOrder(
        paywall,
        [
            "ProductRow(",
            "premiumPurchaseNextStepPreview"
        ],
        "Loaded unpaid paywall must show the plan decision before the post-purchase setup preview."
    )
    try requireOrder(
        paywall,
        [
            "private var productsUnavailableSection: some View",
            "planHeaderRow",
            "PaywallValueStepList",
            "Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")",
            "premiumPurchaseNextStepPreview"
        ],
        "Plan-loading fallback must show promise, price, and the See yearly plan action before any next-step explanation."
    )

    try requireContains(
        mobbinReferences,
        "Premium Buyer Value Snapshot",
        "Mobbin ledger must record the Premium buyer-value snapshot pass."
    )
    try requireContains(
        mobbinReferences,
        "Premium Buyer Row Badge Cleanup",
        "Mobbin ledger must record the Premium buyer-row badge cleanup pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d",
        "Mobbin ledger must cite the fresh Opal annual subscription reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518",
        "Mobbin ledger must cite the Opal premium paywall reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin ledger must cite the WhatsApp linked-devices reference."
    )

    for ledger in [designQA, developmentStatus, physicalQA] {
        try requireContains(
            ledger,
            "Premium Decision-First Paywall",
            "Design, development, and physical QA ledgers must record the decision-first paywall pass."
        )
        try requireContains(
            ledger,
            "buyer-value snapshot",
            "Design, development, and physical QA ledgers must record that the old buyer-value snapshot was removed."
        )
        try requireContains(
            ledger,
            "iphone17-paywall-before.png",
            "Design, development, and physical QA ledgers must record the before screenshot."
        )
        try requireContains(
            ledger,
            "iphone17-paywall-after.png",
            "Design, development, and physical QA ledgers must record the after screenshot."
        )
        try requireContains(
            ledger,
            "VerifyPremiumBuyerValueSnapshotContract.swift",
            "Design, development, and physical QA ledgers must record the buyer-value snapshot verifier."
        )
    }

    try requireContains(
        physicalQA,
        "This pass does not prove StoreKit sandbox purchase",
        "Physical QA must keep StoreKit and signed-device proof boundaries explicit."
    )

    print("Premium decision-first paywall verified: buyer value is attached to the annual plan, the old snapshot is gone, See yearly plan precedes setup explanation, and proof boundaries are ledgered.")
} catch {
    let message = "Premium decision-first paywall verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
