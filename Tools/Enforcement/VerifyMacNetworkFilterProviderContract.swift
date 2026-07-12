import Foundation

enum MacNetworkFilterProviderContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected macOS network filter contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacNetworkFilterProviderContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw MacNetworkFilterProviderContractError.missingPattern(message)
    }
}

func run() throws {
    let project = try contents(of: "ReFocus.xcodeproj/project.pbxproj")
    try require(
        project.contains("ReFocusNetworkFilter") &&
            project.contains("ReFocusNetworkFilter.appex") &&
            project.contains("platformFilters = (\n\t\t\t\tmacos,"),
        "The Xcode project must declare and macOS-filter a ReFocusNetworkFilter extension target/product."
    )

    let info = try contents(of: "ReFocusNetworkFilter/Info.plist")
    try require(
        info.contains("com.apple.networkextension.filter-data") &&
            info.contains("$(PRODUCT_MODULE_NAME).NetworkFilterProvider"),
        "ReFocusNetworkFilter Info.plist must declare an NEFilterDataProvider extension principal class."
    )

    let entitlements = try contents(of: "ReFocusNetworkFilter/ReFocusNetworkFilter.entitlements")
    try require(
        entitlements.contains("com.apple.developer.networking.networkextension") &&
            entitlements.contains("content-filter-provider") &&
            entitlements.contains("group.com.refocus.shared"),
        "The macOS filter provider must carry content-filter and App Group entitlements."
    )

    let manager = try contents(of: "ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let settings = try contents(of: "ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try contents(of: "DEVELOPMENT_STATUS.md")
    let designQA = try contents(of: "DESIGN_QA.md")
    let physicalQA = try contents(of: "PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try contents(of: "MOBBIN_REFERENCES.md")
    try require(
        manager.contains("static let filterProviderBundleIdentifier") &&
            manager.contains("filterConfig.filterDataProviderBundleIdentifier = Self.filterProviderBundleIdentifier") &&
            manager.contains("filterConfig.filterSockets = true"),
        "NetworkExtensionManager must explicitly point NEFilterManager at the ReFocus filter data provider."
    )
    try require(
        manager.contains("Self.blockedDomainsKey") &&
            manager.contains("CFNotificationCenterPostNotification"),
        "NetworkExtensionManager must persist blocked domains to the App Group and notify the provider after changes."
    )

    let provider = try contents(of: "ReFocusNetworkFilter/NetworkFilterProvider.swift")
    try require(
        provider.contains("final class NetworkFilterProvider: NEFilterDataProvider") &&
            provider.contains("override func handleNewFlow(_ flow: NEFilterFlow) -> NEFilterNewFlowVerdict"),
        "The provider must subclass NEFilterDataProvider and decide each new flow."
    )
    try require(
        provider.contains("final class FilterStartupCompletion: @unchecked Sendable") &&
            provider.contains("NEFilterRule(") &&
            provider.contains("__remoteNetwork: nil") &&
            provider.contains("protocol: .TCP") &&
            provider.contains("protocol: .UDP") &&
            provider.contains("direction: .outbound") &&
            provider.contains("action: .filterData") &&
            provider.contains("NEFilterSettings(") &&
            provider.contains("rules: [outboundTCPRule, outboundUDPRule]") &&
            provider.contains("let startupCompletion = FilterStartupCompletion(completionHandler)") &&
            provider.contains("apply(filterSettings)") &&
            provider.contains("startupCompletion.complete(error)"),
        "The provider must apply outbound TCP and UDP filter settings so macOS sends browser website flows, including Chrome QUIC attempts, to the data provider."
    )
    try require(
        provider.contains("UserDefaults(suiteName:") &&
            provider.contains("blockedDomains") &&
            provider.contains("normalizedHost") &&
            provider.contains("matchesBlockedDomain") &&
            provider.contains("recordRuntimeDecision(host: host, blocked: shouldBlock)") &&
            provider.contains("networkFilterLastBlockedHost") &&
            provider.contains("networkFilterBlockedFlowCount") &&
            provider.contains("NEFilterNewFlowVerdict.drop()") &&
            provider.contains("NEFilterNewFlowVerdict.allow()"),
        "The provider must read App Group domains and drop matching host flows while allowing unrelated traffic."
    )
    try require(
        manager.contains("@Published private(set) var lastBlockedHost: String?") &&
            manager.contains("@Published private(set) var lastBlockedAt: Date?") &&
            manager.contains("var runtimeReceiptSummary: String") &&
            manager.contains("var runtimeReceiptExportSummary: String") &&
            manager.contains("Last blocked \\(lastBlockedHost)") &&
            manager.contains("No browser receipt yet") &&
            manager.contains("networkFilterLastBlockedHost") &&
            manager.contains("networkFilterBlockedFlowCount"),
        "NetworkExtensionManager must expose a simple runtime receipt for diagnostics and support reports."
    )
    try require(
            settings.contains("macWebsiteBlockingReadinessDetail") &&
            settings.contains("macNetworkFilterDiagnosticsDetail") &&
            settings.contains("runtime receipt \\(networkManager.runtimeReceiptExportSummary)") &&
            settings.contains("networkManager.runtimeReceiptSummary"),
        "Settings diagnostics must surface the Network Filter runtime receipt without adding first-viewport clutter."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try require(
            ledger.contains("Network Filter Flow Apply"),
            "Status, design, physical QA, and Mobbin ledgers must record the provider flow-apply audit."
        )
        try require(
            ledger.contains("Network Filter Runtime Receipt"),
            "Status, design, physical QA, and Mobbin ledgers must record the runtime receipt audit."
        )
    }
    try require(
        mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
            mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2") &&
            mobbinReferences.contains("https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75") &&
            mobbinReferences.contains("https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492"),
        "Mobbin references must cite the Opal active-focus/result and WhatsApp linked-device references used for this provider pass."
    )

    print("macOS network filter provider contract verified: provider target, bundle wiring, App Group policy, and host verdicts are present.")
}

do {
    try run()
} catch {
    let message = "macOS network filter provider contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
