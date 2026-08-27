import Foundation

enum SettingsUtilityFirstViewportError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsUtilityFirstViewportError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsUtilityFirstViewportError.violation(message)
    }
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var lowerBound = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: lowerBound..<source.endIndex) else {
            throw SettingsUtilityFirstViewportError.violation("\(message) Missing ordered token: \(token)")
        }
        lowerBound = range.upperBound
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw SettingsUtilityFirstViewportError.violation("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw SettingsUtilityFirstViewportError.violation("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let settingsBody = try section(settings, from: "var body: some View", to: "private func handleNavigationRequest")
    let essentialsSection = try section(settings, from: "private var settingsEssentialsSection: some View", to: "private var settingsCommandHeader: some View")

    try require(
        settings.contains("Saved sites on Mac and iPhone") &&
            settings.contains("Saved sites on Mac and iPhone.") &&
            settings.contains("runSyncHealthPrimaryAction()") &&
            settings.contains("settingsEssentialsSection") &&
            settings.contains("settingsListGroup") &&
            settings.contains("syncHealthDetailsSection") &&
            !settings.contains("private var premiumSection") &&
            settings.contains("calmAccountEssentialsStack") &&
            settings.contains("premiumSubscriptionControlPanel") &&
            settings.contains("accountSection") &&
            settings.contains("featuresSection") &&
            !settings.contains("syncHealthControlRoom"),
        "Settings must keep one grouped Mac/iPhone essentials list, account, device sync, and feature controls reachable without the leftover unused premiumSection wrapper or the old duplicate control-room card."
    )

    try requireOrder(
        settingsBody,
        [
            "settingsEssentialsSection",
            "socialSection",
            "accountSection",
            "featuresSection",
            "aboutSection"
        ],
        "Settings body must stay utility-first: grouped essentials, accountability, device sync, then focus tools later."
    )

    try requireOrder(
        essentialsSection,
        [
            "settingsCommandHeader",
            "syncHealthDetailsSection",
            "minimalModeSettingsRow",
            "notificationsSettingsRow"
        ],
        "Settings essentials list must keep action, billing, details, Minimal Mode, and notifications together."
    )

    try require(
        settings.contains("Text(\"More focus tools\")") &&
            !settings.contains("Text(\"FOCUS FEATURES\")") &&
            !settings.contains("Companion is deprecated") &&
            !settings.contains("deprecated so protection"),
        "Settings feature toggles must read as secondary tools, and customer UI must not expose internal deprecated-feature language."
    )

    try require(
        developmentStatus.contains("Settings Utility First Viewport") &&
            designQA.contains("Settings Utility First Viewport") &&
            mobbinReferences.contains("Settings Utility First Viewport") &&
            physicalQA.contains("Settings Utility First Viewport"),
        "Status, design QA, Mobbin, and physical QA ledgers must record the Settings utility-first pass."
    )

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/99bada40-ea95-47ce-b326-3066790e09ab") &&
            mobbinReferences.contains("https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d"),
        "Mobbin ledger must cite the WhatsApp settings and Opal account/settings references for this pass."
    )

    try require(
        designQA.contains("ios-settings-final.png") &&
            developmentStatus.contains("VerifySettingsUtilityFirstViewportContract.swift"),
        "Ledgers must include final Settings screenshot proof and the verifier name."
    )

    print("Settings utility-first viewport verified: Settings keeps setup/account controls first and pushes feature tools lower.")
} catch {
    let message = "Settings utility-first viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
