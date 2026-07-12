import Foundation

enum ConnectedDeviceOpalCalmCurrentGuardError: Error, CustomStringConvertible {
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
        throw ConnectedDeviceOpalCalmCurrentGuardError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDeviceOpalCalmCurrentGuardError.violation(message)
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
        throw ConnectedDeviceOpalCalmCurrentGuardError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ConnectedDeviceOpalCalmCurrentGuardError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func sectionOrEOF(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ConnectedDeviceOpalCalmCurrentGuardError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        return String(text[startRange.lowerBound..<text.endIndex])
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let firstRows = try section(
        settings,
        from: "private var connectedDevicesFirstViewportDeviceRows: some View",
        to: "private var connectedDevicesListChoicePreview: some View"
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
    let detailsDisclosure = try section(
        settings,
        from: "private var connectedDevicesDetailsDisclosure: some View",
        to: "private func connectedDeviceFriendlyStatusRow"
    )
    let supportSection = try section(
        settings,
        from: "private var connectedDeviceSupportSection: some View",
        to: "private func connectedDeviceSupportActionLabel"
    )
    let handleSyncNextStep = try section(
        syncSignIn,
        from: "private func handleSyncNextStep() async",
        to: "private var syncRecoveryPanel: some View"
    )

    for token in [
        "connectedDevicesSavedSitesAccountRow",
        "accessibilityLabel(connectedDevicesFirstViewportAccessibilityLabel)"
    ] {
        try requireContains(firstRows, token, "Connected Devices first viewport must use one plain saved-sites account row.")
    }

    for token in [
        #"Text("Saved sites")"#,
        "Text(connectedDevicesSavedSitesAccountDetail)",
        "Text(connectedDevicesSavedSitesAccountStatus)",
        ".fill(AppTheme.elevatedBackground)"
    ] {
        try requireContains(accountRow, token, "Connected Devices account row must stay sparse and Calm-like.")
    }

    for token in [
        "WebsiteFaviconStack(",
        "style: .bare"
    ] {
        try requireContains(accountMark, token, "Saved-sites account row must use real site identity when available.")
    }

    try requireContains(accountDetail, #"$99/year. Add sites once."#, "Plan-row copy must stay short.")
    try requireContains(accountDetail, #"Ready on Mac and iPhone."#, "Ready row must state the buyer outcome.")

    for token in [
        "connectedDevicesLinkedRows",
        "deviceRegistryRow(device)",
        "connectedDeviceSupportSection",
        #"Text("Details")"#,
        #"Text(connectedDeviceDetailsExpanded ? "Hide" : "Mac and iPhone")"#
    ] {
        try requireContains(detailsDisclosure, token, "Connected Devices details must stay a sparse Opal/Calm settings disclosure.")
    }

    for token in [
        "connectedDeviceSupportActionLabel(\"Check blocking\"",
        "Menu {",
        "Label(\"Copy summary\"",
        "ShareLink(item: connectedDevicePairingProofReport)",
        "connectedDeviceSupportActionLabel(\"More\""
    ] {
        try requireContains(supportSection, token, "Connected Devices support actions must stay behind More.")
    }

    for token in [
        #"return "Save on \(connectedDevicesCurrentDeviceNoun).""#,
        #"return "Saved on \(connectedDevicesCurrentDeviceNoun).""#,
        #"return "Ready on Mac and iPhone.""#,
        #"return "Add sites once.""#
    ] {
        try requireContains(settings, token, "Connected Devices copy must be short and outcome-led.")
    }

    try requireContains(handleSyncNextStep, "if !deviceRegistry.hasRecentlySeenOtherDevice {\n            onSignedIn()\n            return\n        }", "Sync Sign-In must stop after the other-device instruction instead of routing users into Settings.")
    try requireContains(syncSignIn, #"return "Done""#, "Sync Sign-In other-device state must use a calm completion action.")

    for banned in [
        #"title: "Sites""#,
        "Saved sites are saved.",
        "Saved sites ready",
        "They block during Focus on Mac and iPhone.",
        "Use this list",
        "Choose one list",
        "Choose list",
        "Devices linked",
        "Two devices are linked",
        "private var connectedDevicePairingHandoffSection",
        "private var connectedDevicePairingProofSection"
    ] {
        try requireNotContains(firstRows + "\n" + detailsDisclosure, banned, "Connected Devices first viewport and details must not regress to old choose-list or proof wording.")
    }

    for banned in [
        "Saved sites are saved.",
        "Saved sites ready",
        "Use this list",
        "Choose one list",
        "Choose list",
        "Devices linked",
        "Two devices are linked",
        "private var connectedDevicePairingHandoffSection",
        "private var connectedDevicePairingProofSection",
        "connectedDeviceHandoffCopiedAt",
        "connectedDevicePairingHandoffReport",
        "opened recently",
        "This device is on.",
        "is connected.",
        "continueToRoute(tab: \"settings\", screen: \"connected-devices\")"
    ] {
        try requireNotContains(settings + "\n" + syncSignIn, banned, "Connected Devices must not regress to old choose-list, proof, or telemetry wording.")
    }

    let ledgerNeedles = [
        "Connected Devices Opal Calm Plan Row",
        "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
        "https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71",
        "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
        "does **not** prove"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Connected Devices ledgers must cite the current Opal/Calm pass and physical-proof boundary.")
        }

        let currentSection = try sectionOrEOF(ledger, from: "Connected Devices Opal Calm Plan Row", to: "\n## ")
        try requireNotContains(currentSection, "WhatsApp", "Current connected-device pass must cite only Opal and Calm.")
    }

    print("Connected Device Opal/Calm current guard verified: one saved-sites account row, support behind More, and no old choose-list or proof-dashboard copy.")
} catch {
    let message = "Connected Device Opal/Calm current guard failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
