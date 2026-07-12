import Foundation

enum SettingsPremiumSyncAccountStateContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/settings-premium-sync-account-state-20260620/iphone17-settings-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsPremiumSyncAccountStateContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsPremiumSyncAccountStateContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsPremiumSyncAccountStateContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SettingsPremiumSyncAccountStateContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw SettingsPremiumSyncAccountStateContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let commandHeader = try section(
        settings,
        from: "private var settingsCommandHeader: some View",
        to: "private func settingsStatusChip"
    )

    try requireFile(screenshotPath)

    try require(
        commandHeader.contains("Text(settingsCommandTitle)") &&
            commandHeader.contains("Text(settingsCommandSubtitle)") &&
            !commandHeader.contains("Text(\"Same saved sites\")") &&
            !commandHeader.contains("Text(\"Save distracting sites once. Use them on Mac and iPhone.\")"),
        "Settings first card must use state-driven next-step copy instead of a static feature pitch."
    )

    try require(
        settings.contains("private var settingsCommandTitle: String") &&
            settings.contains("if !premiumManager.isPremium { return \"Saved sites\" }") &&
            settings.contains("if !supabaseManager.isAuthenticated { return \"Saved sites\" }") &&
            settings.contains("if websiteSyncManager.blockedWebsites.isEmpty { return \"Add sites\" }") &&
            settings.contains("return \"Saved sites\""),
        "Settings command title must separate upgrade, sign-in, add-sites, and ready states."
    )

    try require(
            settings.contains("private var settingsCommandSubtitle: String") &&
            settings.contains("Saved sites on Mac and iPhone.") &&
            settings.contains("Saved sites on Mac and iPhone.") &&
            settings.contains("Sign in once. Saved sites on Mac and iPhone.") &&
            settings.contains("Add sites once."),
        "Settings command subtitle must explain the active-premium sign-in state without repeating Premium status."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
                ledger.contains("Settings Premium Sync Account State") &&
                ledger.contains("VerifySettingsPremiumSyncAccountStateContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
                ledger.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
            "All ledgers must record the Settings Premium Sync Account State pass with screenshot evidence and Opal/Calm references."
        )
    }

    print("Settings premium sync account state verified: the first Settings card explains the current paid-account next step and evidence is ledgered.")
} catch {
    let message = "Settings premium sync account state verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
