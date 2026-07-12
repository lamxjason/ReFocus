import Foundation

enum ActionableRealtimeRecoveryCopyError: Error, CustomStringConvertible {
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
        throw ActionableRealtimeRecoveryCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActionableRealtimeRecoveryCopyError.violation(message)
    }
}

let iOSProtectionOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")

let passiveWaitingCopy = [
    "as soon as realtime is ready",
    "will sync as soon",
    "will share these domains as soon"
]

for phrase in passiveWaitingCopy {
    try require(
        !iOSProtectionOverview.localizedCaseInsensitiveContains(phrase),
        "iOS Protection overview must not use passive realtime wait copy: \(phrase)"
    )

    try require(
        !macWebsites.localizedCaseInsensitiveContains(phrase),
        "macOS Websites must not use passive realtime wait copy: \(phrase)"
    )
}

try require(
    iOSProtectionOverview.contains("Tap Retry.") &&
        iOSProtectionOverview.contains("Text(deviceRegistry.hasRecentWebsitePolicyMismatch ? \"Update\" : \"Retry\")") &&
        iOSProtectionOverview.contains("let receiptAction = deviceRegistry.hasRecentWebsitePolicyMismatch ? \"Update\" : \"Retry\"") &&
        iOSProtectionOverview.contains("try await syncCoordinator.bootstrapDeviceSync()") &&
        iOSProtectionOverview.contains("try await websiteSyncManager.retryPendingWebsiteMutations()") &&
        !iOSProtectionOverview.contains("\"Sync Now\""),
    "iOS Protection overview must give signed-in users a concrete Update/Retry recovery action."
)

try require(
    macWebsites.contains("return \"Retry for iPhone.\"") &&
        macWebsites.contains("return \"Saved here. Retry for iPhone.\"") &&
        macWebsites.contains("try await syncCoordinator.bootstrapDeviceSync()") &&
        macWebsites.contains("try await websiteSyncManager.retryPendingWebsiteMutations()") &&
        !macWebsites.contains("Click Sync Now") &&
        !macWebsites.contains("\"Sync Now\""),
    "macOS Websites must give signed-in users a concrete Retry recovery action."
)

print("Actionable realtime recovery copy verified: signed-in website recovery uses Opal/Calm-style Update or Retry instead of passive waiting.")
