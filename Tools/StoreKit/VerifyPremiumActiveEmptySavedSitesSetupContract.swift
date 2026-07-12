import Foundation

enum PremiumActiveEmptySavedSitesSetupContractError: Error, CustomStringConvertible {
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
        throw PremiumActiveEmptySavedSitesSetupContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumActiveEmptySavedSitesSetupContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw PremiumActiveEmptySavedSitesSetupContractError.missingContract(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PremiumActiveEmptySavedSitesSetupContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PremiumActiveEmptySavedSitesSetupContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let deviceSyncDetail = try section(paywall, from: "private var premiumDeviceSyncDetail: String", to: "private var premiumSetupProblemText")

    try requireContains(
        paywall,
        "if shouldAddPremiumWebsites {\n                return \"Add sites once.\"\n            }",
        "Active Premium setup summary must route empty paid accounts toward adding the first site."
    )
    try requireContains(
        paywall,
        "if shouldAddPremiumWebsites { return \"Add sites\" }",
        "Active Premium next action must be Add sites when paid setup is complete but no websites are saved."
    )
    try requireContains(
        deviceSyncDetail,
        "if savedWebsiteCount == 0 {\n                return \"\\(currentDeviceName) is set up for saved sites.\"\n            }",
        "Collapsed device detail must describe empty paid setup as set up for saved sites, not as already using saved sites."
    )
    try requireContains(
        deviceSyncDetail,
        "return \"Sites saved.\"",
        "Collapsed device detail must keep non-empty paid setup proof-honest and short."
    )
    try requireOrder(
        deviceSyncDetail,
        "if savedWebsiteCount == 0",
        "return \"Sites saved.\"",
        "The empty paid setup branch must run before the non-empty saved-sites branch."
    )
    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Premium Active Empty Saved Sites Setup",
            "All ledgers must record the Mobbin-backed active Premium empty saved-sites setup pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365",
        "Mobbin references must cite the Opal setup sheet reference."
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

    print("Premium active empty saved-sites setup verified: completed paid setup with no saved sites says the device is set up for saved sites, then routes to Add websites.")
} catch {
    let message = "Premium active empty saved-sites setup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
