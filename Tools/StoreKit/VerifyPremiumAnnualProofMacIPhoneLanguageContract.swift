import Foundation

enum PremiumAnnualProofMacIPhoneLanguageContractError: Error, CustomStringConvertible {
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
        throw PremiumAnnualProofMacIPhoneLanguageContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumAnnualProofMacIPhoneLanguageContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

func countOccurrences(of token: String, in source: String) -> Int {
    var count = 0
    var searchRange = source.startIndex..<source.endIndex

    while let range = source.range(of: token, range: searchRange) {
        count += 1
        searchRange = range.upperBound..<source.endIndex
    }

    return count
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
            paywall.contains("struct PaywallValueStepList: View") &&
            paywall.contains("PaywallValueStepList()") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("Apps stay on each device") &&
            countOccurrences(of: "Same sites on Mac and iPhone. Apps stay on each device", in: paywall) == 0,
        "Annual value strip must keep only the app-choice boundary while being reused by StoreKit fallback and loaded product rows."
    )
    try requireNotContains(
        paywall,
        "title: \"Same sites on Mac and iPhone.\"",
        "Annual proof strips must not hide the paid value behind 'Mac and iPhone'."
    )
    try requireContains(
        paywall,
        "Text(annualPlanSummaryText)",
        "Annual plan header must keep the Mac+iPhone saved-sites value beside the $99/year price."
    )
    try requireContains(
        paywall,
        "return \"Add sites once. Use them on Mac and iPhone.\"",
        "Annual plan summary must keep the Mac and iPhone value beside the $99/year price without repeating the headline."
    )
    try requireNotContains(
        paywall,
        "return \"Saved sites on Mac and iPhone.\"",
        "Annual plan summary must not repeat the old saved-sites device slogan."
    )
    try requireContains(
        paywall,
        "Apps stay on each device",
        "Annual value line must keep the local app-choice boundary clear."
    )
    try requireContains(
        paywall,
        "Text(\"App Store\")",
        "Paywall must keep App Store trust visible without turning the first viewport into setup instructions."
    )
    try requireContains(
        paywall,
        "premiumPurchaseNextStepPreviewText",
        "Paywall next-step preview must keep signed-in and signed-out setup copy in one guarded place."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Premium Annual Proof Mac And iPhone Language",
            "All ledgers must record the Mobbin-backed annual proof Mac and iPhone language pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978",
        "Mobbin references must cite the Opal subscription ladder reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "Mobbin references must cite the Calm annual plan reference."
    )
    try requireContains(
        physicalQA,
        "does **not** prove StoreKit sandbox purchase",
        "Physical QA must keep StoreKit and signed-device proof boundaries explicit."
    )

    print("Premium annual proof language verified: the headline carries the Mac/iPhone value once, while annual value lines keep local app boundaries honest.")
} catch {
    let message = "Premium annual proof Mac and iPhone language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
