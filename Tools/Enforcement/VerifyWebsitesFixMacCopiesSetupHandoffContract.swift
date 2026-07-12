import Foundation

enum WebsitesFixMacCopiesSetupHandoffContractError: Error, CustomStringConvertible {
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
        throw WebsitesFixMacCopiesSetupHandoffContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsitesFixMacCopiesSetupHandoffContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsitesFixMacCopiesSetupHandoffContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitesFixMacCopiesSetupHandoffContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireBefore(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later) else {
        throw WebsitesFixMacCopiesSetupHandoffContractError.missingContract(message)
    }

    try require(earlierRange.lowerBound < laterRange.lowerBound, message)
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for appSource in [sharedWebsites, macWebsites] {
        try requireContains(
            appSource,
            "@State private var macSignedBuildFixCopiedAt: Date?",
            "Websites must remember when Fix Mac copied the setup handoff."
        )
        try requireContains(
            appSource,
            "private var macSignedBuildFixReport: String",
            "Websites must own the same plain setup handoff copy that Settings uses."
        )
        try requireContains(
            appSource,
            "\"ReFocus Mac Blocking Setup\"",
            "The copied handoff must be named plainly."
        )
        try requireContains(
            appSource,
            "\"Status: Chrome still opens.\"",
            "The copied handoff must preserve the visible browser outcome."
        )
        try requireContains(
            appSource,
            "\"7. Check it: swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready\"",
            "The copied handoff must include the exact runtime verifier command."
        )
        try requireContains(
            appSource,
            "\"3. Preview detected team: swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto\"",
            "The copied handoff must offer an auto-detected dry-run before changing Xcode signing settings."
        )
        try requireContains(
            appSource,
            "\"4. Apply detected team: swift Tools/Signing/SetDevelopmentTeam.swift --auto\"",
            "The copied handoff must use the all-target signing helper instead of vague manual DEVELOPMENT_TEAM copy."
        )
        try requireContains(
            appSource,
            "\"5. If auto-detect finds multiple teams, apply the exact team: swift Tools/Signing/SetDevelopmentTeam.swift TEAMID\"",
            "The copied handoff must keep a manual Team ID fallback when more than one team is installed."
        )
        try requireContains(
            appSource,
            "private func copyMacSignedBuildFixReport()",
            "Websites must expose a direct copy action for the Mac setup handoff."
        )
        try requireContains(
            appSource,
            "Steps copied. Chrome still opens.",
            "Websites must confirm Fix Mac copied steps without claiming blocking works."
        )
    }

    let sharedTurnOn = try section(
        sharedWebsites,
        from: "private func turnOnMacWebsiteBlocking(startFocusAfterSetup: Bool)",
        to: "#endif"
    )
    try requireContains(
        sharedTurnOn,
        "copyMacSignedBuildFixReport()",
        "Shared Websites Fix Mac must copy setup steps before opening diagnostics."
    )
    try requireBefore(
        sharedTurnOn,
        "copyMacSignedBuildFixReport()",
        "openProtectionDiagnosticsFromPreset()",
        "Shared Websites must copy setup steps before routing to diagnostics."
    )
    try requireBefore(
        sharedTurnOn,
        "return",
        "networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)",
        "Shared Websites must stop before attempting a doomed Network Filter enable."
    )

    let macTurnOn = try section(
        macWebsites,
        from: "private func turnOnMacWebsiteBlocking(startFocusAfterSetup: Bool = false) async",
        to: "private func openWebsiteTogetherPrimaryAction()"
    )
    try requireContains(
        macTurnOn,
        "copyMacSignedBuildFixReport()",
        "Mac Websites Fix Mac must copy setup steps before opening diagnostics."
    )
    try requireBefore(
        macTurnOn,
        "copyMacSignedBuildFixReport()",
        "openProtectionDiagnosticsFromPreset()",
        "Mac Websites must copy setup steps before routing to diagnostics."
    )
    try requireBefore(
        macTurnOn,
        "return",
        "networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)",
        "Mac Websites must stop before attempting a doomed Network Filter enable."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Websites Fix Mac Setup Handoff",
            "Development, design, physical QA, and Mobbin ledgers must record the Websites Fix Mac handoff pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61",
        "Mobbin ledger must cite the fresh Opal setup prerequisite reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin ledger must cite the WhatsApp linked-device reference."
    )

    print("Websites Fix Mac setup handoff verified: Fix Mac copies exact signing steps from Websites and does not retry a doomed filter enable.")
} catch {
    let message = "Websites Fix Mac setup handoff verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
