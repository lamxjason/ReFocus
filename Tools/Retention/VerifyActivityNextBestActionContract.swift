import Foundation

enum ActivityNextBestActionContractError: Error, CustomStringConvertible {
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
        throw ActivityNextBestActionContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityNextBestActionContractError.missingContract(message)
    }
}

func requireOrder(_ source: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = source.range(of: first),
          let secondRange = source.range(of: second),
          firstRange.lowerBound < secondRange.lowerBound else {
        throw ActivityNextBestActionContractError.missingContract(message)
    }
}

func run() throws {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        statsView.contains("private var activityNextBestAction: ActivityNextBestAction") &&
            statsView.contains("activityNextBestActionButton(activityNextBestAction)") &&
            statsView.contains("private struct ActivityNextBestAction"),
        "Activity must model and render one next-best action below the weekly protection report."
    )

    try require(
        statsView.contains("hasProgressSyncError") &&
            statsView.contains("Retry progress sync") &&
            statsView.contains("performsRefresh: true") &&
            statsView.contains("await refreshProgressData()"),
        "Activity next-best action must repair stale or failed progress sync before routing elsewhere."
    )

    try require(
        statsView.contains("weeklyProtectionSessions.isEmpty") &&
            statsView.contains("Start Focus") &&
            statsView.contains("Use \\(readyActivityTargetTitle.lowercased()).") &&
            statsView.contains("Choose site or app") &&
            statsView.contains("Choose what to block.") &&
            statsView.contains("screen: \"first-session-setup\"") &&
            statsView.contains("weeklyProtectedTargetCount == 0") &&
            statsView.contains("Add sites or apps to the next Focus.") &&
            statsView.contains("screen: \"apps\""),
        "Activity next-best action must recover empty weeks and hollow no-target sessions through setup routes."
    )

    try require(
        statsView.contains("weeklyBlockedWebsiteCount == 0") &&
            statsView.contains("Add sites") &&
            statsView.contains("Saved sites can work on Mac and iPhone.") &&
            statsView.contains("screen: \"websites\"") &&
            statsView.contains("!premiumManager.isPremium") &&
            statsView.contains("Sync Mac and iPhone") &&
            statsView.contains("modal: \"paywall\"") &&
            statsView.contains("!supabaseManager.isAuthenticated") &&
            statsView.contains("Sign in once") &&
            statsView.contains("modal: \"sync\"") &&
            statsView.contains("weeklyProtectionDeviceCount < 2") &&
            statsView.contains(#"title: "Open \(pairedDeviceProgressLabel)""#) &&
            statsView.contains(#"detail: "\(pairedDeviceProgressLabel) appears in Activity.""#) &&
            statsView.contains("screen: \"connected-devices\""),
        "Activity next-best action must drive website setup before paid Mac and iPhone history, sign-in, and pairing prompts."
    )

    try requireOrder(
        statsView,
        "weeklyProtectionSessions.isEmpty",
        "!premiumManager.isPremium",
        "Activity next-best action must put the first local focus before any paid Mac and iPhone upsell."
    )

    try require(
        statsView.contains("weeklyStrictSessionCount == 0") &&
            statsView.contains("Lock the next focus") &&
            statsView.contains("screen: \"hard-mode\"") &&
            statsView.contains("Keep this week moving.") &&
            statsView.contains("screen: \"focus\""),
        "Activity next-best action must suggest strict-mode depth or another protected block once core proof exists."
    )

    try require(
        !statsView.contains("Add Mac and iPhone history") &&
            !statsView.contains("Use history on Mac and iPhone") &&
            !statsView.contains("Pair the other device") &&
            !statsView.contains("Try one strict session") &&
            !statsView.contains("Start the next protected block") &&
            !statsView.contains("Add one site or app, then start.") &&
            !statsView.contains("Pick one site or app first.") &&
            !statsView.contains("Pick one app or website so Activity can show what was protected.") &&
            !statsView.contains("Pick one site or app, then start."),
        "Activity next-best action copy must stay plain and avoid older dashboard wording."
    )

    try require(
        statsView.contains("NotificationCenter.default.post") &&
            statsView.contains(".refocusNavigationRequest") &&
            statsView.contains("ReFocusDeepLinkKey.screen") &&
            statsView.contains("ReFocusDeepLinkKey.modal") &&
            statsView.contains("accessibilityLabel(action.title)") &&
            statsView.contains("accessibilityHint(action.detail)"),
        "Activity next-best action must route through the app navigation bus and remain accessible."
    )

    try require(
        references.contains("Activity Next Best Action") &&
            references.contains("next-best-action") &&
            references.contains("Mobbin MCP"),
        "Mobbin references must record the research pass that informed Activity next-best-action behavior."
    )

    try require(
        developmentStatus.contains("Activity next best action") &&
            developmentStatus.contains("swift Tools/Retention/VerifyActivityNextBestActionContract.swift"),
        "Development status must list the Activity next-best-action work and verifier."
    )

    try require(
        designQA.contains("VerifyActivityNextBestActionContract.swift") &&
            designQA.contains("Activity next-best-action"),
        "Design QA must record verification evidence for the Activity next-best-action slice."
    )

    print("Activity next-best-action contract verified: weekly protection proof now drives sync repair, upgrade/account setup, site/app setup, website defense, device pairing, strict mode, or the next Focus action.")
}

do {
    try run()
} catch {
    let message = "Activity next-best-action contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
