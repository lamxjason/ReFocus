import Foundation

enum ConnectedDeviceOpalCalmNoProofClutterError: Error, CustomStringConvertible {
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
        throw ConnectedDeviceOpalCalmNoProofClutterError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDeviceOpalCalmNoProofClutterError.violation(message)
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
        throw ConnectedDeviceOpalCalmNoProofClutterError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ConnectedDeviceOpalCalmNoProofClutterError.violation("Missing section end after \(start): \(end)")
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

    let connectedDetails = try section(
        settings,
        from: "private var connectedDevicesDetailsDisclosure: some View",
        to: "private var connectedDeviceSupportSection: some View"
    )
    let supportSection = try section(
        settings,
        from: "private var connectedDeviceSupportSection: some View",
        to: "private func connectedDeviceSupportActionLabel"
    )
    let primaryAction = try section(
        settings,
        from: "private var connectedDevicesFriendlyPrimaryActionTitle: String",
        to: "private var connectedDevicesLinkTone"
    )
    let handleSyncNextStep = try section(
        syncSignIn,
        from: "private func handleSyncNextStep() async",
        to: "private var syncRecoveryPanel: some View"
    )

    for token in [
        "connectedDevicesLinkedRows",
        "deviceRegistryRow(device)",
        "connectedDeviceSupportSection",
        "Text(\"Details\")",
        "Text(connectedDeviceDetailsExpanded ? \"Hide\" : \"Mac and iPhone\")"
    ] {
        try requireContains(connectedDetails, token, "Connected Devices details must read like a compact account/settings list.")
    }

    for token in [
        "connectedDeviceSupportActionLabel(\"Check blocking\"",
        "Menu {",
        "Label(\"Copy summary\"",
        "ShareLink(item: connectedDevicePairingProofReport)",
        "connectedDeviceSupportActionLabel(\"More\""
    ] {
        try requireContains(supportSection, token, "Connected Devices support actions must keep copy/share behind More.")
    }

    for token in [
        "return \"Save sites\"",
        "return \"Check \\(connectedDevicesOtherDeviceLabel)\"",
        "return \"Check sites\"",
        "return \"Start Focus\""
    ] {
        try requireContains(primaryAction, token, "Connected Devices primary action must be honest about what this device can do.")
    }

    try requireContains(handleSyncNextStep, "if !deviceRegistry.hasRecentlySeenOtherDevice {\n            onSignedIn()\n            return\n        }", "Sync Sign-In must not route users into another Settings screen when the instruction is to open the other device.")
    try requireContains(syncSignIn, "return \"Done\"", "Sync Sign-In other-device state must use a neutral completion action.")

    for banned in [
        "private var connectedDevicePairingHandoffSection",
        "private var connectedDevicePairingProofSection",
        "Text(\"NEXT\")",
        "Text(\"DETAILS\")",
        "copyConnectedDevicePairingHandoff",
    "connectedDeviceHandoffCopiedAt",
    "connectedDevicePairingHandoffPrimaryActionTitle",
        "connectedDevicePairingHandoffReport",
        "connectedDevicePairingHandoffSteps",
        "continueToRoute(tab: \"settings\", screen: \"connected-devices\")",
        "Open Mac and iPhone",
        "then check again",
        "opened recently",
        "is ready. Open"
    ] {
        try requireNotContains(settings + "\n" + syncSignIn, banned, "Connected Devices must not regress to proof-heavy or misleading setup behavior.")
    }

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for token in [
            "Connected Devices Opal Calm Plan Row",
            "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
            "https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71",
            "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
            "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
            "VerifyConnectedDeviceOpalCalmNoProofClutterContract.swift"
        ] {
            try requireContains(ledger, token, "Ledgers must record the current Opal/Calm connected-device simplification pass.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep live sync and blocking proof separate from this source/design pass.")

    print("Connected Devices Opal/Calm no-proof-clutter verified: visible details are simple rows, copy/share stays behind More, and Sync Sign-In stops routing the other-device instruction into Settings.")
} catch {
    let message = "Connected Devices Opal/Calm no-proof-clutter verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
