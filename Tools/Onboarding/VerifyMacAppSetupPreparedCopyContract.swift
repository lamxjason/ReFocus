import Foundation

enum MacAppSetupPreparedCopyError: Error, CustomStringConvertible {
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
        throw MacAppSetupPreparedCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacAppSetupPreparedCopyError.missingContract(message)
    }
}

do {
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let macEmptyStateContract = try source("Tools/Onboarding/VerifyMacProtectionEmptyStateContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !macApps.contains("\"Ready to block\"") &&
            !macApps.contains("Apps will be blocked when you start a focus session") &&
            !macApps.contains("Add apps below to block during focus sessions") &&
            !macApps.contains("Text(\"Select apps to block during focus sessions\")") &&
            !macApps.contains("title: \"Blocks during focus\"") &&
            !macApps.contains("macSetupProofChip") &&
            !macApps.contains("Build your Mac blocklist"),
        "Mac Apps setup must not say selected apps are ready/proven blocking before a running session or schedule."
    )

    try require(
        macApps.contains("Text(\"Apps on Mac\")") &&
            macApps.contains("Apps are picked on Mac. Sites can appear on Mac and iPhone.") &&
            macApps.contains("Choose apps on Mac.") &&
            macApps.contains("Text(\"No apps picked\")") &&
            macApps.contains("Choose a few apps to quiet during Focus.") &&
            macApps.contains("Allow once so ReFocus can close selected apps.") &&
            !macApps.contains("private var macAppsScopeStrip: some View") &&
            !macApps.contains("private func macAppScopePill") &&
            !macApps.contains("value: \"Mac\"") &&
            !macApps.contains("value: \"Mac and iPhone\"") &&
            !macApps.contains("macSharedWebsiteFootnote"),
        "Mac Apps setup must frame app selection as a local list with one clear picker path, one header sentence about shared sites, and no duplicate scope strip or proven-blocking overclaim."
    )

    try require(
        macEmptyStateContract.contains("macApps.contains(\"Text(\\\"Apps on Mac\\\")\")") &&
            macEmptyStateContract.contains("!macApps.contains(\"macSetupProofChip\")"),
        "Mac empty-state verifier must guard the sparse local-list app setup model."
    )

    try require(
        developmentStatus.contains("Mac App Setup Prepared Copy") &&
            developmentStatus.contains("VerifyMacAppSetupPreparedCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Mac app setup prepared-copy verifier."
    )

    try require(
        designQA.contains("Mac App Setup Prepared Copy") &&
            designQA.contains("VerifyMacAppSetupPreparedCopyContract.swift"),
        "DESIGN_QA.md must record the Mac app setup prepared-copy verifier."
    )

    try require(
        mobbinReferences.contains("Mac App Setup Prepared Copy") &&
            mobbinReferences.contains("Mac Apps stays local-list-first"),
        "MOBBIN_REFERENCES.md must record the Mac app setup prepared-copy references."
    )

    print("Mac app setup prepared copy verified: Mac app selection stays local-list-first and avoids ready/proven blocking copy until runtime proof validates blocking.")
} catch {
    let message = "Mac app setup prepared copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
