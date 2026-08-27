import Foundation

enum MacFocusDeviceSpecificSetupActionsContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected Mac Focus device-specific setup action contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacFocusDeviceSpecificSetupActionsContractError.missingFile(relativePath)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw MacFocusDeviceSpecificSetupActionsContractError.missingPattern(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw MacFocusDeviceSpecificSetupActionsContractError.missingPattern("Missing section start: \(startToken)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: endToken) else {
        throw MacFocusDeviceSpecificSetupActionsContractError.missingPattern("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func run() throws {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !macFocus.contains("private var macWebsiteFilterPreflightRow"),
        "Mac Focus must not remount leftover website preflight rows."
    )

    try requireContains(
        macFocus,
        "FocusStartRoutePlanner.startTitle(for: macStartRoute)",
        "Mac Focus primary action must stay on the live start route."
    )
    try require(
        !macFocus.contains("private var macSetupAttention"),
        "Mac Focus must not remount leftover unused setup-attention chrome."
    )
    try require(
        !macFocus.contains("return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on\"") &&
            !macFocus.contains("return isTurningOnMacBlocking ? \"Turning On\" : \"Turn On Blocking\""),
        "Mac Focus primary action must not use the vague Turn On Blocking label."
    )

    for ledger in [developmentStatus, designQA, physicalQA] {
        try requireContains(
            ledger,
            "Mac Focus Device-Specific Setup Actions",
            "Development, design, and physical QA ledgers must record the Mac Focus device-specific setup action pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "Mac Focus Device-Specific Setup Actions",
        "Mobbin references must record the Mac Focus device-specific setup action pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the inspected Opal focus setup reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the inspected WhatsApp linked-device reference."
    )

    print("Mac Focus device-specific setup actions verified: Mac website setup rows and primary Focus action name Mac before browser blocking can be trusted.")
}

do {
    try run()
} catch {
    let message = "Mac Focus device-specific setup actions verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
