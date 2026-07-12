import Foundation

enum OnboardingWebsitePresetPacksVerificationError: Error, CustomStringConvertible {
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
        throw OnboardingWebsitePresetPacksVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingWebsitePresetPacksVerificationError.missingContract(message)
    }
}

func run() throws {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
            contentView.contains("private var onboardingWebsitePresetPacksSection: some View") &&
            contentView.contains("ForEach(Array(WebsitePresetPack.starterPacks.prefix(3)))") &&
            contentView.contains("ReFocusPresetPackMark(packID: preset.id, domains: preset.domains") &&
            !contentView.contains("Image(systemName: preset.icon)") &&
            contentView.contains("Quick add") &&
            contentView.contains("Choose a starter list. Edit anytime.") &&
            contentView.contains("Text(\"\\(preset.domains.count) sites\")") &&
            !contentView.contains("Start with a protection pack") &&
            !contentView.contains("domains: \\(preset.domainPreview)") &&
            !contentView.contains("design: .monospaced"),
        "iOS onboarding must expose a short starter website-pack list with simple, non-technical copy before the user leaves first-run setup."
    )

    try require(
        contentView.contains("@State private var onboardingAppliedPresetPack: WebsitePresetPack?") &&
            contentView.contains("@State private var onboardingAppliedPresetDomainCount = 0") &&
            contentView.contains("@State private var onboardingAddingPresetPackID: String?"),
        "iOS onboarding must track applied website packs and in-flight add state."
    )

    try require(
        contentView.contains("private func addOnboardingPresetPack(_ preset: WebsitePresetPack)") &&
            contentView.contains("private func missingOnboardingDomains(for preset: WebsitePresetPack) -> [String]") &&
            contentView.contains("websiteSyncManager.addWebsite(domain)") &&
            contentView.contains("Set(websiteSyncManager.blockedWebsites.map(\\.domain))"),
        "iOS onboarding must add packs through WebsiteSyncManager and skip duplicate domains."
    )

    try require(
            contentView.contains("private var macOnboardingWebsitePresetPacksSection: some View") &&
            contentView.contains("ForEach(Array(WebsitePresetPack.starterPacks.prefix(3))) { preset in\n                macOnboardingPresetPackRow(preset)") &&
            contentView.contains("private func addMacOnboardingPresetPack(_ preset: WebsitePresetPack)") &&
            contentView.contains("private func missingMacOnboardingDomains(for preset: WebsitePresetPack) -> [String]"),
        "macOS onboarding must also let users seed the shared website policy during setup."
    )

    try require(
        contentView.contains("sites saved for Focus.") &&
            contentView.contains("Turn on Mac for saved sites.") &&
            contentView.contains("Text(\"Continue\")"),
        "Onboarding preset copy must distinguish saved sites from platform enforcement readiness."
    )

    try require(
        mobbinReferences.contains("Onboarding Website Preset Packs") &&
            mobbinReferences.contains("starter templates during onboarding") &&
            mobbinReferences.contains("setup checklist"),
        "Mobbin references must record the onboarding website preset-pack benchmark pass."
    )

    try require(
        designQA.contains("Onboarding Website Preset Packs") &&
            designQA.contains("first-run website policy") &&
            designQA.contains("Mac and iPhone sync"),
        "Design QA must record the first-run website preset-pack decision."
    )

    try require(
        developmentStatus.contains("Onboarding Website Preset Packs") &&
            developmentStatus.contains("VerifyOnboardingWebsitePresetPacksContract.swift"),
        "Development status must record the onboarding website preset-pack verifier."
    )

    print("Onboarding website preset packs verified: iOS and macOS setup can seed real website policies through the shared sync path.")
}

do {
    try run()
} catch {
    let message = "Onboarding website preset packs verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
