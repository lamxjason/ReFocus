import Foundation

enum PolicyProofPendingActionError: Error, CustomStringConvertible {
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
        throw PolicyProofPendingActionError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PolicyProofPendingActionError.violation(message)
    }
}

let iOSProtectionOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")

let pendingProofGate = "websiteSyncManager.isConnected && !websitePolicyProofIsReady && (deviceRegistry.hasRecentWebsitePolicyUnknown || deviceRegistry.hasRecentlySeenOtherDevice)"

try require(
    iOSProtectionOverview.contains(pendingProofGate),
    "iOS Protection overview must expose Sync Now while paired website-policy proof is missing or pending."
)

try require(
    macWebsites.contains(pendingProofGate),
    "macOS Websites must expose Sync Now while paired website-policy proof is missing or pending."
)

try require(
    iOSProtectionOverview.contains("try await websiteSyncManager.retryPendingWebsiteMutations()") &&
        iOSProtectionOverview.contains("await deviceRegistry.updateCurrentDeviceWebsitePolicy(domains: websiteSyncManager.domains)") &&
        iOSProtectionOverview.contains("try await deviceRegistry.fetchDevices()"),
    "iOS Protection overview Sync Now must retry queued website mutations, refresh this-device policy proof, and reload paired-device proof."
)

try require(
    macWebsites.contains("try await websiteSyncManager.retryPendingWebsiteMutations()") &&
        macWebsites.contains("await deviceRegistry.updateCurrentDeviceWebsitePolicy(domains: websiteSyncManager.domains)") &&
        macWebsites.contains("try await deviceRegistry.fetchDevices()"),
    "macOS Websites Sync Now must retry queued website mutations, refresh this-device policy proof, and reload paired-device proof."
)

print("Policy proof pending action verified: iOS and macOS keep Sync Now visible and refresh policy proof when paired-device evidence is pending.")
