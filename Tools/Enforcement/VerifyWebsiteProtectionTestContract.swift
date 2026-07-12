import Foundation

enum WebsiteProtectionTestContractError: Error, CustomStringConvertible {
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
        throw WebsiteProtectionTestContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteProtectionTestContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw WebsiteProtectionTestContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteProtectionTestContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteProtectionTestContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for appSource in [iosWebsites, macWebsites] {
        try requireNotContains(appSource, "private var websiteProtectionTestCard: some View", "Websites must not keep the old standalone proof card.")
        try requireNotContains(appSource, "Text(\"Test website protection\")", "Websites must not expose technical Test website protection copy.")
        try requireContains(appSource, "private var websiteBlockingTestRow: some View", "Websites must use the compact single next-action row.")
        try requireContains(appSource, "private func openProtectionTest(for domain: String)", "Websites must keep the guarded per-domain protection check action.")
        try requireContains(appSource, "BlockedWebsite.normalizeDomain(domain)", "Per-domain checks must normalize domains before opening.")
        try requireContains(appSource, "URL(string: \"https://\\(normalizedDomain)\")", "Per-domain checks must open the normalized HTTPS URL only after guards pass.")
        try requireContains(appSource, "Label(proofActionTitle, systemImage: proofActionIcon)", "Saved-site rows must expose state-derived setup/focus/try actions.")
        try requireContains(appSource, "Text(statusText)", "Saved-site rows must show the real blocking state.")
        try requireContains(appSource, "return \"Saved\"", "Saved rows must stay quiet before enforcement is active.")
        try requireContains(appSource, "return \"Blocking\"", "Saved rows must only claim blocking while Focus enforcement is active.")
        try requireNotContains(appSource, "Not blocking now", "Saved rows must not repeat a negative status on every saved site.")
        try requireContains(appSource, "return \"Try site\"", "Active per-domain check action must stay plain and customer-readable.")
    }

    let iosOpenTest = try section(iosWebsites, from: "private func openProtectionTest(for domain: String)", to: "private var websiteBlockingTestRow")
    try requireOrder(
        iosOpenTest,
        [
            "guard platformProtectionIsReady else",
            "openPlatformWebsiteProtectionSettings()",
            "guard blockEnforcementManager.isEnforcing else",
            "startFocusFromWebsiteSyncStatus()",
            "UIApplication.shared.open(url)"
        ],
        "iOS saved-domain checks must route to Safari setup and Focus before opening the domain."
    )

    let macOpenTest = try section(macWebsites, from: "private func openProtectionTest(for domain: String)", to: "private var websiteBlockingTestRow")
    try requireOrder(
        macOpenTest,
        [
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "guard blockEnforcementManager.isEnforcing else",
            "startFocusFromWebsiteSyncStatus()",
            "NSWorkspace.shared.open(url)"
        ],
        "macOS saved-domain checks must route to Network Filter setup and Focus before opening the domain."
    )

    let iosAction = try section(iosWebsites, from: "private func runWebsiteBlockingTestPrimaryAction()", to: "@ViewBuilder")
    try requireOrder(
        iosAction,
        [
            "if displayedWebsiteCount == 0",
            "focusWebsiteInput()",
            "if !platformProtectionIsReady",
            "openPlatformWebsiteProtectionSettings()",
            "if !premiumManager.isPremium",
            "showingPaywall = true",
            "if !supabaseManager.isAuthenticated",
            "showingSyncSignIn = true",
            "if !blockEnforcementManager.isEnforcing",
            "startFocusFromWebsiteSyncStatus()",
            "if let domain = firstTestDomain",
            "openProtectionTest(for: domain)"
        ],
        "iOS single next action must be add, setup, upgrade/sign in, start Focus, then try site."
    )

    let macAction = try section(macWebsites, from: "private func runWebsiteBlockingTestPrimaryAction()", to: "@ViewBuilder")
    try requireOrder(
        macAction,
        [
            "if displayedWebsiteCount == 0",
            "focusWebsiteInput()",
            "else if !networkManager.isEnabled",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "else if !premiumManager.isPremium",
            "showingPaywall = true",
            "else if !supabaseManager.isAuthenticated",
            "showingSyncSignIn = true",
            "else if !blockEnforcementManager.isEnforcing",
            "startFocusFromWebsiteSyncStatus()",
            "else if let domain = firstTestDomain",
            "openProtectionTest(for: domain)"
        ],
        "macOS single next action must be add, setup, upgrade/sign in, start Focus, then try site."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(ledger, "Website Protection Test Card Retirement", "Status/design/physical/Mobbin ledgers must record the proof-card retirement.")
    }

    try requireContains(mobbinReferences, "https://mobbin.com/screens/f31ea0c6-cd57-404a-95d9-0361b3e1a036", "Mobbin references must cite the fresh Opal active-state reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4", "Mobbin references must cite the fresh Opal simple blocking reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/b5e29574-b2a7-4b61-8fae-27ecae519dd0", "Mobbin references must cite the fresh WhatsApp device-row reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2", "Mobbin references must cite the fresh WhatsApp linked-devices reference.")

    print("Website protection test contract verified: legacy proof cards are retired, and saved-domain checks stay setup/focus-gated.")
}

do {
    try run()
} catch {
    let message = "Website protection test contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
