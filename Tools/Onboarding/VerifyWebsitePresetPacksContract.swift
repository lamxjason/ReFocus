import Foundation

enum WebsitePresetPacksVerificationError: Error, CustomStringConvertible {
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
        throw WebsitePresetPacksVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePresetPacksVerificationError.missingContract(message)
    }
}

func run() throws {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let onboarding = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let macOnboarding = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
    let design = try source("DESIGN.md")
    let packFile = root.appendingPathComponent("ReFocus/Core/Models/WebsitePresetPack.swift")

    try require(
        !FileManager.default.fileExists(atPath: packFile.path),
        "WebsitePresetPack must stay deleted. Sites have no starter packs."
    )

    for (name, text) in [
        ("WebsiteListView", websites),
        ("MacWebsitesView", macWebsites),
        ("OnboardingFlowView", onboarding),
        ("MacOnboardingView", macOnboarding)
    ] {
        try require(
            !text.contains("WebsitePresetPack") &&
                !text.contains("starterPacks") &&
                !text.contains("addPresetPack") &&
                !text.contains("presetAppliedHandoffCard") &&
                !text.contains("Text(\"Starter lists\")"),
            "\(name) must not remount leftover starter packs."
        )
    }

    try require(
        websites.contains("websiteSyncManager.addWebsite") &&
            macWebsites.contains("websiteSyncManager.addWebsite"),
        "Live Sites add must stay on WebsiteSyncManager."
    )

    try require(
        design.contains("Sites have no starter packs."),
        "DESIGN.md must lock that Sites have no starter packs."
    )
}

do {
    try run()
    print("Website preset packs verified: starter packs are gone; live Sites add one domain through sync.")
} catch {
    let message = "Website preset packs verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
