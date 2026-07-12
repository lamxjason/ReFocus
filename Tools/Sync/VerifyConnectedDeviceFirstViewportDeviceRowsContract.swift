import Foundation

enum ConnectedDeviceFirstViewportDeviceRowsContractError: Error, CustomStringConvertible {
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
        throw ConnectedDeviceFirstViewportDeviceRowsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDeviceFirstViewportDeviceRowsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw ConnectedDeviceFirstViewportDeviceRowsContractError.violation("\(message) Missing in order: \(token)")
        }
        searchStart = range.upperBound
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw ConnectedDeviceFirstViewportDeviceRowsContractError.violation("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw ConnectedDeviceFirstViewportDeviceRowsContractError.violation("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func sectionOrEOF(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw ConnectedDeviceFirstViewportDeviceRowsContractError.violation("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        return String(text[start.lowerBound..<text.endIndex])
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let wideSummary = try section(
        settings,
        from: "private var connectedDevicesFriendlySummaryWide: some View",
        to: "private var connectedDevicesFriendlySummaryStacked: some View"
    )
    let stackedSummary = try section(
        settings,
        from: "private var connectedDevicesFriendlySummaryStacked: some View",
        to: "private var connectedDevicesEyebrow: some View"
    )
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
    let accountStatus = try section(
        settings,
        from: "private var connectedDevicesSavedSitesAccountStatus: String",
        to: "private var connectedDevicesListChoicePreview: some View"
    )
    let detailsDisclosure = try section(
        settings,
        from: "private var connectedDevicesDetailsDisclosure: some View",
        to: "private func connectedDeviceFriendlyStatusRow"
    )

    try requireOrder(
        wideSummary,
        [
            "Text(connectedDevicesFriendlySubtitle)",
            "connectedDevicesFirstViewportDeviceRows",
            "connectedDevicesPrimaryActions"
        ],
        "Wide Connected Devices summary must keep Opal/Calm account rows between the subtitle and action."
    )
    try requireOrder(
        stackedSummary,
        [
            "Text(connectedDevicesFriendlySubtitle)",
            "connectedDevicesFirstViewportDeviceRows",
            "connectedDevicesPrimaryActions"
        ],
        "Stacked Connected Devices summary must keep Opal/Calm account rows before the action."
    )

    for token in [
        "connectedDevicesSavedSitesAccountRow",
        "accessibilityLabel(connectedDevicesFirstViewportAccessibilityLabel)",
        "Saved sites. \\(connectedDevicesSavedSitesAccountDetail) \\(connectedDevicesSavedSitesAccountStatus)."
    ] {
        try requireContains(firstRows, token, "Connected Devices first viewport must collapse to one Opal/Calm account row.")
    }

    for token in [
        #"Text("Saved sites")"#,
        "Text(connectedDevicesSavedSitesAccountDetail)",
        "Text(connectedDevicesSavedSitesAccountStatus)",
        ".foregroundStyle(AppTheme.textSecondary)",
        ".fill(AppTheme.elevatedBackground)"
    ] {
        try requireContains(accountRow, token, "Connected Devices account row must look like a quiet plan/settings row.")
    }

    try requireContains(accountMark, "WebsiteFaviconStack(", "Saved sites should use real site identity when available.")
    try requireContains(accountDetail, #"$99/year. Add sites once."#, "Plan copy must stay short and Calm/App Store-like.")
    try requireContains(accountDetail, #"Ready on Mac and iPhone."#, "Ready detail must state the buyer outcome.")
    try requireContains(accountStatus, #"return "Saved""#, "Ready status must avoid a technical proof label.")
    try requireNotContains(accountRow, "Capsule()", "First viewport row must not add status pills.")
    try requireNotContains(accountRow, "color:", "First viewport row must not introduce per-status colors.")

    for token in [
        "connectedDevicesLinkedRows",
        "deviceRegistryRow(device)",
        "connectedDeviceSupportSection",
        #"Text("Details")"#,
        #"Text(connectedDeviceDetailsExpanded ? "Hide" : "Mac and iPhone")"#
    ] {
        try requireContains(detailsDisclosure, token, "Connected Devices details must stay a sparse account/settings disclosure.")
    }

    for banned in [
        #"title: "Sites""#,
        "Saved sites ready",
        "Saved sites are saved.",
        "Check Mac and iPhone",
        "Use this list",
        "Devices linked",
        "Two devices are linked",
        "connectedDevicePairingHandoffSection",
        "connectedDevicePairingProofSection"
    ] {
        try requireNotContains(firstRows + detailsDisclosure, banned, "Connected Devices first viewport/details must not regress to old proof or list-choice language.")
    }

    let ledgerNeedles = [
        "Connected Devices Opal Calm Plan Row",
        "VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift",
        "Saved sites",
        "Mac and iPhone",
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

    print("Connected Devices first-view row verified: Opal/Calm account row shows saved sites, Mac and iPhone, and one action without list-choice or proof clutter.")
} catch {
    let message = "Connected Devices first-view row verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
