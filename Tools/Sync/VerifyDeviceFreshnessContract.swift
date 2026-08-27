import Foundation

enum DeviceFreshnessContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw DeviceFreshnessContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw DeviceFreshnessContractError.missingContract(message)
    }
}

func run() throws {
    let deviceRegistry = try source("ReFocus/Core/Managers/DeviceRegistryManager.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        deviceRegistry.contains("static let recentDeviceThreshold: TimeInterval = 36 * 60 * 60") &&
            deviceRegistry.contains("var recentOtherDevices: [DeviceInfo]") &&
            !deviceRegistry.contains("staleOtherDevices") &&
            deviceRegistry.contains("var hasRecentlySeenOtherDevice: Bool") &&
            deviceRegistry.contains("var mostRecentOtherDevice: DeviceInfo?") &&
            deviceRegistry.contains("func isRecentlySeen(_ device: DeviceInfo, at date: Date = Date()) -> Bool"),
        "Device registry must expose recent paired-device state with a 36-hour freshness window. Leftover unused staleOtherDevices stays deleted."
    )

    for (name, file) in [
        ("Settings", settings),
        ("iOS Websites", websiteList),
        ("macOS Websites", macWebsites),
        ("Protection overview", blocksOverview),
        ("macOS onboarding", contentView)
    ] {
        try require(
            file.contains("hasRecentlySeenOtherDevice") || file.contains("hasRecentWebsitePolicyMatch"),
            "\(name) must use the fresh paired-device signal before showing green Mac and iPhone readiness."
        )
    }

    try require(
        settings.contains("Open ReFocus on \\(connectedDevicesOtherDeviceLabel).") &&
            settings.contains("Open ReFocus on \\(connectedDevicesOtherDeviceLabel) to refresh.") &&
            !settings.contains("Open app") &&
            !settings.contains("Another device was last seen") &&
            !settings.contains("The other device exists, but it has not checked in recently."),
        "Settings must explain stale paired-device state and recovery."
    )

    try require(
        !websiteList.contains("otherDeviceShortTitle") &&
            websiteList.contains("currentDeviceShortTitle") &&
            websiteList.contains("Open ReFocus on Mac.") &&
            !websiteList.contains("Other device is stale") &&
            !websiteList.contains("Open app"),
        "Leftover unused otherDeviceShortTitle stays deleted. Live currentDeviceShortTitle stays. iOS Websites must show stale paired-device state instead of green sync readiness."
    )

    try require(
        macWebsites.contains("Open ReFocus on iPhone to refresh.") &&
            !macWebsites.contains("Other device is stale") &&
            !macWebsites.contains("Open app"),
        "macOS Websites must show stale paired-device state instead of green sync readiness."
    )

    try require(
        blocksOverview.contains("return \"Open \\(pairedDeviceName).\"") &&
            blocksOverview.contains("Last opened \\(lastSeen). Open it again.") &&
            blocksOverview.contains("Open it again.") &&
            blocksOverview.contains("return \"Open\""),
        "Protection overview must separate stale paired records from ready paired protection."
    )

    try require(
        contentView.contains("deviceRegistry.currentDeviceIsRegistered") &&
            contentView.contains("deviceRegistry.hasRecentWebsitePolicyMatch") &&
            contentView.contains("Open ReFocus on Mac to refresh.") &&
            contentView.contains("Open ReFocus on iPhone to refresh."),
        "macOS onboarding readiness must require a recently active paired device with matching website-policy proof."
    )

    try require(
        developmentStatus.contains("swift Tools/Sync/VerifyDeviceFreshnessContract.swift") &&
            developmentStatus.contains("Device freshness"),
        "Development status must list the device freshness verifier and status."
    )

    try require(
        designQA.contains("Device freshness") &&
            physicalQA.contains("Device freshness"),
        "Design QA and physical QA ledgers must document device freshness evidence."
    )

    print("Device freshness contract verified: stale paired-device records cannot count as Mac and iPhone sync readiness.")
}

do {
    try run()
} catch {
    let message = "Device freshness contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
