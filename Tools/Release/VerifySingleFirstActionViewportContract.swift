import Foundation

enum SingleFirstActionViewportContractError: Error, CustomStringConvertible {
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
        throw SingleFirstActionViewportContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw SingleFirstActionViewportContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw SingleFirstActionViewportContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SingleFirstActionViewportContractError.missingContract(message)
    }
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex

    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw SingleFirstActionViewportContractError.missingContract("\(message) Missing or out of order token: \(token)")
        }
        searchStart = range.upperBound
    }
}

func run() throws {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let macTimerBelowRing = try section(macFocus, from: "private var timerBelowRingContent: some View", to: "// MARK: - Schedule Below Ring Content")
    let macControlRailPresence = try section(macFocus, from: "private var hasMacControlRailContent: Bool", to: "@ViewBuilder")
    let macWebsiteBody = try section(macWebsites, from: "var body: some View", to: ".navigationTitle")
    let sharedWebsiteBody = try section(websiteList, from: "var body: some View", to: ".navigationTitle")
    let macSavedRowAction = try section(macWebsites, from: "private var savedWebsiteRowActionTitle:", to: "private var savedWebsiteRowActionIcon")
    let sharedSavedRowAction = try section(websiteList, from: "private var savedWebsiteRowActionTitle:", to: "private var savedWebsiteRowActionIcon")
    let macSavedRow = try section(macWebsites, from: "struct MacWebsiteRowView: View", to: "#Preview")
    let sharedSavedRow = try section(websiteList, from: "struct WebsiteRowView: View", to: "#Preview")
    let premiumSection = try section(settings, from: "private var premiumSection: some View", to: "private var premiumAccountRouteSection: some View")
    let premiumRouteSection = try section(settings, from: "private var premiumAccountRouteSection: some View", to: "private var premiumUpgradePromptCard")

    try require(
        macControlRailPresence.contains("return isTimerActive || sessionIsStrict") &&
            !macControlRailPresence.contains("macSetupAttention != nil") &&
            macTimerBelowRing.contains("if isTimerActive") &&
            !macTimerBelowRing.contains("macSetupAttentionStrip(attention)") &&
            !macTimerBelowRing.contains("else if let attention = macSetupAttention"),
        "Mac Focus must not add a second inactive setup strip under the hero action."
    )

    try require(
        macSavedRowAction.contains("String?") &&
            macSavedRowAction.contains("if !networkManager.isEnabled { return nil }") &&
            macSavedRowAction.contains("if !blockEnforcementManager.isEnforcing { return nil }") &&
            macSavedRowAction.contains("return \"Try site\"") &&
            macSavedRow.contains("let proofActionTitle: String?") &&
            macSavedRow.contains("if let proofActionTitle"),
        "Mac saved-site rows must stay informational until blocking is active; setup/start belongs to the single global row."
    )

    try require(
        sharedSavedRowAction.contains("String?") &&
            sharedSavedRowAction.contains("if !platformProtectionIsReady { return nil }") &&
            sharedSavedRowAction.contains("if !blockEnforcementManager.isEnforcing { return nil }") &&
            sharedSavedRowAction.contains("return \"Try site\"") &&
            sharedSavedRow.contains("let proofActionTitle: String?") &&
            sharedSavedRow.contains("if let proofActionTitle"),
        "Shared iOS/Mac website rows must hide setup/start actions until a saved site can actually be tested."
    )

    try requireOrder(
        sharedWebsiteBody,
        [
            "addWebsiteSection",
            ".padding(.top, DesignSystem.Spacing.md)",
            "if displayedWebsiteCount > 0",
            "websiteBlockingTestRow",
            "websiteList",
            ".padding(.top, DesignSystem.Spacing.sm)"
        ],
        "Shared Websites must put the add field first, then one next-action row before the saved-site list once sites exist."
    )

    try requireOrder(
        macWebsiteBody,
        [
            "addWebsiteSection",
            ".padding(.top, DesignSystem.Spacing.md)",
            "if displayedWebsiteCount > 0",
            "websiteBlockingTestRow",
            "websiteList",
            ".padding(.top, DesignSystem.Spacing.sm)"
        ],
        "Mac Websites must put the add field first, then one next-action row before the saved-site list once sites exist."
    )

    try require(
        !premiumSection.contains("premiumProtectionSetupPanel") &&
            premiumSection.contains("premiumSubscriptionControlPanel") &&
            premiumRouteSection.contains("premiumProtectionSetupPanel") &&
            premiumRouteSection.contains("premiumSubscriptionControlPanel"),
        "Normal Settings must avoid a second setup card, while the dedicated Premium route still keeps setup and billing together."
    )

    try require(
            developmentStatus.contains("Single First Action Viewport") &&
            developmentStatus.contains("VerifySingleFirstActionViewportContract.swift") &&
            developmentStatus.contains("the single next-action row now appears above the saved-site list") &&
            developmentStatus.contains("add-site field before the blocker/status row") &&
            designQA.contains("Single First Action Viewport") &&
            designQA.contains("saved-site rows are informational until blocking is active") &&
            designQA.contains("next-action row above the saved-site list") &&
            designQA.contains("Website Add-First First Viewport") &&
            designQA.contains("one clear action first") &&
            mobbinReferences.contains("Single First Action Viewport") &&
            mobbinReferences.contains("Add-site is the first useful control") &&
            mobbinReferences.contains("68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
            mobbinReferences.contains("e63f8388-78d9-4611-82fa-479436bdaeb2") &&
            physicalQA.contains("Single First Action Viewport") &&
            physicalQA.contains("add-site field before the blocking/status row") &&
            physicalQA.contains("VerifySingleFirstActionViewportContract.swift"),
        "Status, design QA, Mobbin, and physical QA ledgers must record the add-first one-visible-next-action pass."
    )

    print("Single first-action viewport verified: add-site stays first, setup/start actions collapse to one global next step, saved rows stay informational until blocking is active, and Settings avoids duplicate sign-in/setup cards.")
}

do {
    try run()
} catch {
    let message = "Single first-action viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
