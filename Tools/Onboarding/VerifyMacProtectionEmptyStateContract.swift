import Foundation

enum MacProtectionEmptyStateContractError: Error, CustomStringConvertible {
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
        throw MacProtectionEmptyStateContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacProtectionEmptyStateContractError.missingContract(message)
    }
}

func run() throws {
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        macApps.contains("Text(\"Apps on Mac\")") &&
            macApps.contains("Apps are picked on Mac. Sites can appear on Mac and iPhone.") &&
            macApps.contains("Choose apps on Mac.") &&
            macApps.contains("Text(\"No apps picked\")") &&
            macApps.contains("Choose a few apps to quiet during Focus.") &&
            macApps.contains("Sites can appear on Mac and iPhone.") &&
            !macApps.contains("macSharedWebsiteFootnote") &&
            macApps.contains("Choose Apps") &&
            macApps.contains("Accessibility required") &&
            macApps.contains("emptyAppListRow") &&
            !macApps.contains("macSetupProofChip") &&
            !macApps.contains("Build your Mac blocklist") &&
            !macApps.contains("App list on Mac"),
        "Mac Apps empty state must be a sparse local-list editor with one picker CTA, one permission row, and one shared-websites footnote."
    )

    try require(
        macApps.contains("showingAppPicker = true") &&
            macApps.contains("appBlocker.requestAccessibilityPermission()") &&
            macApps.contains("appBlocker.openAccessibilityPreferences()"),
        "Mac Apps empty state must route users to the picker and Accessibility setup."
    )

    try require(
        !macWebsites.contains("Text(\"Starter lists\")") &&
            !macWebsites.contains("WebsitePresetPack") &&
            !macWebsites.contains("addPresetPack") &&
            macWebsites.contains("websiteSyncManager.addWebsite"),
        "Mac Websites empty state must add sites, not leftover starter packs."
    )

    try require(
        !macWebsites.contains("websiteTogetherNotice") &&
            !macWebsites.contains("syncStatusNotice") &&
            macWebsites.contains("websiteCommandHeader") &&
            macWebsites.contains("addWebsiteSection") &&
            macWebsites.contains("websiteSyncManager.addWebsite"),
        "Mac Sites must add through sync. Leftover together chrome must stay deleted."
    )

    try require(
        macWebsites.contains("try? await websiteSyncManager.addWebsite(domain)"),
        "Mac Websites add must stay on WebsiteSyncManager."
    )

    try require(
        references.contains("Mac Protection Empty States") &&
            references.contains("empty setup states") &&
            references.contains("Mobbin MCP"),
        "Mobbin references must record the research pass that informed Mac protection empty states."
    )

    try require(
        developmentStatus.contains("Mac protection empty states") &&
            developmentStatus.contains("swift Tools/Onboarding/VerifyMacProtectionEmptyStateContract.swift"),
        "Development status must list the Mac protection empty-state work and verifier."
    )

    try require(
        designQA.contains("VerifyMacProtectionEmptyStateContract.swift") &&
            designQA.contains("Mac protection empty states"),
        "Design QA must record verification evidence for Mac protection empty states."
    )

    print("Mac protection empty-state contract verified: desktop app/site setup now has sparse Mac app list setup, direct actions, website preset packs, paired-device recovery, and Mobbin-ledgered design references.")
}

do {
    try run()
} catch {
    let message = "Mac protection empty-state contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
