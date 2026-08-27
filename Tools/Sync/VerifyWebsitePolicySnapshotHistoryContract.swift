import Foundation

enum WebsitePolicySnapshotHistoryContractError: Error, CustomStringConvertible {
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
        throw WebsitePolicySnapshotHistoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePolicySnapshotHistoryContractError.missingContract(message)
    }
}

do {
    let manager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
    let blockedWebsite = try source("ReFocus/Core/Models/BlockedWebsite.swift")
    let design = try source("DESIGN.md")

    try require(
        !manager.contains("func restoreWebsitePolicySnapshot"),
        "Leftover unused restoreWebsitePolicySnapshot stays deleted."
    )
    try require(
        manager.contains("func addWebsite(_ domain: String)") &&
            manager.contains("func persistAddedWebsite(_ domain: String)") &&
            manager.contains("func removeWebsite(_ website: BlockedWebsite)") &&
            manager.contains("func reconcileWebsitePolicyMismatch()") &&
            manager.contains("func compareCloudWebsitePolicy()") &&
            manager.contains("private func recordWebsitePolicySnapshot(reason: WebsitePolicySnapshotRecord.Reason)"),
        "Live addWebsite / persistAddedWebsite / removeWebsite / reconcileWebsitePolicyMismatch / compareCloudWebsitePolicy / recordWebsitePolicySnapshot stay."
    )
    try require(
        manager.contains("struct WebsitePolicySnapshotRecord") &&
            blockedWebsite.contains("struct WebsitePolicySnapshot"),
        "Live WebsitePolicySnapshotRecord history and WebsitePolicySnapshot compare stay."
    )
    try require(
        design.contains("Leftover unused `restoreWebsitePolicySnapshot` stays deleted") &&
            design.contains("Live addWebsite / persistAddedWebsite / reconcileWebsitePolicyMismatch stay"),
        "DESIGN.md must lock leftover unused restoreWebsitePolicySnapshot stays deleted. Live addWebsite / persistAddedWebsite / reconcileWebsitePolicyMismatch stay."
    )

    print("Website policy snapshot history verified: leftover restoreWebsitePolicySnapshot stays deleted; live persist/reconcile/compare stay.")
} catch {
    let message = "Website policy snapshot history verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
