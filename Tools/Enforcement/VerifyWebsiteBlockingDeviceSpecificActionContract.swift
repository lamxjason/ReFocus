import Foundation

enum WebsiteBlockingDeviceSpecificActionContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected website blocking device-specific action contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteBlockingDeviceSpecificActionContractError.missingFile(relativePath)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw WebsiteBlockingDeviceSpecificActionContractError.missingPattern(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw WebsiteBlockingDeviceSpecificActionContractError.missingPattern("Missing section start: \(startToken)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: endToken) else {
        throw WebsiteBlockingDeviceSpecificActionContractError.missingPattern("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func run() throws {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !sharedWebsites.contains("websiteBlockingTestRow") &&
            !macWebsites.contains("websiteBlockingTestRow") &&
            !sharedWebsites.contains("currentDeviceBlockingSetupActionTitle") &&
            !sharedWebsites.contains("websiteTogetherPrimaryActionTitle") &&
            !macWebsites.contains("websiteTogetherPrimaryActionTitle"),
        "Sites must not remount leftover together copy or the leftover blocking-test row."
    )
    try requireContains(
        sharedWebsites,
        "WebsiteInteriorHonestyPlanner",
        "Shared Sites must keep device-specific honesty on the live header."
    )
    try requireContains(
        macWebsites,
        "return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\"",
        "Mac Sites leftover/local setup must still name Mac, not a generic Turn on."
    )
    try require(
        !macWebsites.contains("return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on\""),
        "Mac Sites must not show generic Turn on while Chrome is still not blocking."
    )

    for ledger in [developmentStatus, designQA, physicalQA] {
        try requireContains(
            ledger,
            "Website Blocking Device-Specific Actions",
            "Development, design, and physical QA ledgers must record the device-specific blocking action fix."
        )
    }

    try requireContains(
        mobbinReferences,
        "Website Blocking Device-Specific Actions",
        "Mobbin references must record the device-specific blocking action pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/f2dbc8b8-cd62-4853-b6bc-b2c34e1ae7ae",
        "Mobbin references must cite the inspected Calm simple-list reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the inspected Opal blocking setup reference."
    )

    print("Website blocking device-specific actions verified: saved sites cannot look like they block until this device is set up, and setup buttons name Mac/Safari plainly.")
}

do {
    try run()
} catch {
    let message = "Website blocking device-specific action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
