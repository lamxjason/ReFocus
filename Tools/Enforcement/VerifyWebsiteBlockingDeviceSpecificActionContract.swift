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

    let sharedBlockingAction = try section(
        sharedWebsites,
        from: "private var websiteBlockingTestActionTitle: String",
        to: "private var savedWebsiteRowStatus: String"
    )
    try requireContains(
        sharedBlockingAction,
        "if !networkManager.isEnabled { return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\" }",
        "Shared macOS Websites setup action must say Turn on Mac, not a generic Turn on."
    )
    try requireContains(
        sharedBlockingAction,
        "if !platformProtectionIsReady { return currentDeviceBlockingSetupActionTitle }",
        "Shared Websites setup action must route unsupported iPhone/Simulator states through device-specific copy."
    )
    try requireContains(
        sharedWebsites,
        "private var currentDeviceBlockingSetupActionTitle: String",
        "Shared Websites must define one device-specific setup action label."
    )
    try requireContains(
        sharedWebsites,
        "if isIOSSimulatorBuild { return \"Start\" }",
        "iOS Simulator must keep the first action as a short Start button instead of the old Mac-app detour or pretending it can block Chrome."
    )
    try requireContains(
        sharedWebsites,
        "return \"Turn on Safari\"",
        "iPhone website setup action must name Safari blocking."
    )
    try require(
        !sharedBlockingAction.contains("if !platformProtectionIsReady { return \"Turn on\" }"),
        "Shared Websites setup action must not fall back to generic Turn on."
    )

    let macBlockingAction = try section(
        macWebsites,
        from: "private var websiteBlockingTestActionTitle: String",
        to: "private var savedWebsiteRowStatus: String"
    )
    let macTogetherAction = try section(
        macWebsites,
        from: "private var websiteTogetherPrimaryActionTitle: String",
        to: "private func focusWebsiteInput()"
    )
    try requireContains(
        macWebsites,
        "return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\"",
        "Mac Websites setup row must name Mac in the primary setup action."
    )
    try require(
        !macBlockingAction.contains("return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on\"") &&
            !macTogetherAction.contains("return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on\""),
        "Mac Websites must not show generic Turn on while Chrome is still not blocking."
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
