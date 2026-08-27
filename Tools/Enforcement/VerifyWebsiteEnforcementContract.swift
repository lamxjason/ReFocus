import Foundation

enum WebsiteEnforcementContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)
    case forbiddenPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected website enforcement contract: \(message)"
        case .forbiddenPattern(let message):
            return "Forbidden website enforcement pattern found: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteEnforcementContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw WebsiteEnforcementContractError.missingPattern(message)
    }
}

func reject(_ condition: Bool, _ message: String) throws {
    if condition {
        throw WebsiteEnforcementContractError.forbiddenPattern(message)
    }
}

func body(of marker: String, in source: String) -> String {
    guard let markerRange = source.range(of: marker),
          let openingBrace = source[markerRange.upperBound...].firstIndex(of: "{") else {
        return ""
    }

    var depth = 0
    var bodyStart: String.Index?
    var index = openingBrace

    while index < source.endIndex {
        let character = source[index]
        if character == "{" {
            depth += 1
            if depth == 1 {
                bodyStart = source.index(after: index)
            }
        } else if character == "}" {
            depth -= 1
            if depth == 0, let bodyStart {
                return String(source[bodyStart..<index])
            }
        }

        index = source.index(after: index)
    }

    return ""
}

func run() throws {
    let websiteSync = try contents(of: "ReFocus/Core/Managers/WebsiteSyncManager.swift")
    let notifyBody = body(of: "private func notifyWebsitesChanged()", in: websiteSync)
    try require(!notifyBody.isEmpty, "Could not inspect WebsiteSyncManager.notifyWebsitesChanged.")
    try reject(
        notifyBody.contains("SafariContentBlockerManager.shared.updateBlockedDomains(domains)"),
        "WebsiteSyncManager must not write iOS Safari blocking rules directly because that blocks outside active focus contexts."
    )

    let enforcement = try contents(of: "ReFocus/Core/Managers/BlockEnforcementManager.swift")
    try require(
        enforcement.contains("func refreshSyncedWebsiteBlockingRules()"),
        "BlockEnforcementManager must own synced website blocker refreshes so iOS Safari rules follow active protection state."
    )

    let startBody = body(of: "func activate(for session: SharedTimerState)", in: enforcement)
    try require(
        startBody.contains("screenTimeEnforcer.applyBlocks(") ||
            startBody.contains("enableFilterAndWait("),
        "Starting a session must apply Screen Time or wait for the Mac Network Filter. Leftover unused startEnforcement stays deleted."
    )

    let stopBody = body(of: "func stopEnforcement()", in: enforcement)
    try require(
        stopBody.contains("refreshSyncedWebsiteBlockingRules()"),
        "Stopping enforcement must clear or disable synced website blocking rules."
    )

    let websitesChangedBody = body(of: "private func handleWebsitesChanged", in: enforcement)
    try require(
        websitesChangedBody.contains("refreshSyncedWebsiteBlockingRules()"),
        "Website changes must refresh platform blockers through BlockEnforcementManager while protection is active."
    )

    let accountabilityBody = body(of: "func activateAccountability()", in: enforcement)
    try require(
        accountabilityBody.contains("refreshSyncedWebsiteBlockingRules()"),
        "Accountability activation must also activate session-gated synced website rules."
    )

    let settings = try contents(of: "ReFocus/Features/Settings/SettingsView.swift")
    try require(
        settings.contains("blockEnforcementManager.refreshSyncedWebsiteBlockingRules()"),
        "Settings diagnostics refresh must respect session-gated website enforcement instead of forcing Safari rules active."
    )
    try require(
        settings.contains("contentBlockerRuleOutputIsAligned"),
        "Settings diagnostics must distinguish idle cleared rules from active Safari rules."
    )

    print("Website enforcement contract verified: synced website rules are session-gated and diagnostics respect active state.")
}

do {
    try run()
} catch {
    let message = "Website enforcement contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
