import Foundation

enum ConnectedDevicePlainLanguageContractError: Error, CustomStringConvertible {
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
        throw ConnectedDevicePlainLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDevicePlainLanguageContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ConnectedDevicePlainLanguageContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ConnectedDevicePlainLanguageContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func sectionOrEOF(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ConnectedDevicePlainLanguageContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        return String(text[startRange.lowerBound..<text.endIndex])
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let titleSource = try section(
        settings,
        from: "private var connectedDevicesFriendlyTitle: String",
        to: "private var connectedDevicesFriendlySubtitle: String"
    )
    let subtitleSource = try section(
        settings,
        from: "private var connectedDevicesFriendlySubtitle: String",
        to: "private var connectedDevicesFriendlyPrimaryActionTitle: String"
    )
    let firstRows = try section(
        settings,
        from: "private var connectedDevicesFirstViewportDeviceRows: some View",
        to: "private var connectedDevicesFirstViewportAccessibilityLabel: String"
    )
    let accountRow = try section(
        settings,
        from: "private var connectedDevicesSavedSitesAccountRow: some View",
        to: "@ViewBuilder\n    private func connectedDevicesSavedSitesAccountMark"
    )
    let accountMark = try section(
        settings,
        from: "@ViewBuilder\n    private func connectedDevicesSavedSitesAccountMark",
        to: "private var connectedDevicesSavedSitesAccountDetail: String"
    )
    let accountDetail = try section(
        settings,
        from: "private var connectedDevicesSavedSitesAccountDetail: String",
        to: "private var connectedDevicesSavedSitesAccountStatus: String"
    )
    let rowDetails = try section(
        settings,
        from: "private var connectedDevicesThisDeviceFriendlyDetail: String",
        to: "private var connectedDevicePairingProofCopiedText: String"
    )
    let signInNextStep = try section(
        syncSignIn,
        from: "private func handleSyncNextStep() async",
        to: "private var syncRecoveryPanel: some View"
    )

    try requireContains(settings, #"Text("Details")"#, "Connected Devices disclosure must keep technical device status behind a plain Details row.")
    try requireContains(settings, #"Text(connectedDeviceDetailsExpanded ? "Hide" : "Mac and iPhone")"#, "Connected Devices collapsed details row must name Mac and iPhone without opening as a second setup step.")
    try requireContains(firstRows, "connectedDevicesSavedSitesAccountRow", "First viewport must collapse device status into one saved-sites row.")
    try requireContains(accountRow, #"Text("Saved sites")"#, "First viewport must name the saved object plainly.")
    try requireContains(accountRow, "Text(connectedDevicesSavedSitesAccountDetail)", "First viewport must use one plain detail line.")
    try requireContains(accountRow, "Text(connectedDevicesSavedSitesAccountStatus)", "First viewport must use one compact status.")
    try requireContains(accountMark, "WebsiteFaviconStack(", "Saved sites should use real site identity when available.")
    try requireContains(accountDetail, "BlockerIdentityHonestyPlanner.livePairDetail(", "Ready account row must name Mac and iPhone only after a catalog identity resolved.")
    try requireContains(accountDetail, #"return "Saved on both.""#, "Ready account row must keep the claimed saved-on-both phrase for identity gating.")
    try requireContains(accountDetail, #"return "Open ReFocus on \(connectedDevicesOtherDeviceLabel).""#, "Other-device state must name the device to open without an instruction chain.")
    try requireContains(subtitleSource, #"return "Add sites once.""#, "Empty state must point to the saved-sites action.")
    try requireContains(settings, #"return "Save on \(connectedDevicesCurrentDeviceNoun).""#, "Device setup copy must stay short and outcome-led.")
    try requireContains(settings, #"return "Saved on Mac and iPhone.""#, "Matched device rows must use a plain saved outcome.")
    try requireContains(settings, #"return "Saved on \(connectedDevicesCurrentDeviceNoun).""#, "Current-device rows must use concrete Mac/iPhone language.")
    try requireContains(signInNextStep, "if !deviceRegistry.hasRecentlySeenOtherDevice {\n            onSignedIn()\n            return\n        }", "Sync Sign-In must stop after sign-in instead of routing users into another Settings screen.")
    try requireContains(syncSignIn, #"return "Done""#, "Sync Sign-In other-device state must use a calm completion action.")

    for banned in [
        "Saved sites ready",
        "Saved sites are saved.",
        "Devices linked",
        "Two devices are linked",
        "is linked",
        "Use this list",
        "then check again",
        "continueToRoute(tab: \"settings\", screen: \"connected-devices\")"
    ] {
        try requireNotContains(titleSource + subtitleSource + rowDetails + signInNextStep, banned, "Connected Devices must not use stale proof or link wording.")
    }

    let ledgerNeedles = [
        "Connected Devices Opal Calm Plan Row",
        "VerifyConnectedDevicePlainLanguageContract.swift",
        "Save on Mac",
        "Saved on Mac and iPhone.",
        "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
        "https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71",
        "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm connected-device account-row pass.")
        }

        let currentSection = try sectionOrEOF(ledger, from: "Connected Devices Opal Calm Plan Row", to: "\n## ")
        try requireNotContains(currentSection, "WhatsApp", "Current connected-device pass must cite only Opal and Calm.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep live sync and blocking proof separate.")

    print("Connected Device plain language verified: Settings uses one Opal/Calm saved-sites row, no linked/proof copy, and Sync Sign-In stops after the other-device instruction.")
} catch {
    let message = "Connected Device Plain Language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
