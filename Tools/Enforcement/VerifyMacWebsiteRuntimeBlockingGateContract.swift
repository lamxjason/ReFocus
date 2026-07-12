import Foundation

enum MacWebsiteRuntimeBlockingGateContractError: Error, CustomStringConvertible {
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
        throw MacWebsiteRuntimeBlockingGateContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsiteRuntimeBlockingGateContractError.missingContract(message)
    }
}

do {
    let manager = try source("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let blockEnforcement = try source("ReFocus/Core/Managers/BlockEnforcementManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        manager.contains("@Published private(set) var systemFilterIsEnabled: Bool = false") &&
            manager.contains("@Published private(set) var providerIsConfigured: Bool = false") &&
            manager.contains("@Published private(set) var savedPolicyDomainCount: Int = 0") &&
            manager.contains("@Published private(set) var lastPolicyUpdatedAt: Date?") &&
            manager.contains("private static let blockingIsActiveKey = \"networkFilterBlockingIsActive\""),
        "NetworkExtensionManager must expose persisted filter/config/policy state instead of only a loose enabled boolean."
    )

    try require(
        manager.contains("try await filterManager.saveToPreferences()") &&
            manager.contains("try await filterManager.loadFromPreferences()") &&
            manager.contains("providerIsConfigured = filterConfigurationIsValid(filterManager.providerConfiguration)") &&
            manager.contains("configuration.filterDataProviderBundleIdentifier == Self.filterProviderBundleIdentifier") &&
            manager.contains("status = \"Needs Setup\"") &&
            manager.contains("return isEnabled"),
        "NetworkExtensionManager must reload preferences and require the ReFocus provider before returning setup success."
    )

    try require(
        manager.contains("defaults.set(sortedDomains, forKey: Self.blockedDomainsKey)") &&
            manager.contains("savedDomains == normalizedDomains") &&
            manager.contains("NetworkExtensionError.policySaveFailed"),
        "NetworkExtensionManager must verify the App Group policy write before claiming a policy was saved."
    )

    try require(
            sharedWebsites.contains("await networkManager.loadFilterConfiguration()") &&
            sharedWebsites.contains("guard !macBlockingNeedsSignedBuild else {\n                openProtectionDiagnosticsFromPreset()\n                return\n            }") &&
            sharedWebsites.contains("if macBlockingNeedsSignedBuild { return \"Set up Mac\" }") &&
            sharedWebsites.contains("Chrome still opens.") &&
            sharedWebsites.contains("if macBlockingNeedsSignedBuild {\n                copyMacSignedBuildFixReport()\n                openProtectionDiagnosticsFromPreset()\n            } else {\n                openPlatformWebsiteProtectionSettings()"),
        "Shared Websites must refresh Mac filter state, route unsigned Mac builds to setup/diagnostics, and never open a saved site or settings pane as if blocking were active."
    )

    try require(
            macWebsites.contains("private var macWebsiteBlockingSetupDomains: Set<String>") &&
            macWebsites.contains("var domains = websiteSyncManager.domains") &&
            macWebsites.contains("await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)") &&
            macWebsites.contains("await networkManager.loadFilterConfiguration()") &&
            macWebsites.contains("Chrome still opens.") &&
            macWebsites.contains("Turn on Mac to block sites.") &&
            macWebsites.contains("if !networkManager.isEnabled { return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\" }") &&
            !macWebsites.contains("private var handoffActionRow: some View") &&
            macWebsites.contains("turnOnMacWebsiteBlocking(startFocusAfterSetup: true)") &&
            macWebsites.contains("if macBlockingNeedsSignedBuild {\n                copyMacSignedBuildFixReport()\n                openProtectionDiagnosticsFromPreset()\n            } else {\n                openMacWebsiteProtectionSettings()"),
        "Mac Websites setup must stage saved domains and let the global next-action row turn on Mac before entering Focus."
    )

    try require(
            macFocus.contains("@State private var isTurningOnMacBlocking = false") &&
            macFocus.contains("private func startRoutedFocusSession()") &&
            macFocus.contains("private func startRuntimeProofTestSession()") &&
            macFocus.contains("private var needsMacWebsiteBlockingSetup: Bool") &&
            macFocus.contains("private var macWebsiteBlockingSetupDomains: Set<String>") &&
            macFocus.contains("websiteSyncManager.domains.union(Set(activeModeWebsiteDomains))") &&
            !macFocus.contains("blockEnforcementManager.isEnforcing ? websiteSyncManager.domains.union(Set(activeModeWebsiteDomains)) : []") &&
            macFocus.contains("Chrome still opens.") &&
            macFocus.contains("Turn on Mac before testing.") &&
            macFocus.contains("if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }") &&
            macFocus.contains("return \"Set up Mac\"") &&
            macFocus.contains("return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\"") &&
            macFocus.contains("if !allowEmptyProtection && needsMacWebsiteBlockingSetup") &&
            macFocus.contains("await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)") &&
            macFocus.contains("if networkManager.activationFailureNeedsSignedBuild {\n                openProtectionDiagnostics()\n            } else {\n                openMacWebsiteProtectionSettings()"),
        "Mac Focus must stage saved website domains, reuse routed-start preflight, turn the primary Start action into setup while website blocking is not ready, and route signed-build failures to diagnostics."
    )

    try require(
        blockEnforcement.contains("let requestedWebsiteDomains = websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)") &&
            blockEnforcement.contains("let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)") &&
            blockEnforcement.contains("networkExtensionManager.updateBlockedDomains(macWebsitePolicyDomains, blockingIsActive: isEnforcing)") &&
            blockEnforcement.contains("guard isEnforcing else { return websiteSyncManager.domains }") &&
            blockEnforcement.contains("private var activeWebsiteDomains: Set<String>") &&
            blockEnforcement.contains("guard isEnforcing else { return [] }") &&
            !blockEnforcement.contains("networkExtensionManager.enableFilter(domains: activeWebsiteDomains, blockingIsActive: true)"),
        "Runtime enforcement must remain session-gated and activate the staged Mac website policy only during Focus."
    )

    try require(
        developmentStatus.contains("Mac Website Runtime Blocking Gate") &&
            designQA.contains("Mac Website Runtime Blocking Gate") &&
            physicalQA.contains("Mac Website Runtime Blocking Gate") &&
            mobbinReferences.contains("Mac Website Runtime Blocking Gate") &&
            mobbinReferences.contains("https://mobbin.com/screens/0185b47e-8a22-4611-bef0-6521895b4075") &&
            mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
            mobbinReferences.contains("https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd"),
        "Status, QA, physical-proof, and Mobbin ledgers must record the runtime blocking gate and fresh Opal references."
    )

    print("Mac website runtime blocking gate verified: saved domains can be staged, actual Mac browser blocking stays tied to active Focus, and Focus cannot start with websites until the Mac filter is ready.")
} catch {
    let message = "Mac website runtime blocking gate verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
