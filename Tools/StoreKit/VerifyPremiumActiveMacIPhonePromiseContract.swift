import Foundation

enum PremiumActiveMacIPhonePromiseContractError: Error, CustomStringConvertible {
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
        throw PremiumActiveMacIPhonePromiseContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumActiveMacIPhonePromiseContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

func requireOrder(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw PremiumActiveMacIPhonePromiseContractError.missingContract(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PremiumActiveMacIPhonePromiseContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PremiumActiveMacIPhonePromiseContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let setupSection = try section(paywall, from: "private var premiumSetupSection: some View", to: "private var premiumSetupDetailsDisclosure")

    try requireContains(
        paywall,
        "return \"Add sites once. Start Focus on Mac or iPhone.\"",
        "Active Premium header must give one plain setup action."
    )
    try requireNotContains(
        paywall,
        "return \"Saved sites on Mac and iPhone.\"",
        "Active Premium header must not repeat the old device slogan."
    )
    try requireNotContains(
        paywall,
        "return \"Use your saved sites on Mac and iPhone. Turn on blocking on each device.\"",
        "Active Premium header must not hide the paid model behind 'Mac and iPhone'."
    )
    try requireNotContains(
        paywall,
        "Same saved sites",
        "Active Premium must not reintroduce the old same-saved-sites phrase."
    )
    try requireContains(
        paywall,
        "if premiumManager.isPremium { return \"Plan is on\" }",
        "Active Premium must keep the paid-state confirmation first."
    )
    try requireContains(
        setupSection,
        "premiumSetupAction",
        "Active Premium must keep one primary setup/next action in the first setup viewport."
    )
    try requireContains(
        setupSection,
        "premiumSetupDetailsDisclosure",
        "Active Premium setup details must stay collapsed below the main action."
    )
    try requireOrder(
        setupSection,
        "premiumSetupAction",
        "premiumSetupDetailsDisclosure",
        "The primary paid setup action must appear before setup details."
    )
    try requireNotContains(
        paywall,
        "return \"Mac and iPhone ready\"",
        "Active Premium must not claim Mac and iPhone blocking is ready before physical proof."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Premium Active Mac And iPhone Promise",
            "All ledgers must record the Mobbin-backed active Premium Mac and iPhone promise pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978",
        "Mobbin ledger must cite the Opal subscription ladder reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365",
        "Mobbin ledger must cite the Opal focus setup sheet reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "Mobbin ledger must cite the Calm annual plan reference."
    )
    try requireContains(
        physicalQA,
        "does **not** prove StoreKit sandbox purchase",
        "Physical QA must keep StoreKit and signed-device proof boundaries explicit."
    )

    print("Premium active Mac and iPhone promise verified: paid users see Plan is on, a literal Mac+iPhone saved-sites promise, and one next action before details.")
} catch {
    let message = "Premium active Mac and iPhone promise verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
