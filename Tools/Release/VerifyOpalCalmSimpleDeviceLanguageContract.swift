import Foundation

enum OpalCalmSimpleDeviceLanguageError: Error, CustomStringConvertible {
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
        throw OpalCalmSimpleDeviceLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmSimpleDeviceLanguageError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OpalCalmSimpleDeviceLanguageError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OpalCalmSimpleDeviceLanguageError.violation("Missing section end after \(start): \(end)")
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
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let signInHeader = try section(syncSignIn, from: "private var headerTitle: String", to: "private var headerSubtitle: String")
    let signInNextStep = try section(syncSignIn, from: "private var syncNextStepTitle: String", to: "private func handleSyncNextStep")
    let connectedConflictCopy = try section(settings, from: "private var connectedDevicesKeepCurrentListTitle: String", to: "private func connectedDeviceRowMark")
    let connectedSummary = try section(settings, from: "private var connectedDevicesFriendlyTitle: String", to: "private var connectedDevicesLinkTone")
    let connectedFirstViewport = try section(settings, from: "private var connectedDevicesFirstViewportDeviceRows: some View", to: "private var connectedDevicesLinkedRows")
    let connectedHandoff = try section(settings, from: "private var connectedDevicesFriendlyPrimaryActionTitle: String", to: "private var connectedDevicesLinkTone") +
        section(settings, from: "private var connectedDeviceSupportSection: some View", to: "private var connectedDevicesCurrentDeviceIcon: String") +
        section(settings, from: "private var connectedDevicePairingProofReport: String", to: "private var currentWebsitePolicyFingerprintSummary")
    let settingsCommand = try section(settings, from: "private var settingsCommandTitle: String", to: "private var setupAccentColor")
    let syncHealth = try section(settings, from: "private var syncHealthTitle: String", to: "private var setupNeedsAttention")
    let macWebsiteStatus = try section(macWebsites, from: "private var websiteCommandSubtitle: String", to: "private var displayedWebsiteCount")
    let macWebsiteReceipts = try section(macWebsites, from: "private var websiteCommandSubtitle: String", to: "private var savedWebsiteBrowserOpenDetail")

    try requireNotContains(syncSignIn, "primarySyncActionTitle", "Leftover unused primarySyncActionTitle stays deleted. Live sign-in header and next-step titles stay.")
    try requireContains(signInHeader, "return \"Save on \\(currentDeviceName)\"", "Sync sign-in should name the concrete device setup action when setup is unfinished.")
    try requireContains(signInHeader, "return \"Add sites\"", "Sync sign-in should move empty saved-site setup to the object action.")
    try requireContains(signInNextStep, "return \"Save on \\(currentDeviceName)\"", "Sync sign-in recovery should name the concrete device setup action.")
    try requireContains(signInNextStep, "return \"Add sites\"", "Empty saved-site setup should stay object-led.")
    try requireContains(signInNextStep, "return \"Open \\(otherDeviceName)\"", "Paired-device setup should name the concrete device to open.")
    try requireContains(signInNextStep, "return \"Start Focus\"", "Completed setup should lead to the focus action.")
    try requireContains(signInNextStep, "return \"Add sites after setup.\"", "Recovery detail should stay broad and avoid one-site framing.")

    try requireContains(connectedConflictCopy, "\"Save sites\"", "Conflict state should name the object action.")
    try requireContains(connectedConflictCopy, "\"Save again.\"", "Conflict detail should avoid list-choice language.")
    try requireContains(connectedSummary, "return \"Check \\(connectedDevicesOtherDeviceLabel)\"", "Connected Devices should name the device to check instead of using a generic continue action.")
    try requireNotContains(settings, "connectedDevicesShouldShowListChoicePreview", "Leftover unused list-choice preview gate stays deleted. Live connectedDevicesSavedSitesAccountStatus stays.")
    try requireNotContains(settings, "connectedDevicesListChoicePreview", "Leftover unused connectedDevicesListChoicePreview stays deleted. Live pairing first viewport stays.")
    try requireContains(connectedFirstViewport, "connectedDevicesSavedSitesAccountRow", "First viewport must keep the live saved-sites pairing row.")
    try requireContains(connectedFirstViewport, "connectedDevicesSavedSitesAccountStatus", "Live connectedDevicesSavedSitesAccountStatus stays.")
    try requireContains(connectedHandoff, "return \"Sign in\"", "Expanded steps should use one account action.")
    try requireContains(connectedHandoff, "return \"Add sites\"", "Expanded steps should describe the object, not sync mechanics.")
    try requireContains(connectedHandoff, "connectedDevicePairingProofActionLabel(\"Share summary\"", "Support actions should stay sentence-case and calm.")

    for oldPhrase in [
        "Use this list",
        "Use this Mac list",
        "Use this iPhone list",
        "Two saved lists",
        "needs these sites",
        "Pick which saved sites",
        "Open ReFocus on Mac and iPhone once",
        "Open Mac and iPhone once",
        "Open iPhone once",
        "Open ReFocus on iPhone once",
        "Add \\(connectedDevicesCurrentDeviceNoun)",
        "Add \\(currentDeviceName)",
        "Mac and iPhone differ",
        "has not checked saved sites",
        "Finish sync setup",
        "Finish device setup",
        "one saved site",
        "1 site"
    ] {
        try requireNotContains(signInHeader + signInNextStep, oldPhrase, "Sync sign-in must stay Opal/Calm-simple.")
        try requireNotContains(settingsCommand + syncHealth + connectedConflictCopy + connectedSummary + connectedFirstViewport + connectedHandoff, oldPhrase, "Settings connected-device copy must stay Opal/Calm-simple.")
        try requireNotContains(macFocus + macWebsiteStatus + macWebsiteReceipts, oldPhrase, "Mac saved-site copy must stay Opal/Calm-simple.")
    }

    let ledgerNeedles = [
        "Opal Calm Simple Device Language",
        "VerifyOpalCalmSimpleDeviceLanguageContract.swift",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
        "https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm-only simple device language pass.")
        }
    }

    let design = try source("DESIGN.md")
    try requireContains(design, "Leftover unused `primarySyncActionTitle` stays deleted", "DESIGN.md must lock leftover unused primarySyncActionTitle stays deleted.")

    try requireContains(
        physicalQA,
        "This pass does **not** prove live Mac/iPhone sync or real blocking.",
        "Physical QA must keep the proof boundary."
    )

    print("Opal/Calm simple device language verified: saved-sites setup uses one calm Mac/iPhone model without list-choice or open-once copy.")
} catch {
    let message = "Opal/Calm simple device language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
