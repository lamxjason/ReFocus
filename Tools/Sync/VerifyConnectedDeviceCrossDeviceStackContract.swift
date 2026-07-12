import Foundation

enum ConnectedDeviceCrossDeviceStackContractError: Error, CustomStringConvertible {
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
        throw ConnectedDeviceCrossDeviceStackContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ConnectedDeviceCrossDeviceStackContractError.violation(message)
    }
}

func section(in text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ConnectedDeviceCrossDeviceStackContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ConnectedDeviceCrossDeviceStackContractError.violation("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let firstViewportRows = try section(
    in: settings,
    from: "private var connectedDevicesFirstViewportDeviceRows: some View",
    to: "private var connectedDevicesFirstViewportAccessibilityLabel: String"
)
let accountRow = try section(
    in: settings,
    from: "private var connectedDevicesSavedSitesAccountRow: some View",
    to: "@ViewBuilder\n    private func connectedDevicesSavedSitesAccountMark"
)
let friendlySummary = try section(
    in: settings,
    from: "private var connectedDevicesFriendlySummary: some View",
    to: "private var connectedDevicesFriendlySummaryWide: some View"
)

try require(
    friendlySummary.contains("#if os(iOS)") &&
        friendlySummary.contains("connectedDevicesFriendlySummaryStacked") &&
        friendlySummary.contains("#elseif os(macOS)") &&
        friendlySummary.contains("ViewThatFits(in: .horizontal)") &&
        friendlySummary.range(of: "#if os(iOS)")!.lowerBound <
            friendlySummary.range(of: "connectedDevicesFriendlySummaryStacked")!.lowerBound,
    "Connected Devices must keep iPhone and iPad on the stacked summary while allowing macOS to use the wider settings layout."
)

    try require(
        firstViewportRows.contains("connectedDevicesSavedSitesAccountRow") &&
        accountRow.contains(#"Text("Saved sites")"#) &&
        accountRow.contains("Text(connectedDevicesSavedSitesAccountDetail)") &&
        accountRow.contains("Text(connectedDevicesSavedSitesAccountStatus)"),
    "Connected Devices first viewport must use one readable saved-sites account row."
    )

try require(
    !firstViewportRows.contains("ViewThatFits(in: .horizontal)") &&
        !firstViewportRows.contains("connectedDevicesCurrentDeviceRow") &&
        !firstViewportRows.contains("title: connectedDevicesCurrentDeviceLabel") &&
        !firstViewportRows.contains("title: connectedDevicesOtherDeviceTitle"),
    "Connected Devices first viewport must not regress to the old Sites/Mac/iPhone dashboard stack."
)

let ledgerNeedles = [
    "Connected Devices Opal Calm Plan Row",
    "VerifyConnectedDeviceCrossDeviceStackContract.swift",
    "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
    "https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71",
    "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
    "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
    "Saved sites",
    "Mac and iPhone",
    "`Saved sites` account row"
]

for needle in ledgerNeedles {
    try require(designQA.contains(needle), "DESIGN_QA.md missing evidence: \(needle)")
    try require(developmentStatus.contains(needle), "DEVELOPMENT_STATUS.md missing evidence: \(needle)")
    try require(mobbinReferences.contains(needle), "MOBBIN_REFERENCES.md missing evidence: \(needle)")
    try require(physicalQA.contains(needle), "PHYSICAL_DEVICE_QA.md missing evidence: \(needle)")
}

try require(
    physicalQA.contains("This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync."),
    "PHYSICAL_DEVICE_QA.md must keep the physical-device proof boundary."
)

print("Connected Devices cross-device row verified: iOS stays stacked, macOS can use the wide summary, and the first viewport is one saved-sites row.")
