import Foundation

enum DeviceRegistryRealtimeContractError: Error, CustomStringConvertible {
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
        throw DeviceRegistryRealtimeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw DeviceRegistryRealtimeContractError.missingContract(message)
    }
}

func run() throws {
    let deviceRegistry = try source("ReFocus/Core/Managers/DeviceRegistryManager.swift")
    let syncCoordinator = try source("ReFocus/Core/Managers/SyncCoordinator.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")

    try require(
        deviceRegistry.contains("import Supabase") &&
            deviceRegistry.contains("private var realtimeChannel: RealtimeChannelV2?") &&
            deviceRegistry.contains("func subscribe() async throws") &&
            deviceRegistry.contains("channel(\"devices-\\(userId.uuidString)\")") &&
            deviceRegistry.contains("table: \"devices\"") &&
            deviceRegistry.contains("filter: .eq(\"user_id\", value: userId)") &&
            deviceRegistry.contains("subscribeWithError()"),
        "DeviceRegistryManager must subscribe to the current user's devices table."
    )

    try require(
        deviceRegistry.contains("private func handleRealtimeChange(_ change: AnyAction) async") &&
            deviceRegistry.contains("action.decodeRecord(as: DeviceInfo.self") &&
            deviceRegistry.contains("upsertLocalDevice(device)") &&
            deviceRegistry.contains("oldRecord[\"device_id\"]") &&
            deviceRegistry.contains("devices.removeAll { $0.deviceId == deviceId }"),
        "DeviceRegistryManager must merge realtime insert/update/delete events into local device state."
    )

    try require(
        deviceRegistry.contains("func unsubscribe() async") &&
            deviceRegistry.contains("await realtimeChannel?.unsubscribe()") &&
            deviceRegistry.contains("realtimeChannel = nil"),
        "DeviceRegistryManager must unsubscribe and clear its realtime channel."
    )

    try require(
        syncCoordinator.contains("async let devicesSub: () = DeviceRegistryManager.shared.subscribe()") &&
            syncCoordinator.contains("accountabilitySub, devicesSub") &&
            syncCoordinator.contains("await DeviceRegistryManager.shared.unsubscribe()") &&
            syncCoordinator.contains("DeviceRegistryManager.shared.clearLocalState()"),
        "SyncCoordinator must start and stop device-registry realtime with the paid sync graph."
    )

    for (name, file) in [
        ("Settings", settings),
        ("iOS Websites", websiteList),
        ("macOS Websites", macWebsites),
        ("Protection overview", blocksOverview)
    ] {
        try require(
            file.contains("hasRecentWebsitePolicyMatch") &&
                file.contains("hasRecentWebsitePolicyMismatch") &&
                file.contains("hasRecentWebsitePolicyUnknown"),
            "\(name) must consume live policy proof states from DeviceRegistryManager."
        )
    }

    print("Device registry realtime contract verified: paired-device policy proof updates through Supabase realtime, not only manual refresh.")
}

do {
    try run()
} catch {
    let message = "Device registry realtime contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
