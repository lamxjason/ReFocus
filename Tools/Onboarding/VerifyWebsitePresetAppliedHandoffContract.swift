import Foundation

enum WebsitePresetAppliedHandoffVerificationError: Error, CustomStringConvertible {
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
        throw WebsitePresetAppliedHandoffVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePresetAppliedHandoffVerificationError.missingContract(message)
    }
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw WebsitePresetAppliedHandoffVerificationError.missingContract(message)
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    for (name, text) in [
        ("WebsiteListView", iosWebsites),
        ("MacWebsitesView", macWebsites)
    ] {
        try require(
            text.contains("@State private var recentlyAppliedPresetPack: WebsitePresetPack?") &&
                text.contains("@State private var recentlyAppliedPresetDomainCount = 0"),
            "\(name) must remember the last applied preset pack and added-domain count."
        )

        try require(
            text.contains("private var presetAppliedHandoffCard: some View") &&
                text.contains("Text(presetHandoffDetail)") &&
                text.contains("private var presetHandoffDetail: String") &&
                !text.contains("private var handoffActionRow: some View") &&
                !text.contains("More website actions"),
            "\(name) must show a compact preset-applied receipt while the global next-action row owns setup/start/check."
        )

        try require(
            text.contains("recentlyAppliedPresetPack = preset") &&
                text.contains("recentlyAppliedPresetDomainCount = domainsToAdd.count") &&
                text.contains("presetAppliedHandoffCard"),
            "\(name) must reveal the handoff after a preset pack is added."
        )

        try requireOrder(
            text,
            "websiteBlockingTestRow",
            "presetAppliedHandoffCard",
            "\(name) must place the global next-action row before the preset receipt."
        )
    }

    try require(
            iosWebsites.contains("private var presetHandoffDetail: String") &&
            iosWebsites.contains("Starter sites saved. Turn on Safari first.") &&
            iosWebsites.contains("Starter sites saved here. See plan for Mac and iPhone.") &&
            iosWebsites.contains("Starter sites saved here. Sign in for Mac and iPhone.") &&
            iosWebsites.contains("Starter sites saved here. Open ReFocus on \\(otherDeviceShortTitle).") &&
            iosWebsites.contains("\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.") &&
            !iosWebsites.contains("text: premiumManager.isPremium ? \"Mac and iPhone\" : \"iPhone\""),
        "iOS preset receipt copy must stay state-derived, starter-site oriented, and free of chip soup or tiny paid-value counts."
    )

    try require(
            macWebsites.contains("private var presetHandoffDetail: String") &&
            macWebsites.contains("Starter sites saved. Turn on Mac.") &&
            macWebsites.contains("Starter sites saved. Turn on Mac first.") &&
            macWebsites.contains("Starter sites saved here. See plan for iPhone.") &&
            macWebsites.contains("Starter sites saved here. Sign in for iPhone.") &&
            macWebsites.contains("Starter sites saved here. Open iPhone.") &&
            macWebsites.contains("\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.") &&
            !macWebsites.contains("text: premiumManager.isPremium ? \"Mac and iPhone\" : \"Mac\""),
        "macOS preset receipt copy must stay state-derived, starter-site oriented, and free of chip soup or tiny paid-value counts."
    )

    try require(
        mobbinReferences.contains("Website Preset Applied Handoff") &&
            mobbinReferences.contains("setup complete") &&
            mobbinReferences.contains("next action"),
        "Mobbin references must record the preset-applied handoff benchmark pass."
    )

    try require(
        designQA.contains("Website Preset Applied Handoff") &&
            designQA.contains("post-save receipt") &&
            designQA.contains("global next-action"),
        "Design QA must record the preset-applied handoff decision."
    )

    try require(
        developmentStatus.contains("Website Preset Applied Handoff") &&
            developmentStatus.contains("VerifyWebsitePresetAppliedHandoffContract.swift"),
        "Development status must record the preset-applied handoff feature and verifier."
    )

    print("Website preset applied handoff verified: preset packs end in simple saved receipts while the global next-action row owns setup/start/check across iOS and macOS.")
}

do {
    try run()
} catch {
    let message = "Website preset applied handoff verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
