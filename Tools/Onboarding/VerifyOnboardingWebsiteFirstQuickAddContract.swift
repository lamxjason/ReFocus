import Foundation

enum OnboardingWebsiteFirstQuickAddError: Error, CustomStringConvertible {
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
        throw OnboardingWebsiteFirstQuickAddError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingWebsiteFirstQuickAddError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OnboardingWebsiteFirstQuickAddError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw OnboardingWebsiteFirstQuickAddError.missingContract("Missing section end after \(start)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func sectionAfter(_ text: String, anchor: String, from start: String, to end: String) throws -> String {
    guard let anchorRange = text.range(of: anchor) else {
        throw OnboardingWebsiteFirstQuickAddError.missingContract("Missing anchor: \(anchor)")
    }
    let tail = String(text[anchorRange.lowerBound..<text.endIndex])
    return try section(tail, from: start, to: end)
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw OnboardingWebsiteFirstQuickAddError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iosWelcome = try section(contentView, from: "// MARK: - Welcome Step", to: "// MARK: - Sync Step")
    let iosSafari = try section(contentView, from: "// MARK: - Safari Step", to: "private var onboardingWebsitePresetPacksSection")
    let macWelcome = try sectionAfter(
        contentView,
        anchor: "struct MacOnboardingView",
        from: "private var welcomeStep: some View",
        to: "private var syncStep: some View"
    )

    try requireOrder(
        iosWelcome,
        [
            "title: \"Add sites\"",
            "subtitle: \"Start with the sites you keep opening. You can add more later.\"",
            "onboardingWebsitePresetPacksSection",
            "Text(websiteSyncManager.blockedWebsites.isEmpty ? \"Add websites\" : \"Continue\")",
            "Text(\"Skip for now\")"
        ],
        "iOS onboarding must put starter website packs on the first screen, then offer one honest next action."
    )

    try require(
        !iosSafari.contains("onboardingWebsitePresetPacksSection") &&
            iosSafari.contains("title: contentBlocker.isEnabled ? \"Safari is on\" : \"Turn on Safari\"") &&
            iosSafari.contains("title: \"Sites\""),
        "iOS Safari setup must focus on turning on this device, not repeat starter website packs."
    )

    try requireOrder(
        macWelcome,
        [
            "title: \"Add sites\"",
            "subtitle: \"Start with the sites you keep opening. You can add more later.\"",
            "macOnboardingWebsitePresetPacksSection",
            "primaryAction(hasWebsitePolicy ? \"Continue\" : \"Add websites\")",
            "secondaryAction(\"Skip for now\")"
        ],
        "macOS onboarding must put starter website packs on the first screen, then offer one honest next action."
    )

    try require(
        contentView.contains("ForEach(Array(WebsitePresetPack.starterPacks.prefix(3))) { preset in\n                macOnboardingPresetPackRow(preset)") &&
            contentView.contains("ForEach(Array(WebsitePresetPack.starterPacks.prefix(3))) { preset in\n                onboardingPresetPackRow(preset)"),
        "Both onboarding flows must keep starter packs capped to three choices."
    )

    try require(
        mobbinReferences.contains("Onboarding Website First Quick Add") &&
            mobbinReferences.contains("https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b") &&
            mobbinReferences.contains("https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245"),
        "Mobbin references must record the Opal setup/start and Calm onboarding flows used for this pass."
    )

    try require(
        developmentStatus.contains("Onboarding Website First Quick Add") &&
            developmentStatus.contains("VerifyOnboardingWebsiteFirstQuickAddContract.swift"),
        "Development status must record the onboarding website-first quick-add pass."
    )

    try require(
        designQA.contains("Onboarding Website First Quick Add") &&
            designQA.contains("starter lists now live on the first onboarding screen"),
        "Design QA must record the first-screen quick-add decision."
    )

    try require(
        physicalQA.contains("Onboarding Website First Quick Add") &&
            physicalQA.contains("does not prove Safari, Chrome, StoreKit, or live Mac/iPhone sync"),
        "Physical QA must keep runtime proof boundaries explicit for this onboarding pass."
    )

    print("Onboarding website-first quick add verified: first-run setup now starts with starter website lists, then moves to Mac/iPhone and local blocker setup.")
} catch {
    let message = "Onboarding website-first quick add verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
