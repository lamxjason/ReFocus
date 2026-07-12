import Foundation

enum MacWebsiteRuntimeSigningPreflightError: Error, CustomStringConvertible {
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
        throw MacWebsiteRuntimeSigningPreflightError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw MacWebsiteRuntimeSigningPreflightError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw MacWebsiteRuntimeSigningPreflightError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsiteRuntimeSigningPreflightError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var cursor = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: cursor..<source.endIndex) else {
            throw MacWebsiteRuntimeSigningPreflightError.missingContract(message)
        }
        cursor = range.upperBound
    }
}

do {
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let diagnostics = try source("Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let onAppear = try section(macWebsites, from: ".onAppear {", to: ".sheet(isPresented: $showingPaywall)")
    try requireContains(
        onAppear,
        "await networkManager.loadFilterConfiguration()",
        "Mac Websites must refresh Network Filter/signing state on appear before showing Start/Turn on copy."
    )

    let title = try section(macWebsites, from: "private var websiteBlockingTestTitle: String", to: "private var websiteBlockingTestDetail: String")
    try requireOrder(
        title,
        [
            "if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
            "if !networkManager.isEnabled { return \"Turn on Mac\" }",
            "if !premiumManager.isPremium"
        ],
        "Mac Websites must name the local signing/filter blocker before upgrade or sync work."
    )

    let detail = try section(macWebsites, from: "private var websiteBlockingTestDetail: String", to: "private var websiteBlockingTestActionTitle: String")
    try requireOrder(
        detail,
        [
            "if !networkManager.isEnabled {",
            "if macBlockingNeedsSignedBuild",
            "return macSignedBuildFixDetail",
            "return \"Turn on Mac to block sites.\"",
            "if !premiumManager.isPremium"
        ],
        "Mac Websites must explain the visible Chrome outcome before cross-device value copy."
    )

    let action = try section(macWebsites, from: "private var websiteBlockingTestActionTitle: String", to: "private var savedWebsiteRowStatus: String")
    try requireOrder(
        action,
        [
            "if !networkManager.hasRequiredBlockingEntitlements { return \"Set up Mac\" }",
            "if !networkManager.isEnabled { return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\" }",
            "if !premiumManager.isPremium"
        ],
        "Mac Websites primary action must lead with Set up Mac/Turn on Mac before Upgrade."
    )

    let setup = try section(macWebsites, from: "private func turnOnMacWebsiteBlocking", to: "private func openWebsiteTogetherPrimaryAction")
    try requireOrder(
        setup,
        [
            "guard networkManager.hasRequiredBlockingEntitlements else",
            "await networkManager.loadFilterConfiguration()",
            "openProtectionDiagnosticsFromPreset()"
        ],
        "Mac setup must refresh signing state before sending users to diagnostics."
    )

    try requireContains(
        diagnostics,
        "NOT READY This build cannot block websites in Chrome/Safari yet.",
        "Runtime diagnostic must make the signed-build blocker explicit."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Mac Website Runtime Signing Preflight",
            "Status, design, Mobbin, and physical QA ledgers must record this signing preflight guard."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b",
        "Mobbin references must cite the Opal setup-action reference for permission-first gating."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/f2dbc8b8-cd62-4853-b6bc-b2c34e1ae7ae",
        "Mobbin references must cite the Calm simple-list reference."
    )

    print("Mac Website runtime signing preflight verified: saved sites cannot imply Chrome blocking until the signed Network Filter is actually ready.")
} catch {
    let message = "Mac Website runtime signing preflight verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
