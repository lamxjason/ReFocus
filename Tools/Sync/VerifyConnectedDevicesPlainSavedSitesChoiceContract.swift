import Foundation

enum ConnectedDevicesPlainSavedSitesChoiceError: Error, CustomStringConvertible {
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
        throw ConnectedDevicesPlainSavedSitesChoiceError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDevicesPlainSavedSitesChoiceError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ConnectedDevicesPlainSavedSitesChoiceError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ConnectedDevicesPlainSavedSitesChoiceError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let panel = try section(settings, from: "private var connectedDevicesPanel: some View", to: "private var connectedDevicesFirstViewportDeviceRows: some View")
    let firstViewport = try section(settings, from: "private var connectedDevicesFirstViewportDeviceRows: some View", to: "private var connectedDevicesLinkedRows")
    let summaryCopy = try section(settings, from: "private var connectedDevicesFriendlyTitle: String", to: "private var connectedDevicesLinkTone: ReFocusLinkMark.Tone")
    let deviceDetails = try section(settings, from: "private var connectedDevicesThisDeviceFriendlyDetail: String", to: "private var connectedDevicesWebsiteFriendlyStatus: String")
    let websiteDetails = try section(settings, from: "private var connectedDevicesWebsiteFriendlyDetail: String", to: "private var connectedDevicePairingProofCopiedText")

    try requireContains(panel, #"return "Saved sites""#, "Connected Devices eyebrow should name the object once, like Opal settings rows.")
    try requireContains(summaryCopy, #"return "Block sites on Mac and iPhone""#, "Unpaid connected-device route should keep the concrete paid outcome.")
    try requireContains(summaryCopy, #"return "Saved sites""#, "Paid connected-device route should use a stable object title instead of a device-pair headline.")
    try requireContains(summaryCopy, #"return "$99/year. Add sites once.""#, "Plan subtitle should stay as sparse as Calm yearly-plan rows.")
    try requireNotContains(settings, "connectedDevicesPanelSubtitle", "Leftover unused connectedDevicesPanelSubtitle stays deleted. Live Settings mounts connectedDevicesFriendlyTitle / connectedDevicesFriendlySubtitle.")
    try requireNotContains(settings, "websiteSyncPairingDetail", "Leftover unused websiteSyncPairingDetail stays deleted. Live Settings pairing detail stays otherDevicePairingDetail.")
    try requireContains(settings, "Text(connectedDevicesFriendlyTitle)", "Live Settings still mounts connectedDevicesFriendlyTitle.")
    try requireContains(settings, "Text(connectedDevicesFriendlySubtitle)", "Live Settings still mounts connectedDevicesFriendlySubtitle.")
    try requireContains(summaryCopy, #"return "Check \(connectedDevicesOtherDeviceLabel).""#, "Missing-device subtitle should use the short visible action.")
    try requireContains(summaryCopy, #"if !connectedDevicesHasRecentExpectedOtherDevice { return "Check \(connectedDevicesOtherDeviceLabel)" }"#, "Primary action should name the device to check, not a generic retry.")

    try requireContains(firstViewport, #"Text("Saved sites")"#, "First viewport row should scan as the saved-sites object without repeating the page title.")
    try requireContains(firstViewport, #"return "Add sites once.""#, "First viewport detail should keep empty-state setup short.")
    try requireContains(firstViewport, #"return "Ready on Mac and iPhone.""#, "First viewport detail should confirm readiness plainly.")
    try requireContains(firstViewport, #"return "Check \(connectedDevicesOtherDeviceLabel).""#, "First viewport detail should avoid instruction-chain copy.")
    try requireContains(firstViewport, #"return "Saved""#, "First viewport status should avoid one-site count anchoring.")
    try requireNotContains(firstViewport, #"return "\(count) \(count == 1 ? "site" : "sites")""#, "First viewport must not sell the paid experience around a raw current site count.")

    for staleCopy in [
        #"return "Mac and iPhone""#,
        #"return "Saved sites on Mac and iPhone.""#,
        #"return "Save sites for Mac and iPhone.""#,
        #"return "Saving sites for Mac and iPhone.""#,
        #"return "Open ReFocus on \(connectedDevicesOtherDeviceLabel).""#,
        #"return "Check again""#
    ] {
        try requireNotContains(summaryCopy + firstViewport, staleCopy, "Connected Devices first viewport should not drift back to repetitive or instruction-chain device copy.")
    }

    try requireNotContains(deviceDetails + websiteDetails, #"return "Open ReFocus on \(connectedDevicesOtherDeviceLabel).""#, "Expanded device details should keep short action copy too.")

    let design = try source("DESIGN.md")
    try requireContains(design, "Leftover unused Settings pairing helpers `connectedDevicesPanelSubtitle` / `websiteSyncPairingDetail` stay deleted", "DESIGN.md must lock leftover unused Settings pairing helpers stay deleted.")

    let ledgerNeedles = [
        "Connected Devices Plain Saved Sites Choice",
        "VerifyConnectedDevicesPlainSavedSitesChoiceContract.swift",
        "Block sites on Mac and iPhone",
        "Ready on Mac and iPhone.",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18",
        "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the plain saved-sites connected-device pass.")
        }
        try requireContains(ledger, "does **not** prove", "Ledgers must preserve the physical proof boundary.")
    }

    print("Connected Devices plain saved-sites choice verified: first viewport is object-led, sparse, Opal/Calm-referenced, and avoids list-choice/count anchoring.")
} catch {
    let message = "Connected Devices plain saved-sites choice verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
