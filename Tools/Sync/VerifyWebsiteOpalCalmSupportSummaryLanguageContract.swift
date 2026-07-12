import Foundation

enum WebsiteOpalCalmSupportSummaryLanguageError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteOpalCalmSupportSummaryLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteOpalCalmSupportSummaryLanguageError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let combinedWebsites = iosWebsites + "\n" + macWebsites

    let requiredVisibleTokens = [
        "Label(\"Copy summary\"",
        "Label(\"Share summary\"",
        "Summary copied",
        "Support summary is in More.",
        "Copy a summary if support asks.",
        "Label(\"Start Focus\", systemImage: ReFocusIconography.Website.proofRun)",
        "Start a short Focus to check a saved site",
        "ReFocus saved-sites summary",
        "ReFocus saved-sites mismatch",
        "Saved list:",
        "Support note:"
    ]

    for token in requiredVisibleTokens {
        try requireContains(combinedWebsites, token, "Website support and recovery language must stay summary-led, not diagnostics-led.")
    }

    try requireContains(
        iosWebsites,
        "Text(isIOSSimulatorBuild ? \"Details\" : \"Open settings\")",
        "iOS simulator Website setup must use a neutral details action instead of handoff copy."
    )

    let rejectedUserVisibleTokens = [
        "Copy Details",
        "Share Details",
        "Details copied",
        "Technical sync detail",
        "Policy fingerprint",
        "Policy domains",
        "Realtime connected",
        "Try Blocking With Saved Sites",
        "Try blocking starts",
        "Support details are in More.",
        "Copy or share details if support asks.",
        "ReFocus Website Sync Check",
        "ReFocus Website Policy Conflict",
        "More website sync details",
        "More saved-site details",
        "Text(isIOSSimulatorBuild ? \"Use iPhone\""
    ]

    for token in rejectedUserVisibleTokens {
        try requireNotContains(combinedWebsites, token, "Website support and recovery actions must not drift back to technical detail wording.")
    }

    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let ledgerTokens = [
        "Website Opal Calm Support Summary Language",
        "VerifyWebsiteOpalCalmSupportSummaryLanguageContract.swift",
        "https://mobbin.com/screens/6fb15136-2f82-4ec3-bc60-228a0f07af16",
        "https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for token in ledgerTokens {
            try requireContains(ledger, token, "All ledgers must record the Opal/Calm Website support summary pass.")
        }
    }

    try requireContains(
        physicalQA,
        "does **not** prove",
        "Physical QA must keep source support-language proof separate from real blocking and live sync proof."
    )

    print("Website Opal/Calm support summary language verified: recovery actions use summary/help wording and avoid technical details in user-facing paths.")
} catch {
    let message = "Website Opal/Calm support summary language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
