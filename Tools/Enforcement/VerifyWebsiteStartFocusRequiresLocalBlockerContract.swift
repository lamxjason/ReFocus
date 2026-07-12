import Foundation

enum WebsiteStartFocusRequiresLocalBlockerContractError: Error, CustomStringConvertible {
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
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func verifySharedWebsites(_ text: String) throws {
    let badge = try section(text, from: "private var websiteProtectionStateBadge: some View", to: "private var websiteProtectionBadgeText: String")
    try requireContains(
        badge,
        ".fixedSize(horizontal: true, vertical: false)",
        "Shared Websites blocking badge must keep Focus off/Blocking from truncating in the first viewport."
    )
    try requireContains(
        badge,
        ".frame(minWidth: 108, minHeight: 30)",
        "Shared Websites blocking badge must reserve enough width for status text."
    )
    let header = try section(text, from: "private var websiteCommandHeader: some View", to: "private var websiteProtectionStateBadge: some View")
    try requireNotContains(
        header,
        "if shouldShowWebsiteProtectionStateBadge",
        "Shared Websites header must not show a separate status badge before the add-site field; the single setup/action row carries the state."
    )
    try requireNotContains(
        header,
        "if shouldShowWebsiteLinkedDevicesCompactLine",
        "Shared Websites header must not show linked-device chips before the add-site field."
    )
    let badgeVisibility = try section(text, from: "private var shouldShowWebsiteProtectionStateBadge: Bool", to: "private var websiteProtectionBadgeColor")
    try requireContains(
        badgeVisibility,
        "displayedWebsiteCount > 0",
        "Shared Websites status badge helper must still represent saved-site visibility if used below the first scan."
    )
    try requireNotContains(
        badgeVisibility,
        "platformProtectionIsReady",
        "Shared Websites status badge must not hide Not blocking while setup is missing."
    )

    let subtitle = try section(text, from: "private var websiteCommandSubtitle: String", to: "private var displayedWebsiteCount: Int")
    try requireOrder(
        subtitle,
        [
            "if !contentBlocker.isEnabled",
            "if !networkManager.isEnabled",
            "if blockEnforcementManager.isEnforcing",
            "return \"Saved. Focus is off.\""
        ],
        "Shared Websites header must separate saved state from the Start action after local website blocking is ready."
    )
    try requireNotContains(
        subtitle,
        "Start Focus to block",
        "Shared Websites header must not merge saved state and Start Focus into one blocking promise."
    )

    let manual = try section(text, from: "private var manualWebsiteHandoffDetail: String", to: "private var presetHandoffDetail: String")
    try requireOrder(
        manual,
        [
            "if !platformProtectionIsReady",
            "if blockEnforcementManager.isEnforcing",
            "return \"Added. Focus is off.\""
        ],
        "Shared Websites manual added receipt must keep status separate from the global Start action."
    )
    try requireNotContains(
        manual,
        "Start Focus to block",
        "Shared Websites manual receipt must not imply a saved site is blocking before Focus is active."
    )

    let preset = try section(text, from: "private var presetHandoffDetail: String", to: "// MARK: - Website List")
    try requireOrder(
        preset,
        [
            "if !platformProtectionIsReady",
            "if blockEnforcementManager.isEnforcing",
            "return \"\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.\""
        ],
        "Shared Websites preset receipt must keep saved status separate from the global Start action."
    )
    try requireNotContains(
        preset,
        "Start Focus to block",
        "Shared Websites preset receipt must not merge saved state and blocking promise."
    )

    let startRoute = try section(text, from: "private func startFocusFromWebsiteSyncStatus()", to: "private func openProtectionDiagnosticsFromPreset()")
    try requireOrder(
        startRoute,
        [
            "#if os(macOS)",
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "return",
            "NotificationCenter.default.post"
        ],
        "Shared Websites Start Focus route must turn on Mac website blocking instead of deep-linking into Focus while the Mac filter is off."
    )
}

func verifyMacWebsites(_ text: String) throws {
    let badge = try section(text, from: "private var websiteProtectionStateBadge: some View", to: "private var websiteProtectionBadgeText: String")
    try requireContains(
        badge,
        ".fixedSize(horizontal: true, vertical: false)",
        "Mac Websites blocking badge must keep Focus off/Blocking from truncating in the first viewport."
    )
    try requireContains(
        badge,
        ".frame(minWidth: 108, minHeight: 30)",
        "Mac Websites blocking badge must reserve enough width for status text."
    )
    let header = try section(text, from: "private var websiteCommandHeader: some View", to: "private var websiteProtectionStateBadge: some View")
    try requireNotContains(
        header,
        "if shouldShowWebsiteProtectionStateBadge",
        "Mac Websites header must not show a separate status badge before the add-site field; the single setup/action row carries the state."
    )
    try requireNotContains(
        header,
        "if shouldShowWebsiteLinkedDevicesCompactLine",
        "Mac Websites header must not show linked-device chips before the add-site field."
    )
    let badgeVisibility = try section(text, from: "private var shouldShowWebsiteProtectionStateBadge: Bool", to: "private var websiteProtectionBadgeColor")
    try requireContains(
        badgeVisibility,
        "displayedWebsiteCount > 0",
        "Mac Websites status badge helper must still represent saved-site visibility if used below the first scan."
    )
    try requireNotContains(
        badgeVisibility,
        "networkManager.isEnabled",
        "Mac Websites status badge must not hide Not blocking while the Network Filter is off."
    )

    let subtitle = try section(text, from: "private var websiteCommandSubtitle: String", to: "private var displayedWebsiteCount: Int")
    try requireOrder(
        subtitle,
        [
            "if !networkManager.isEnabled",
            "if blockEnforcementManager.isEnforcing",
            "return \"Saved. Focus is off.\""
        ],
        "Mac Websites header must separate saved state from the Start action after the Mac filter is ready."
    )
    try requireNotContains(
        subtitle,
        "Start Focus to block",
        "Mac Websites header must not merge saved state and Start Focus into one blocking promise."
    )

    let manual = try section(text, from: "private var manualWebsiteHandoffDetail: String", to: "private var presetHandoffDetail: String")
    try requireOrder(
        manual,
        [
            "if !networkManager.isEnabled",
            "if blockEnforcementManager.isEnforcing",
            "return \"Added. Focus is off.\""
        ],
        "Mac Websites manual added receipt must keep status separate from the global Start action."
    )
    try requireNotContains(
        manual,
        "Start Focus to block",
        "Mac Websites manual receipt must not imply a saved site is blocking before Focus is active."
    )

    let preset = try section(text, from: "private var presetHandoffDetail: String", to: "private var macBlockingNeedsSignedBuild: Bool")
    try requireOrder(
        preset,
        [
            "if !networkManager.isEnabled",
            "if blockEnforcementManager.isEnforcing",
            "return \"\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.\""
        ],
        "Mac Websites preset receipt must keep saved status separate from the global Start action."
    )
    try requireNotContains(
        preset,
        "Start Focus to block",
        "Mac Websites preset receipt must not merge saved state and blocking promise."
    )

    let syncStartRoute = try section(text, from: "private func startFocusFromWebsiteSyncStatus()", to: "private func startFocusFromPresetHandoff()")
    try requireOrder(
        syncStartRoute,
        [
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "return",
            "NotificationCenter.default.post"
        ],
        "Mac Websites sync Start Focus route must turn on Mac website blocking before deep-linking into Focus."
    )

    let presetStartRoute = try section(text, from: "private func startFocusFromPresetHandoff()", to: "private func openProtectionDiagnosticsFromPreset()")
    try requireOrder(
        presetStartRoute,
        [
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "return",
            "NotificationCenter.default.post"
        ],
        "Mac Websites preset Start Focus route must turn on Mac website blocking before deep-linking into Focus."
    )
}

func run() throws {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try verifySharedWebsites(sharedWebsites)
    try verifyMacWebsites(macWebsites)

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Start Focus Requires Local Blocker",
            "Ledgers must record the saved-site Start Focus readiness guard."
        )
        try requireContains(
            ledger,
            "Website Focus-Off Status Separation",
            "Ledgers must record the saved-site Focus-off status separation."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918",
        "Mobbin references must cite the Opal setup blocker reference used for this guard."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the WhatsApp linked-device reference used for this guard."
    )

    print("Website Start Focus local blocker guard verified: saved-site receipts separate blocker readiness, header chips stay out of the first scan, and Focus-off status remains honest.")
}

do {
    try run()
} catch {
    let message = "Website Start Focus local blocker guard verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
