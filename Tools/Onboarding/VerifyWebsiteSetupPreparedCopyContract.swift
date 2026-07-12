import Foundation

enum WebsiteSetupPreparedCopyError: Error, CustomStringConvertible {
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
        throw WebsiteSetupPreparedCopyError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteSetupPreparedCopyError.missingContract(message)
    }
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
            !iosWebsites.contains("keeps the policy ready for Safari") &&
            iosWebsites.contains("Text(\"Distracting sites\")") &&
            iosWebsites.contains("return \"Add sites to block.\"") &&
            iosWebsites.contains("Text(websiteCommandSubtitle)") &&
            iosWebsites.contains("return \"Saved. Turn on Safari to block.\"") &&
            iosWebsites.contains("return \"Saved sites on Mac and iPhone.\"") &&
            iosWebsites.contains("prompt: Text(\"website.com\")") &&
            iosWebsites.contains(".background(DesignSystem.Colors.backgroundElevated.opacity(0.94))") &&
            iosWebsites.contains("private var emptyPremiumSyncPrompt: some View") &&
            iosWebsites.contains("Text(websiteTogetherTitle)") &&
            iosWebsites.contains("return \"Turn on each device first.\"") &&
            iosWebsites.contains("if isIOSSimulatorBuild { return ReFocusIconography.Website.devicePair }") &&
            iosWebsites.contains("return contentBlocker.isEnabled ? ReFocusIconography.Website.platformPrepared : ReFocusIconography.Website.networkSetup") &&
            iosWebsites.contains("private var currentDeviceShortTitle: String") &&
            iosWebsites.contains("private var otherDeviceShortTitle: String"),
        "iOS Websites must keep the direct add field, distracting-sites headline, Mac and iPhone paid row, and honest setup copy."
    )

    try require(
            !macWebsites.contains("keeps the same domains ready for iPhone sync") &&
            macWebsites.contains("Text(\"Distracting sites\")") &&
            macWebsites.contains("return \"Add sites to block.\"") &&
            macWebsites.contains("Saved sites block during Focus.") &&
            macWebsites.contains("Text(\"Saved sites on Mac and iPhone.\")") &&
            macWebsites.contains("TextField(\"website.com\", text: $newWebsite)") &&
            macWebsites.contains("private var emptyPremiumSyncPrompt: some View") &&
            macWebsites.contains("if websitePolicyProofIsReady { return ReFocusIconography.Website.platformPrepared }") &&
            macWebsites.contains("title: \"Sites\"") &&
            macWebsites.contains("title: \"Mac\"") &&
            macWebsites.contains("title: \"iPhone\"") &&
            macWebsites.contains("Text(websiteTogetherTitle)") &&
            macWebsites.contains("Text(\"Starter lists\")"),
        "macOS Websites must keep the direct add field, distracting-sites headline, Mac and iPhone paid row, and honest setup copy."
    )

    try require(
            !contentView.contains("Safari policy ready; Review readiness") &&
            !contentView.contains("Network Filter policy ready; Review readiness") &&
            contentView.contains("Choose a starter list. Edit anytime.") &&
            contentView.contains("sites saved for Focus."),
        "Onboarding preset success copy must separate saved websites from device blocking before claiming it works."
    )

    try require(
        developmentStatus.contains("Website Setup Prepared Copy") &&
            developmentStatus.contains("VerifyWebsiteSetupPreparedCopyContract.swift") &&
            designQA.contains("Website Setup Prepared Copy") &&
            mobbinReferences.contains("Website Setup Prepared Copy"),
        "Status, design QA, and Mobbin ledgers must record the prepared-copy website setup pass."
    )

print("Website setup copy verified: website setup and onboarding copy keep saved sites separate from local blocking setup.")
}

do {
    try run()
} catch {
    let message = "Website setup prepared copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
