import Foundation

enum SyncCoordinatorContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)
    case forbiddenPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected sync coordinator contract: \(message)"
        case .forbiddenPattern(let message):
            return "Forbidden sync coordinator pattern found: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SyncCoordinatorContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func firstMatch(_ pattern: String, in text: String) -> String? {
    guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
        return nil
    }

    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    guard let match = regex.firstMatch(in: text, range: range),
          let matchRange = Range(match.range(at: 1), in: text) else {
        return nil
    }

    return String(text[matchRange])
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw SyncCoordinatorContractError.missingPattern(message)
    }
}

func reject(_ condition: Bool, _ message: String) throws {
    if condition {
        throw SyncCoordinatorContractError.forbiddenPattern(message)
    }
}

func run() throws {
    let source = try contents(of: "ReFocus/Core/Managers/SyncCoordinator.swift")

    try require(
        source.contains("func subscribeAll() async throws"),
        "subscribeAll must be async throws so bootstrap and retry callers do not report success before subscriptions finish."
    )

    let subscribeBody = firstMatch(#"func subscribeAll\(\) async throws \{([\s\S]*?)\n    \}"#, in: source) ?? ""
    try require(!subscribeBody.isEmpty, "Could not inspect subscribeAll body.")
    try reject(
        subscribeBody.contains("syncTask = Task"),
        "subscribeAll must not hide subscription work inside an unawaited internal Task."
    )
    try require(
        subscribeBody.contains("try await") && subscribeBody.contains("DeviceRegistryManager.shared.registerCurrentDevice()"),
        "subscribeAll must await manager subscriptions and device registration before setting synced."
    )

    let bootstrapBody = firstMatch(#"func bootstrapDeviceSync\(\) async throws -> Bool \{([\s\S]*?)\n    \}"#, in: source) ?? ""
    try require(!bootstrapBody.isEmpty, "Could not inspect bootstrapDeviceSync body.")
    try require(
        bootstrapBody.contains("try await subscribeAll()"),
        "bootstrapDeviceSync must await throwing subscribeAll before returning true."
    )

    print("Sync coordinator contract verified: bootstrap waits for throwing realtime subscriptions and device registration.")
}

do {
    try run()
} catch {
    let message = "Sync coordinator contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
