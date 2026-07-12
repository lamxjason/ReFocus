import Foundation

enum SettingsSingleSyncPitchContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/settings-single-sync-pitch-20260623/iphone17-settings-single-sync-pitch.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsSingleSyncPitchContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsSingleSyncPitchContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsSingleSyncPitchContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SettingsSingleSyncPitchContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw SettingsSingleSyncPitchContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let body = try section(settings, from: "var body: some View", to: "private func handleNavigationRequest")
    let commandHeader = try section(settings, from: "private var settingsCommandHeader: some View", to: "private func settingsListGroup")
    let accountSection = try section(settings, from: "private var accountSection: some View", to: "private var shouldShowSettingsDeviceSyncSection")
    let syncSectionGate = try section(settings, from: "private var shouldShowSettingsDeviceSyncSection: Bool", to: "private var deviceSyncSection")
    let deviceSyncSection = try section(settings, from: "private var deviceSyncSection: some View", to: "private var dataPrivacyExportPanel")
    let dataPrivacySection = try section(settings, from: "private var dataPrivacyExportPanel: some View", to: "private func privacyExportMetric")

    try requireFile(screenshotPath)

    try require(
        body.contains("settingsEssentialsSection") &&
            body.contains("socialSection") &&
            body.contains("accountSection") &&
            body.range(of: "settingsEssentialsSection")!.lowerBound < body.range(of: "socialSection")!.lowerBound &&
            body.range(of: "socialSection")!.lowerBound < body.range(of: "accountSection")!.lowerBound,
        "Settings must still open with essentials, then accountability, then account/privacy support."
    )

    try require(
        commandHeader.contains("Text(settingsCommandTitle)") &&
            commandHeader.contains("Text(settingsCommandSubtitle)") &&
            commandHeader.contains("runSyncHealthPrimaryAction()") &&
            settings.contains("if !premiumManager.isPremium { return \"Saved sites\" }") &&
            settings.contains("if !premiumManager.isPremium { return \"See plan\" }") &&
            settings.contains("Saved sites on Mac and iPhone."),
        "Settings must keep the single unpaid Mac/iPhone value pitch in the first command row."
    )

    try require(
        accountSection.contains("if shouldShowSettingsDeviceSyncSection {") &&
            accountSection.contains("deviceSyncSection") &&
            accountSection.contains("dataPrivacyExportPanel") &&
            accountSection.contains("deleteAccountPanel") &&
            accountSection.range(of: "deviceSyncSection")!.lowerBound < accountSection.range(of: "dataPrivacyExportPanel")!.lowerBound,
        "Account section must gate the detailed sync module while keeping privacy and account controls reachable."
    )

    try require(
        syncSectionGate.contains("premiumManager.isPremium") &&
            syncSectionGate.contains("supabaseManager.isAuthenticated") &&
            !syncSectionGate.contains("!premiumManager.isPremium"),
        "The lower Mac and iPhone module must be a signed-in paid detail, not a second sign-in or unpaid upsell."
    )

    try require(
        deviceSyncSection.contains("Text(\"Mac and iPhone\")") &&
            deviceSyncSection.contains("Text(\"Active\")") &&
            deviceSyncSection.contains("connectedDevicesPanel") &&
            !deviceSyncSection.contains("Button(\"Sign In\")") &&
            !deviceSyncSection.contains("Button(\"Upgrade\")") &&
            !deviceSyncSection.contains("Text(\"Premium\")"),
        "Post-sign-in Mac and iPhone detail must show connected-device actions and must not repeat sign-in or upgrade."
    )

    try require(
            settings.contains("@State private var dataPrivacyDetailsExpanded = false") &&
            dataPrivacySection.contains("Export data or reset local picks") &&
            dataPrivacySection.contains("DisclosureGroup(isExpanded: $dataPrivacyDetailsExpanded)") &&
            dataPrivacySection.contains("Copy data export") &&
            dataPrivacySection.contains("Share data export") &&
            dataPrivacySection.contains("Reset app picks") &&
            dataPrivacySection.range(of: "Export data or reset local picks")!.lowerBound < dataPrivacySection.range(of: "DisclosureGroup(isExpanded: $dataPrivacyDetailsExpanded)")!.lowerBound,
        "Data & Privacy must stay compact by default, with export/reset details behind a disclosure instead of another text-heavy first-viewport card."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Current design reference rule: new wording and design-language passes use Opal and Calm only.") &&
                ledger.contains("Settings Opal Calm Sentence Case Sections") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509") &&
                ledger.contains("https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b") &&
                ledger.contains("https://mobbin.com/screens/2b27afad-7efd-4e3f-9aee-d5122e18d6a0") &&
                ledger.contains("https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1"),
            "All ledgers must record the current Opal/Calm Settings pass with screenshot evidence and only Opal/Calm references."
        )
    }

    print("Settings single sync pitch verified: unpaid Settings has one Mac/iPhone upgrade pitch, while detailed Mac and iPhone state moves behind Premium state.")
} catch {
    let message = "Settings single sync pitch verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
