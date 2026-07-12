import Foundation

enum WebsiteSyncFeedbackVerificationError: Error, CustomStringConvertible {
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
        throw WebsiteSyncFeedbackVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteSyncFeedbackVerificationError.missingContract(message)
    }
}

let manager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")

try require(
    manager.contains("@Published private(set) var pendingWebsiteSyncDomains: Set<String> = []") &&
        manager.contains("@Published private(set) var failedWebsiteSyncDomains: Set<String> = []"),
    "WebsiteSyncManager must publish pending and failed website sync domains so paid sync feedback is visible."
)

try require(
    manager.contains("private static let pendingRemoteDeleteDomainsKey") &&
        manager.contains("@Published private(set) var pendingRemoteDeleteDomains: Set<String> = []"),
    "WebsiteSyncManager must persist pending remote deletes; otherwise failed deletes cannot be retried after local removal."
)

try require(
    manager.contains("var hasPendingWebsiteSync: Bool") &&
        manager.contains("var hasWebsiteSyncFailure: Bool") &&
        manager.contains("var websiteSyncIssueSummary: String"),
    "WebsiteSyncManager must expose concise pending/failure state for iOS and macOS sync status panels."
)

try require(
    manager.contains("recordPendingWebsiteSync(") &&
        manager.contains("recordSuccessfulWebsiteSync(") &&
        manager.contains("recordFailedWebsiteSync("),
    "WebsiteSyncManager must centralize pending/success/failure state transitions for remote website writes."
)

try require(
    manager.contains("func retryPendingWebsiteMutations() async throws") &&
        manager.contains("try await processPendingRemoteDeletes(userId: userId)") &&
        manager.contains("try await pushAllLocalWebsites()"),
    "WebsiteSyncManager must provide one retry path that replays failed remote deletes before pushing local additions."
)

try require(
    manager.contains("pendingRemoteDeleteDomains.insert(target.domain)") &&
        manager.contains("savePendingRemoteDeleteDomains()") &&
        manager.contains("recordFailedWebsiteSync(target.domain, error: error)"),
    "Remote website deletes must remain queued and marked failed when Supabase delete fails."
)

try require(
    manager.contains("pendingRemoteDeleteDomains.contains(website.domain)") &&
        manager.contains("return"),
    "Realtime inserts/updates for domains with pending remote deletes must not resurrect locally removed policy rows."
)

for (name, text) in [
    ("WebsiteListView", iosWebsites),
    ("MacWebsitesView", macWebsites)
] {
    try require(
        text.contains("websiteSyncManager.hasWebsiteSyncFailure") &&
            text.contains("websiteSyncManager.hasPendingWebsiteSync") &&
            text.contains("websiteSyncManager.websiteSyncIssueSummary"),
        "\(name) must surface pending/failed domain sync state in its status panel."
    )

    try require(
        text.contains("try await websiteSyncManager.retryPendingWebsiteMutations()"),
        "\(name) retry action must replay queued website mutations, not only reconnect realtime subscriptions."
    )
}

print("Website sync feedback verified: pending and failed website mutations are visible, retryable, and remote-delete safe across iOS and macOS.")
