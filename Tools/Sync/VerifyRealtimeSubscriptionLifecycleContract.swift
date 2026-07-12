import Foundation

enum RealtimeSubscriptionLifecycleContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)
    case forbiddenPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing realtime subscription lifecycle contract: \(message)"
        case .forbiddenPattern(let message):
            return "Forbidden realtime subscription lifecycle pattern found: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw RealtimeSubscriptionLifecycleContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw RealtimeSubscriptionLifecycleContractError.missingPattern(message)
    }
}

func rejectRegex(_ pattern: String, in text: String, _ message: String) throws {
    let regex = try NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    if regex.firstMatch(in: text, range: range) != nil {
        throw RealtimeSubscriptionLifecycleContractError.forbiddenPattern(message)
    }
}

struct ManagerContract {
    let path: String
    let taskNames: [String]
}

let managers = [
    ManagerContract(path: "ReFocus/Core/Managers/WebsiteSyncManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/TimerSyncManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/FocusModeSyncManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/ScheduleSyncManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/UserSettingsSyncManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/UserStatsSyncManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/DeviceRegistryManager.swift", taskNames: ["realtimeTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/AccountabilityManager.swift", taskNames: ["requestChangesTask", "approvalChangesTask"]),
    ManagerContract(path: "ReFocus/Core/Managers/FamilyManager.swift", taskNames: ["lockChangesTask", "activityChangesTask", "memberChangesTask"])
]

func verifyManager(_ manager: ManagerContract) throws {
    let source = try contents(of: manager.path)

    try require(
        source.contains("private var subscriptionID = UUID()"),
        "\(manager.path) must track a subscription generation so stale subscribe attempts cannot attach."
    )
    try require(
        source.contains("await unsubscribe()"),
        "\(manager.path) subscribe must tear down an existing channel before creating a new one."
    )
    try require(
        source.contains("let subscriptionID = UUID()") && source.contains("self.subscriptionID = subscriptionID"),
        "\(manager.path) subscribe must stamp a new subscription generation."
    )
    try require(
        source.contains("guard self.subscriptionID == subscriptionID else") &&
            source.contains("await channel.unsubscribe()"),
        "\(manager.path) must close a channel if a stale subscribe attempt finishes late."
    )
    try require(
        source.contains("subscriptionID = UUID()"),
        "\(manager.path) unsubscribe must invalidate in-flight subscribe attempts."
    )
    try require(
        source.contains("await realtimeChannel?.unsubscribe()"),
        "\(manager.path) unsubscribe must detach the Supabase realtime channel."
    )

    for taskName in manager.taskNames {
        try require(
            source.contains("\(taskName)?.cancel()") && source.contains("\(taskName) = nil"),
            "\(manager.path) unsubscribe must cancel and clear \(taskName)."
        )
    }

    try rejectRegex(
        #"(?m)^\s*Task\s*\{\s*\n\s*for await"#,
        in: source,
        "\(manager.path) must not create untracked fire-and-forget realtime listener tasks."
    )
}

func run() throws {
    for manager in managers {
        try verifyManager(manager)
    }

    let settings = try contents(of: "ReFocus/Features/Settings/SettingsView.swift")
    try require(
        settings.contains("guard supabaseManager.isAuthenticated else {\n            await deviceRegistry.unsubscribe()\n            deviceRegistry.clearLocalState()"),
        "Settings unauthenticated refresh must unsubscribe the device registry before clearing local state."
    )

    print("Realtime subscription lifecycle contract verified: retries invalidate stale channels, listener tasks are cancellable, and settings clears after unsubscribe.")
}

do {
    try run()
} catch {
    let message = "Realtime subscription lifecycle contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
