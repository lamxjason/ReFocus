import Foundation

enum MacSignedBuildFixCopiesHandoffContractError: Error, CustomStringConvertible {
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
        throw MacSignedBuildFixCopiesHandoffContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw MacSignedBuildFixCopiesHandoffContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw MacSignedBuildFixCopiesHandoffContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacSignedBuildFixCopiesHandoffContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireBefore(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later) else {
        throw MacSignedBuildFixCopiesHandoffContractError.missingContract(message)
    }

    try require(earlierRange.lowerBound < laterRange.lowerBound, message)
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try requireContains(
        settings,
        "@State private var macSignedBuildFixCopiedAt: Date?",
        "Settings must track when Fix Mac copied the signed-build handoff."
    )
    try requireContains(
        settings,
        "private func copyMacSignedBuildFixReport()",
        "Settings must expose one copy action for the signed Mac blocking handoff."
    )
    try requireContains(
        settings,
        "\"ReFocus Mac Blocking Setup\"",
        "The copied handoff must be named plainly."
    )
    try requireContains(
        settings,
        "\"Status: Chrome still opens.\"",
        "The copied handoff must preserve the plain browser outcome."
    )
    try requireContains(
        settings,
        "\"7. Check it: swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready\"",
        "The copied handoff must include the exact runtime verifier command."
    )
    try requireContains(
        settings,
        "\"3. Preview detected team: swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto\"",
        "The copied handoff must offer an auto-detected dry-run before changing Xcode signing settings."
    )
    try requireContains(
        settings,
        "\"4. Apply detected team: swift Tools/Signing/SetDevelopmentTeam.swift --auto\"",
        "The copied handoff must use the all-target signing helper instead of vague manual DEVELOPMENT_TEAM copy."
    )
    try requireContains(
        settings,
        "\"5. If auto-detect finds multiple teams, apply the exact team: swift Tools/Signing/SetDevelopmentTeam.swift TEAMID\"",
        "The copied handoff must keep a manual Team ID fallback when more than one team is installed."
    )
    try requireContains(
        settings,
        "Use Set up Mac to copy the signing steps.",
        "Support guidance must point to the copied Mac signing steps in the impossible runtime state."
    )
    try requireContains(
        settings,
        "Steps copied. Chrome will keep opening sites until Mac setup is fixed.",
        "Settings must confirm the handoff was copied without claiming blocking works."
    )

    let turnOn = try section(
        settings,
        from: "private func turnOnMacWebsiteFilterFromSettings()",
        to: "private func openFirstProtectedSetupFromSettings()"
    )
    try requireContains(
        turnOn,
        "if macBlockingNeedsSignedBuild {",
        "Fix Mac must branch on the signed-build failure before enabling the Network Filter."
    )
    try requireBefore(
        turnOn,
        "copyMacSignedBuildFixReport()",
        "networkManager.updateBlockedDomains(websiteSyncManager.domains)",
        "Fix Mac must copy the handoff before attempting the Network Filter."
    )
    try requireBefore(
        turnOn,
        "return",
        "networkManager.updateBlockedDomains(websiteSyncManager.domains)",
        "Fix Mac must stop before attempting the Network Filter when the build cannot block."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Mac Signed Build Fix Handoff",
            "All QA ledgers must record the Mac signed-build handoff pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862",
        "Mobbin ledger must cite Opal's setup prerequisite reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin ledger must cite WhatsApp linked-device status simplicity."
    )

    print("Mac signed-build fix handoff verified: Fix Mac copies exact signing steps and does not retry a doomed Network Filter enable.")
} catch {
    let message = "Mac signed-build fix handoff verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
