import Foundation

enum MacFocusPlainSiteStartCopyContractError: Error, CustomStringConvertible {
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
        throw MacFocusPlainSiteStartCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireContains(_ source: String, _ needle: String, _ message: String) throws {
    guard source.contains(needle) else {
        throw MacFocusPlainSiteStartCopyContractError.missingContract(message)
    }
}

func requireNotContains(_ source: String, _ needle: String, _ message: String) throws {
    guard !source.contains(needle) else {
        throw MacFocusPlainSiteStartCopyContractError.missingContract(message)
    }
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        macFocus,
        "FocusIdleView(",
        "Mac Focus start must stay the live idle instrument."
    )
    try requireContains(
        macFocus,
        "FocusStartRoutePlanner.startTitle(for: macStartRoute)",
        "Mac Focus start must use the live start-route title."
    )
    try requireNotContains(
        macFocus,
        "Saved sites on Mac and iPhone.",
        "Mac Focus start must not claim Mac and iPhone from leftover unused setup chrome."
    )
    try requireNotContains(
        macFocus,
        "return \"Saved on Mac and iPhone. Focus is off.\"",
        "Mac Focus start must not claim Mac and iPhone from leftover unused helper copy."
    )

    for stale in [
        "Add websites here. Open iPhone for the same sites.",
        "Add distracting sites here. Open iPhone for the same list.",
        "Add distracting sites once.",
        "return \"Add websites once.\"",
        "return \"Add Sites\"",
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Seen\" }",
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Matched\" }",
        "Choose shared websites for Mac and iPhone.",
        "Add distracting sites for Mac and iPhone.",
        "iPhone is set up. Add websites to use them there.",
        "iPhone is set up. Add saved sites to use them there.",
        "Same saved websites on iPhone with Premium.",
        "Same saved sites on iPhone with Premium.",
        "Websites can share with iPhone."
    ] {
        try requireNotContains(macFocus, stale, "Mac Focus must not keep stale setup copy: \(stale)")
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Mac Focus Plain Site Start Copy", "All ledgers must record the Mac Focus plain site-start copy pass.")
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the Opal focus setup screen."
    )

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b",
        "Mobbin references must cite the Calm settings-row screen for quiet setup rows."
    )

    try requireContains(
        physicalQA,
        "does not prove Chrome, Safari, Screen Time, Network Filter, StoreKit, or live Mac/iPhone runtime sync",
        "Physical QA must preserve the runtime proof boundary for this copy pass."
    )

    print("Mac Focus plain site-start copy verified: the primary Mac Focus setup path uses friendly site-first language and keeps physical blocking proof explicit.")
} catch {
    let message = "Mac Focus plain site-start copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
