import Foundation

enum SettingsSyncStateClarityContractError: Error, CustomStringConvertible {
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

let settingsScreenshot = "scratch/qa/settings-sync-state-clarity-20260623/iphone17-settings-sync-state-clarity-final.png"
let connectedDevicesScreenshot = "scratch/qa/settings-sync-state-clarity-20260623/iphone17-connected-devices-sync-state-clarity-final.png"
let calmReferenceScreenshot = "scratch/mobbin/opal-calm-20260626/calm-settings-1.jpg"
let opalReferenceScreenshot = "scratch/mobbin/settings-sync-refs/opal-settings-subscription-live.jpg"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsSyncStateClarityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsSyncStateClarityContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsSyncStateClarityContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SettingsSyncStateClarityContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw SettingsSyncStateClarityContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let settingsCommandTitle = try section(settings, from: "private var settingsCommandTitle: String", to: "private var settingsCommandSubtitle: String")
    let settingsCommandSubtitle = try section(settings, from: "private var settingsCommandSubtitle: String", to: "private func settingsStatusChip")
    let syncSectionGate = try section(settings, from: "private var shouldShowSettingsDeviceSyncSection: Bool", to: "private var deviceSyncSection")
    let deviceSyncSection = try section(settings, from: "private var deviceSyncSection: some View", to: "private var dataPrivacyExportPanel")
    let premiumSubscriptionPanel = try section(settings, from: "private var premiumSubscriptionControlPanel: some View", to: "private func premiumSubscriptionActionLabel")
    let connectedTitle = try section(settings, from: "private var connectedDevicesFriendlyTitle: String", to: "private var connectedDevicesFriendlySubtitle: String")
    let connectedSubtitle = try section(settings, from: "private var connectedDevicesFriendlySubtitle: String", to: "private var connectedDevicesFriendlyPrimaryActionTitle: String")
    let connectedPrimaryAction = try section(settings, from: "private var connectedDevicesFriendlyPrimaryActionTitle: String", to: "private var connectedDevicesLinkTone")
    let connectedWebsiteDetail = try section(settings, from: "private var connectedDevicesWebsiteFriendlyDetail: String", to: "private var connectedDevicePairingProofCopiedText")

    for path in [settingsScreenshot, connectedDevicesScreenshot, calmReferenceScreenshot, opalReferenceScreenshot] {
        try requireFile(path)
    }

    try require(
        settingsCommandTitle.contains("if !premiumManager.isPremium { return \"Saved sites\" }") &&
            settingsCommandTitle.contains("if !supabaseManager.isAuthenticated { return \"Saved sites\" }") &&
            settingsCommandSubtitle.contains("Saved sites on Mac and iPhone.") &&
            settingsCommandSubtitle.contains("Sign in once. Saved sites on Mac and iPhone.") &&
            !settings.contains("Premium is active. This connects"),
        "Settings signed-out paid state must keep one plain saved-sites model and no old premium-active contradiction."
    )

    try require(
        syncSectionGate.contains("premiumManager.isPremium && supabaseManager.isAuthenticated") &&
            !syncSectionGate.contains("!premiumManager.isPremium") &&
            deviceSyncSection.contains("Text(\"Mac and iPhone\")") &&
            deviceSyncSection.contains("Text(\"Active\")") &&
            !deviceSyncSection.contains("Button(\"Sign In\")") &&
            !deviceSyncSection.contains("Button(\"Upgrade\")"),
        "The detailed Mac and iPhone module must be hidden until authenticated premium state and must not repeat sign-in or upgrade actions."
    )

    try require(
        premiumSubscriptionPanel.contains("Text(premiumManager.isPremium ? \"Active\" : \"Free plan\")") &&
            premiumSubscriptionPanel.contains("Text(billingSupportDetailsExpanded ? \"Hide\" : (premiumManager.isPremium ? \"Manage\" : \"View\"))") &&
            premiumSubscriptionPanel.contains("Billed by Apple. Saved sites stay in ReFocus.") &&
            premiumSubscriptionPanel.contains("\"Manage subscription\""),
        "Billing must read as a calm account row with short visible state and full App Store management inside disclosure."
    )

    let connectedErrorRange = connectedTitle.range(of: "hasPolicySyncFailure")
    let connectedReadyRange = connectedTitle.range(of: "return \"Saved sites\"")

    try require(
        connectedTitle.contains("if connectedDevicesHasExpectedOtherPolicyMismatch {") &&
            connectedTitle.contains("if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {") &&
            connectedTitle.contains("return \"Save sites\"") &&
            connectedSubtitle.contains("return connectedDevicesKeepCurrentListDetail") &&
            connectedSubtitle.contains("return connectedDevicesUpdateOtherDeviceDetail") &&
            connectedPrimaryAction.contains("return connectedDevicesUpdateOtherDeviceTitle") &&
            connectedWebsiteDetail.contains("return connectedDevicesKeepCurrentListDetail") &&
            connectedWebsiteDetail.contains("return connectedDevicesUpdateOtherDeviceDetail") &&
            settings.contains("private var connectedDevicesUpdateOtherDeviceTitle: String") &&
            settings.contains("\"Save sites\"") &&
            settings.contains("\"Check \\(connectedDevicesOtherDeviceLabel).\"") &&
            connectedErrorRange != nil &&
            connectedReadyRange != nil &&
            connectedErrorRange!.lowerBound < connectedReadyRange!.lowerBound,
        "Connected Devices update/error state must own the mismatch before any ready copy appears."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Settings Sync State Clarity") &&
                ledger.contains("VerifySettingsSyncStateClarityContract.swift") &&
                ledger.contains(settingsScreenshot) &&
                ledger.contains(connectedDevicesScreenshot) &&
                ledger.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509") &&
                ledger.contains("https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d"),
            "All ledgers must record the Settings Sync State Clarity pass with screenshots, verifier, and live Calm/Opal Mobbin references."
        )
    }

    try require(
        physicalQA.contains("Physical runtime remains blocked") &&
            physicalQA.contains("no valid Apple Development signing identity") &&
            physicalQA.contains("Developer Mode is disabled"),
        "Physical QA must keep runtime blocking/sync proof gated instead of claiming simulator proof as real enforcement."
    )

    print("Settings Sync State Clarity verified: Settings has one signed-out sync action, billing is row-simple, Connected Devices owns check state, and ledgers cite Opal/Calm Mobbin references.")
} catch {
    let message = "Settings Sync State Clarity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
