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
    let presetModel = try source("ReFocus/Core/Models/WebsitePresetPack.swift")
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
            presetModel.contains("struct WebsitePresetPack: Identifiable, Hashable") &&
            presetModel.contains("static let starterPacks: [WebsitePresetPack]") &&
            presetModel.contains("Deep work") &&
            presetModel.contains("Social") &&
            presetModel.contains("Video") &&
            presetModel.contains("News and shopping") &&
            presetModel.contains("youtube.com") &&
            presetModel.contains("tiktok.com") &&
            presetModel.contains("instagram.com") &&
            presetModel.contains("amazon.com") &&
            !presetModel.contains("Entertainment Lockdown") &&
            !presetModel.contains("News & Shopping Guard") &&
            !presetModel.contains("let icon: String") &&
            !presetModel.contains("icon: \""),
        "WebsitePresetPack must define friendly, named starter packs with real domain lists."
    )

    for (name, text) in [
        ("WebsiteListView", iosWebsites),
        ("MacWebsitesView", macWebsites)
    ] {
        try require(
                text.contains("private var websitePresetPacksSection: some View") &&
                text.contains("ForEach(WebsitePresetPack.starterPacks)") &&
                text.contains("presetPackCard(") &&
                text.contains("ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 26)") &&
                !text.contains("presetDomainIconStack") &&
                !text.contains("Image(systemName: preset.icon)") &&
                text.contains("Text(\"Starter lists\")") &&
                text.contains("VStack(spacing: 0)") &&
                text.contains("missingDomains.isEmpty ? \"Added\" : \"Add\"") &&
                text.contains("missingDomains(for: preset)"),
            "\(name) must expose starter website preset packs as one quiet real-domain starter-list stack with Add actions."
        )

        try require(
            text.contains("private func addPresetPack(_ preset: WebsitePresetPack)") &&
                text.contains("private func missingDomains(for preset: WebsitePresetPack) -> [String]") &&
                text.contains("websiteSyncManager.addWebsite(domain)") &&
                text.contains("Set(websiteSyncManager.blockedWebsites.map(\\.domain))"),
            "\(name) must add preset packs through the real WebsiteSyncManager path and skip duplicates."
        )
    }

    try require(
        iosWebsites.contains("Text(\"Starter lists\")") &&
            iosWebsites.contains("Add 5 at once") &&
            iosWebsites.contains("Add sites once. They appear on Mac and iPhone."),
        "iOS Websites empty setup must frame presets as simple starter lists beneath the Mac and iPhone saved-sites value."
    )

    try require(
        macWebsites.contains("Text(\"Starter lists\")") &&
            macWebsites.contains("Turn on Mac") &&
            macWebsites.contains("Add sites once. They appear on Mac and iPhone.") &&
            macWebsites.contains("iPhone"),
        "macOS Websites empty setup must frame presets as starter lists for Mac and iPhone value."
    )

    try require(
        mobbinReferences.contains("Website Preset Packs") &&
            mobbinReferences.contains("starter templates") &&
            mobbinReferences.contains("one-tap setup"),
        "Mobbin references must record the website preset-pack benchmark pass."
    )

    try require(
        designQA.contains("Website Preset Packs") &&
            designQA.contains("preset blocking lists") &&
            designQA.contains("one-tap policy setup"),
        "Design QA must record the preset-pack interaction decision."
    )

    try require(
        developmentStatus.contains("Website Preset Packs") &&
            developmentStatus.contains("VerifyWebsitePresetPacksContract.swift"),
        "Development status must record the preset-pack feature and verifier."
    )

    print("Website preset packs verified: iOS and macOS website setup expose Mobbin-backed, duplicate-safe starter policies through the real sync path.")
}

do {
    try run()
} catch {
    let message = "Website preset packs verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
