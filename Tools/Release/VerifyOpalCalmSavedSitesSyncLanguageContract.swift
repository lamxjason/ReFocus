import Foundation

enum OpalCalmSavedSitesSyncLanguageError: Error, CustomStringConvertible {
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
let settingsScreenshot = "scratch/qa/settings-saved-sites-opal-calm-language-20260625/iphone17-settings-after.png"
let connectedDevicesScreenshot = "scratch/qa/settings-saved-sites-opal-calm-language-20260625/iphone17-connected-devices-after.png"
let syncSignInScreenshot = "scratch/qa/settings-saved-sites-opal-calm-language-20260625/iphone17-sync-signin-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OpalCalmSavedSitesSyncLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmSavedSitesSyncLanguageError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OpalCalmSavedSitesSyncLanguageError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OpalCalmSavedSitesSyncLanguageError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OpalCalmSavedSitesSyncLanguageError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let settingsCommandTitle = try section(settings, from: "private var settingsCommandTitle: String", to: "private var settingsCommandSubtitle: String")
    let settingsCommandSubtitle = try section(settings, from: "private var settingsCommandSubtitle: String", to: "private func settingsStatusChip")
    let detailsDisclosure = try section(settings, from: "private var syncHealthDetailsSection: some View", to: "private var syncHealthMetricGrid")
    let connectedTitle = try section(settings, from: "private var connectedDevicesFriendlyTitle: String", to: "private var connectedDevicesFriendlySubtitle: String")
    let connectedSubtitle = try section(settings, from: "private var connectedDevicesFriendlySubtitle: String", to: "private var connectedDevicesFriendlyPrimaryActionTitle: String")
    let connectedAccountRow = try section(settings, from: "private var connectedDevicesSavedSitesAccountRow: some View", to: "@ViewBuilder\n    private func connectedDevicesSavedSitesAccountMark")
    let connectedAccountDetail = try section(settings, from: "private var connectedDevicesSavedSitesAccountDetail: String", to: "private var connectedDevicesSavedSitesAccountStatus: String")
    let connectedAccountStatus = try section(settings, from: "private var connectedDevicesSavedSitesAccountStatus: String", to: "private var connectedDevicesListChoicePreview: some View")
    let signInHeader = try section(syncSignIn, from: "private var headerTitle: String", to: "private var primarySyncActionSection")
    let signInSnapshotRow = try section(syncSignIn, from: "private func linkedDeviceSnapshotRow", to: "private var linkedSavedSitesDetail")
    let signInRows = try section(syncSignIn, from: "private var linkedSavedSitesDetail: String", to: "private var premiumSetupHasProblem")

    for path in [settingsScreenshot, connectedDevicesScreenshot, syncSignInScreenshot] {
        try requireFile(path)
    }

    try requireContains(settings, ".navigationTitle(shouldPrioritizeConnectedDevicesRoutePanel ? \"Saved sites\"", "Connected-device route must be named for the object users manage.")
    try requireContains(settingsCommandTitle, "if !premiumManager.isPremium { return \"Saved sites\" }", "Settings first row must lead with saved sites, not an upsell slogan.")
    try requireContains(settingsCommandTitle, "if !supabaseManager.isAuthenticated { return \"Saved sites\" }", "Signed-out paid state must keep the same saved-sites object.")
    try requireContains(settingsCommandSubtitle, "Saved sites on Mac and iPhone.", "Unpaid Settings row must explain the paid value in one plain sentence.")
    try requireContains(settingsCommandSubtitle, "Sign in once. Saved sites on Mac and iPhone.", "Signed-out Settings row must give one plain account action.")
    try requireContains(settingsCommandSubtitle, "Saved sites on Mac and iPhone.", "Ready state must read like a receipt.")
    try requireContains(detailsDisclosure, "title: \"Mac and iPhone\"", "The lower disclosure should name the device pair instead of technical sync language.")

    try requireContains(connectedTitle, "return \"Block sites on Mac and iPhone\"", "Unpaid Connected Devices must sell the simple object relationship.")
    try requireContains(connectedTitle, "return \"Add sites\"", "Empty Connected Devices must avoid the redundant phrase Add saved sites.")
    try requireContains(connectedTitle, "return \"Saved sites\"", "Ready Connected Devices must keep the stable saved-sites title.")
    try requireContains(connectedSubtitle, "$99/year. Add sites once.", "Connected Devices unpaid copy must be one value sentence.")
    try requireContains(connectedSubtitle, "Add sites once.", "Connected Devices empty state must explain what adding does.")
    try requireContains(connectedSubtitle, "Ready on Mac and iPhone.", "Connected Devices ready state must avoid vague ready language.")
    try requireContains(connectedAccountRow, #"Text("Saved sites")"#, "Connected Devices first viewport must use one saved-sites account row.")
    try requireContains(connectedAccountDetail, #"$99/year. Add sites once."#, "Connected Devices plan-row detail must stay App Store-like.")
    try requireContains(connectedAccountDetail, #"Ready on Mac and iPhone."#, "Connected Devices plan-row ready state must state the paid outcome.")
    try requireContains(connectedAccountStatus, #"return "Saved""#, "Connected Devices plan-row status must avoid proof jargon.")

    try requireContains(signInHeader, "return \"Saved sites\"", "Sign-in sheet title must describe the saved object, not the transport.")
    try requireContains(signInHeader, "Sign in once", "Sign-in sheet must avoid instruction-chain copy.")
    try requireContains(signInHeader, "return \"Saved sites\"", "Signed-in sheet header must stay outcome-led.")
    try requireContains(signInSnapshotRow, ".fixedSize(horizontal: true, vertical: false)", "Sign-in row status pills must not collapse into blank dots.")
    try requireContains(signInRows, "Saved here. Sign in once.", "Saved local sites must not be called ready before sign-in.")
    try requireContains(syncSignIn, "Saved.", "Authenticated saved-sites copy can be a short receipt.")
    try requireContains(signInRows, "return savedWebsiteSetupCompleteText", "Authenticated saved-sites rows should use the shared receipt copy.")

    for oldPhrase in [
        "Sign in to sync",
        "Block saved sites",
        "Add saved sites",
        "Sync details",
        "Ready for Mac and iPhone.",
        "Sign in there with Apple.",
        "Block distracting sites on Mac and iPhone.",
        "Sign in here",
        "Then ",
        "then ",
        "Add sites once. They appear",
        "load the same sites"
    ] {
        try requireNotContains(settings, oldPhrase, "Settings source must not keep the old confusing sync copy.")
        try requireNotContains(syncSignIn, oldPhrase, "Sync sign-in source must not keep the old confusing sync copy.")
    }

    for syncOnlyOldPhrase in [
        "Ready on Mac and iPhone.",
        #"Save on \(connectedDevicesCurrentDeviceNoun)."#
    ] {
        try requireNotContains(syncSignIn, syncOnlyOldPhrase, "Sync sign-in source must not keep the old confusing sync copy.")
    }

    let ledgerNeedles = [
        "Settings Saved Sites Opal Calm Language",
        "VerifyOpalCalmSavedSitesSyncLanguageContract.swift",
        settingsScreenshot,
        connectedDevicesScreenshot,
        syncSignInScreenshot,
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm-only Settings saved-sites language pass.")
        }
    }

    print("Opal/Calm saved-sites sync language verified: Settings, Connected Devices, and Sign In use one saved-sites model with calm account-style statuses.")
} catch {
    let message = "Opal/Calm saved-sites sync language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
