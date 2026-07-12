import Foundation

enum WebsiteBlockingTestRowContractError: Error, CustomStringConvertible {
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
        throw WebsiteBlockingTestRowContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteBlockingTestRowContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw WebsiteBlockingTestRowContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteBlockingTestRowContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteBlockingTestRowContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iosBody = try section(iosWebsites, from: "var body: some View", to: "private var commandHeaderTopPadding")
    try requireOrder(
        iosBody,
        [
            "websiteBlockingTestRow",
            "websiteList",
            "websitePresetPacksSection"
        ],
        "iOS Websites must show one compact next-action row before saved sites and optional starter packs."
    )

    let macBody = try section(macWebsites, from: "var body: some View", to: "// MARK: - Network Extension Notice")
    try requireOrder(
        macBody,
        [
            "websiteBlockingTestRow",
            "websiteList",
            "websitePresetPacksSection"
        ],
        "macOS Websites must show one compact next-action row before saved sites and optional starter packs."
    )

    try requireContains(iosWebsites, "private var websiteBlockingTestRow: some View", "iOS Websites must define a compact blocking-test row.")
    try requireContains(macWebsites, "private var websiteBlockingTestRow: some View", "macOS Websites must define a compact blocking-test row.")

    try requireContains(iosWebsites, "Text(websiteBlockingTestTitle)", "iOS next-action row must use dynamic plain customer language.")
    try requireContains(macWebsites, "Text(websiteBlockingTestTitle)", "macOS next-action row must use dynamic plain customer language.")
    try requireContains(iosWebsites, "\"Turn on Safari\"", "iOS next-action row must lead with the local setup action before opening a domain.")
    try requireContains(macWebsites, "\"Turn on Mac\"", "macOS next-action row must lead with the local setup action before opening a domain.")
    try requireContains(iosWebsites, "Start Focus when ready.", "iOS next-action row must route focus-off users into a plain start-focus action.")
    try requireContains(macWebsites, "Start when you're ready.", "macOS next-action row must route focus-off users into a plain start-focus action.")
    try requireContains(iosWebsites, "return \"Start\"", "iOS test row must use short Start action copy.")
    try requireContains(macWebsites, "return \"Start\"", "macOS test row must use short Start action copy.")
    try requireContains(iosWebsites, "return \"Try site\"", "iOS active-proof action must say Try site, not a vague Open.")
    try requireContains(macWebsites, "return \"Try site\"", "macOS active-proof action must say Try site, not a vague Open.")

    let iosAction = try section(iosWebsites, from: "private func runWebsiteBlockingTestPrimaryAction()", to: "@ViewBuilder")
    try requireOrder(
        iosAction,
        [
            "if displayedWebsiteCount == 0",
            "focusWebsiteInput()",
            "if isIOSSimulatorBuild",
            "startFocusFromWebsiteSyncStatus()",
            "if !platformProtectionIsReady",
            "openPlatformWebsiteProtectionSettings()",
            "if !blockEnforcementManager.isEnforcing",
            "startFocusFromWebsiteSyncStatus()",
            "Task",
            "await retryWebsiteSync()",
            "openConnectedDevicesSetup()",
            "if let domain = firstTestDomain",
            "openProtectionTest(for: domain)"
        ],
        "iOS next-action row must add/simulator-focus/setup first, run a guarded focus, repair sync/device state, and only open the domain during active protection."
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
        "macOS next-action row must add/setup/upgrade first, run a guarded focus second, and only open the domain during active protection."
    )

    try require(
        !iosBody.contains("websiteProtectionTestCard") &&
            !macBody.contains("websiteProtectionTestCard"),
        "The first Websites path must use the compact test row, not the old proof card."
    )

    try requireContains(mobbinReferences, "Website Blocking Test Row", "MOBBIN_REFERENCES.md must record this blocking-test row pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f", "Mobbin references must cite the fresh Opal blocking setup reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/f2dbc8b8-cd62-4853-b6bc-b2c34e1ae7ae", "Mobbin references must cite the fresh Calm simple-list reference.")
    try requireContains(designQA, "Website Blocking Test Row", "DESIGN_QA.md must record this blocking-test row pass.")
    try requireContains(developmentStatus, "Website Blocking Test Row", "DEVELOPMENT_STATUS.md must record this blocking-test row pass.")
    try requireContains(physicalQA, "Website Blocking Test Row", "PHYSICAL_DEVICE_QA.md must keep the physical proof boundary for this pass.")

    print("Website blocking test row verified: saved-site screens show one plain setup-first action row and only open domains during active protection.")
} catch {
    let message = "Website blocking test row verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
