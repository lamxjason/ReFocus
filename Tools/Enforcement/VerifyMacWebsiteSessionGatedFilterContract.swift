import Foundation

enum MacWebsiteSessionGatedFilterContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected Mac website session-gated filter contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacWebsiteSessionGatedFilterContractError.missingFile(relativePath)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw MacWebsiteSessionGatedFilterContractError.missingPattern(message)
    }
}

func section(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw MacWebsiteSessionGatedFilterContractError.missingPattern("Missing section start: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw MacWebsiteSessionGatedFilterContractError.missingPattern("Missing section end: \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func run() throws {
    let websiteSync = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
    let enforcement = try source("ReFocus/Core/Managers/BlockEnforcementManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    let notifySection = try section(
        websiteSync,
        from: "private func notifyWebsitesChanged()",
        to: "private func syncWebsiteToRemote"
    )
    try requireContains(
        notifySection,
        "onWebsitesChanged?(domains)",
        "Website sync must still notify the enforcement coordinator when saved domains change."
    )
    try requireContains(
        notifySection,
        "DeviceRegistryManager.shared.updateCurrentDeviceWebsitePolicy(domains: policyDomains)",
        "Website sync must still publish policy fingerprints for Mac/iPhone sync proof."
    )
    try requireContains(
        notifySection,
        "Platform blockers are session-gated by BlockEnforcementManager.",
        "Website sync must document that saved domains are policy state, not always-on blocking state."
    )
    try requireNotContains(
        notifySection,
        "NetworkExtensionManager.shared.updateBlockedDomains(domains)",
        "WebsiteSyncManager must not push all saved domains directly into the Mac Network Filter."
    )

    try requireContains(
        enforcement,
        "private func handleWebsitesChanged(_ domains: Set<String>) {\n        refreshSyncedWebsiteBlockingRules()\n    }",
        "BlockEnforcementManager must remain the path that reacts to saved-domain changes."
    )
    try requireContains(
        enforcement,
        "private var activeWebsiteDomains: Set<String> {\n        guard isEnforcing else { return [] }",
        "BlockEnforcementManager must clear website domains when no blocking context is active."
    )
    try requireContains(
        enforcement,
        "private var macWebsitePolicyDomains: Set<String> {\n        guard isEnforcing else { return websiteSyncManager.domains }",
        "macOS Network Filter updates must stage saved domains while keeping blocking inactive outside Focus."
    )
    try requireContains(
        enforcement,
        "networkExtensionManager.updateBlockedDomains(macWebsitePolicyDomains, blockingIsActive: isEnforcing)",
        "macOS Network Filter updates must persist both staged domains and the active Focus flag."
    )
    try requireContains(
        enforcement,
        "enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)",
        "macOS Network Filter activation must use requested domains computed before the isEnforcing guard and explicitly mark blocking active."
    )
    try requireNotContains(
        enforcement,
        "networkExtensionManager.enableFilter(domains: activeWebsiteDomains, blockingIsActive: true)",
        "macOS Network Filter activation must not use activeWebsiteDomains while isEnforcing may still be false."
    )

    try requireContains(
        developmentStatus,
        "Mac Website Session-Gated Filter",
        "Development status must record the Mac session-gated filter correction."
    )
    try requireContains(
        physicalQA,
        "Mac Website Session-Gated Filter",
        "Physical QA must record that this is source/build proof, not real browser blocking proof."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/9e4d2571-bb01-421a-9d63-63154ac865f0",
        "Mobbin references must cite the inspected Opal policy/status reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the inspected WhatsApp linked-device status reference."
    )
    try requireContains(
        designQA,
        "Mac Website Session-Gated Filter",
        "Design QA must record the trust boundary between saved sites and active blocking."
    )

    print("Mac website session-gated filter verified: saved website sync stages domains for the Mac Network Filter, while browser blocking remains gated by active protection state.")
}

do {
    try run()
} catch {
    let message = "Mac website session-gated filter verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
