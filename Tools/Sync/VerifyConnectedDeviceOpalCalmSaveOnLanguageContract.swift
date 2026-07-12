import Foundation

enum ConnectedDeviceOpalCalmSaveOnLanguageError: Error, CustomStringConvertible {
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
        throw ConnectedDeviceOpalCalmSaveOnLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDeviceOpalCalmSaveOnLanguageError.violation(message)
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
        throw ConnectedDeviceOpalCalmSaveOnLanguageError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ConnectedDeviceOpalCalmSaveOnLanguageError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let app = try source("ReFocus/App/ReFocusApp.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let connectedSummary = try section(
        settings,
        from: "private var connectedDevicesFriendlyTitle: String",
        to: "private var connectedDevicesLinkTone: ReFocusLinkMark.Tone"
    )
    let detailsDisclosure = try section(
        settings,
        from: "private var connectedDevicesDetailsDisclosure: some View",
        to: "private func connectedDeviceFriendlyStatusRow"
    )

    for token in [
        #"return "Save on \(connectedDevicesCurrentDeviceNoun)""#,
        #"return "Check \(connectedDevicesOtherDeviceLabel)""#,
        #"return "Save""#,
        "connectedDevicesSavedSiteCountText",
        #"return "Saved""#,
        #"return "Save sites""#,
        #"return "Save again.""#
    ] {
        try requireContains(settings, token, "Connected Devices must use concrete Opal/Calm next-step language.")
    }

    try requireContains(detailsDisclosure, #"Text("Details")"#, "Connected Devices details must collapse behind a plain Details row.")
    try requireContains(detailsDisclosure, #"Text(connectedDeviceDetailsExpanded ? "Hide" : "Mac and iPhone")"#, "Collapsed details row must keep Mac/iPhone context visible.")
    try requireContains(settings, "private var connectedDevicesShouldShowSummaryMark: Bool {\n        false\n    }", "Connected Devices summary must stay text-led and avoid repeating saved-site icons above the Sites row.")
    try requireContains(connectedSummary, #"if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }"#, "Connected Devices primary action must name the current device.")
    try requireContains(connectedSummary, #"if !connectedDevicesHasRecentExpectedOtherDevice { return "Check \(connectedDevicesOtherDeviceLabel)" }"#, "Connected Devices primary action must make the other-device refresh explicit.")
    try requireContains(app, #"let requestsConnectedDevices = snapshotTargets.contains"#, "macOS Connected Devices snapshots must seed the connected-device route directly.")
    try requireContains(app, #"case "connected-devices", "device-management", "settings-connected-devices":"#, "macOS Connected Devices snapshots must recognize all connected-device QA routes.")
    try requireContains(app, "WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()", "macOS Connected Devices snapshots must seed multiple saved sites.")

    for (name, text) in [
        ("Settings", settings),
        ("PremiumPaywallView", paywall),
        ("SyncSignInView", syncSignIn),
        ("BlocksOverviewView", blocks),
        ("MacWebsitesView", macWebsites)
    ] {
        for banned in [
            "Saved sites stay here.",
            "Saved sites are ready here.",
            #"title: "Continue""#,
            #"buttonTitle: "Continue""#,
            #"return "Continue""#,
            #"Add device"#
        ] {
            try requireNotContains(text, banned, "\(name) must not regress to vague setup/device wording.")
        }
    }

    let ledgerNeedles = [
        "Connected Devices Save On Mac iPhone",
        "VerifyConnectedDeviceOpalCalmSaveOnLanguageContract.swift",
        "Save on Mac",
        "Check iPhone",
        "Details",
        "3 sites",
        "https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75",
        "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the current Opal/Calm connected-device save-on-language pass.")
        }
        try requireContains(ledger, "does **not** prove", "Ledgers must preserve the physical proof boundary.")
    }

    print("Connected Devices Opal/Calm save-on language verified: first viewport uses Save on Mac/iPhone, Check Mac/iPhone, Details, and real site counts without old setup copy.")
} catch {
    let message = "Connected Devices Opal/Calm save-on language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
