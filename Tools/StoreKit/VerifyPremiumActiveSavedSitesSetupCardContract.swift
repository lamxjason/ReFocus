import Foundation

enum PremiumActiveSavedSitesSetupCardContractError: Error, CustomStringConvertible {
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
        throw PremiumActiveSavedSitesSetupCardContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumActiveSavedSitesSetupCardContractError.missingContract(message)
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
        "return \"Start Focus\"",
        "Active Premium setup title must use a count-free saved-site outcome once paid device setup is complete."
    )
    try requireContains(
        paywall,
        "return \"Sites saved. Apps stay on \\(currentDeviceName).\"",
        "Active Premium setup summary must describe the paid Mac+iPhone list in one short sentence."
    )
    try requireContains(
        paywall,
        "if shouldAddPremiumWebsites { return \"Add sites\" }",
        "Active Premium setup must still route empty paid accounts to Add sites before Start Focus."
    )
    try requireContains(
        paywall,
        "if shouldTurnOnPremiumSafari { return \"Turn on Safari\" }",
        "Active Premium setup must still name missing iPhone website setup before Start Focus."
    )
    try requireContains(
        paywall,
        "if shouldFixPremiumMacBlocking { return \"Set up Mac\" }",
        "Active Premium setup must still name signed Mac blocker repair before Start Focus."
    )
    try requireContains(
        paywall,
        "premiumSetupDetailsDisclosure",
        "Active Premium setup must keep detailed account/device/protection state collapsed."
    )
    try requireNotContains(
        paywall,
        "return \"Mac and iPhone ready\"",
        "Active Premium setup must not claim Mac and iPhone are ready before physical proof."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Premium Active Saved Sites Setup Card",
            "All ledgers must record the Mobbin-backed active Premium saved-sites setup-card pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365",
        "Mobbin references must cite the Opal focus setup sheet reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a",
        "Mobbin references must cite the Calm Premium detail reference."
    )
    try requireContains(
        physicalQA,
        "does **not** prove StoreKit sandbox purchase",
        "Physical QA must keep StoreKit and signed-device proof boundaries explicit."
    )

    print("Premium active saved-sites setup card verified: paid users see their saved-site list, one Mac+iPhone summary, and one next action before setup details.")
} catch {
    let message = "Premium active saved-sites setup card verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
