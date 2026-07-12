import Foundation

enum MacNetworkFilterFocusActivationContractError: Error, CustomStringConvertible {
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
        throw MacNetworkFilterFocusActivationContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacNetworkFilterFocusActivationContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

do {
    let provider = try source("ReFocusNetworkFilter/NetworkFilterProvider.swift")
    let manager = try source("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let enforcement = try source("ReFocus/Core/Managers/BlockEnforcementManager.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        provider,
        "private static let blockingIsActiveKey = \"networkFilterBlockingIsActive\"",
        "The Network Filter provider must read a separate active-focus flag, not treat every saved policy as active blocking."
    )
    try requireContains(
        provider,
        "guard blockingIsActive else {\n            return NEFilterNewFlowVerdict.allow()\n        }",
        "The Network Filter provider must allow browser traffic while Focus is not active, even when saved domains are staged."
    )
    try requireContains(
        manager,
        "func enableFilter(domains: Set<String>, blockingIsActive: Bool = false)",
        "NetworkExtensionManager must let setup stage domains without activating blocking."
    )
    try requireContains(
        manager,
        "func enableFilterAndWait(domains: Set<String>, blockingIsActive: Bool = false) async -> Bool",
        "The awaited Mac setup path must carry the active-focus flag."
    )
    try requireContains(
        manager,
        "saveDomainsToAppGroup(domains, blockingIsActive: blockingIsActive)",
        "NetworkExtensionManager must persist the active-focus flag with the staged domains."
    )
    try requireContains(
        enforcement,
        "let requestedWebsiteDomains = websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)",
        "Starting Focus must compute the requested website policy before the active-state guard can hide it."
    )
    try requireContains(
        enforcement,
        "let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)",
        "Starting Focus must explicitly activate browser blocking for the requested website policy and wait for macOS to accept it."
    )
    try requireNotContains(
        enforcement,
        "networkExtensionManager.enableFilter(domains: activeWebsiteDomains, blockingIsActive: true)",
        "Starting Focus must not activate from activeWebsiteDomains while isEnforcing may still be false."
    )
    try requireContains(
        enforcement,
        "networkExtensionManager.updateBlockedDomains(macWebsitePolicyDomains, blockingIsActive: isEnforcing)",
        "Website changes must preserve whether Focus is currently active when refreshing the Mac policy."
    )
    try requireContains(
        enforcement,
        "guard isEnforcing else { return websiteSyncManager.domains }",
        "Mac website policy refresh must stage saved domains while Focus is off."
    )
    try requireContains(
        macWebsites,
        "websiteSyncManager.domains",
        "The Mac website setup path must stage the actual saved website domains, not an empty policy."
    )
    try requireNotContains(
        macWebsites,
        "blockEnforcementManager.isEnforcing ? websiteSyncManager.domains : []",
        "Mac website setup must not send an empty policy just because Focus has not started yet."
    )
    try requireContains(
        macFocus,
        "websiteSyncManager.domains.union(Set(activeModeWebsiteDomains))",
        "Mac Focus setup must stage the actual saved and mode website domains before Focus starts."
    )
    try requireNotContains(
        macFocus,
        "blockEnforcementManager.isEnforcing ? websiteSyncManager.domains.union(Set(activeModeWebsiteDomains)) : []",
        "Mac Focus setup must not send an empty policy just because Focus has not started yet."
    )
    try requireContains(
        macFocus,
        "startRoutedFocusSession()",
        "Mac start-session routes must run the guarded Focus start path instead of only navigating to Focus."
    )
    try requireContains(
        macWebsites,
        "turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
        "Saved-site handoff must be able to turn on the Mac filter and continue into Focus from one action."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Mac Website Focus Activation Gate",
            "Status, design, Mobbin, and physical QA ledgers must record the focus-activation gate."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the Opal setup/start pattern used for the one-action handoff."
    )

    print("Mac Network Filter focus activation verified: saved website domains can be staged, but browser traffic drops only while Focus is active.")
} catch {
    let message = "Mac Network Filter focus activation verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
