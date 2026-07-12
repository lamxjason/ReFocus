import Foundation

enum PremiumProtectionHandoffContractError: Error, CustomStringConvertible {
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
        throw PremiumProtectionHandoffContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumProtectionHandoffContractError.missingContract(message)
    }
}

func requireBefore(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later) else {
        throw PremiumProtectionHandoffContractError.missingContract(message)
    }

    try require(earlierRange.lowerBound < laterRange.lowerBound, message)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PremiumProtectionHandoffContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PremiumProtectionHandoffContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        paywall.contains("@StateObject private var websiteSyncManager = WebsiteSyncManager.shared") &&
            paywall.contains("@StateObject private var blockEnforcementManager = BlockEnforcementManager.shared") &&
            paywall.contains("@StateObject private var contentBlocker = SafariContentBlockerManager.shared") &&
            paywall.contains("@StateObject private var macAppBlocker = MacAppBlocker.shared") &&
            paywall.contains("@StateObject private var networkManager = NetworkExtensionManager.shared"),
        "PremiumPaywallView must observe platform protection readiness, not only subscription/account sync state."
    )

    try require(
        paywall.contains("private var premiumProtectionSetupSection: some View") &&
            paywall.contains("Text(currentDeviceName)") &&
            paywall.contains("Text(premiumProtectionStatusLabel)") &&
            paywall.contains("private var premiumProtectionStatusLabel: String") &&
            !paywall.contains("Text(\"\\(premiumProtectionReadyCount)/\\(premiumProtectionTotal)\")"),
        "Premium setup must include local-blocker details without making a setup fraction the visible value."
    )

    try require(
        paywall.contains("iPhone apps") &&
            paywall.contains("App choices") &&
            paywall.contains("Safari") &&
            paywall.contains("Mac apps") &&
            paywall.contains("Site blocking") &&
            paywall.contains("Sites"),
        "Premium setup checklist must cover iOS and macOS protection prerequisites plus the shared websites."
    )

    try require(
        paywall.contains("return \"Start Focus\"") &&
            paywall.contains("private func openFirstProtectedSetup()") &&
            paywall.contains("dismissAndNavigate(screen: \"first-session-setup\")") &&
            !paywall.contains("Text(\"Done\")"),
        "Completed Premium setup must route into first protected-session setup instead of ending with a generic Done button."
    )

    try require(
            paywall.contains("if shouldAddPremiumWebsites { return \"Add sites\" }") &&
            paywall.contains("if shouldTurnOnPremiumSafari { return \"Turn on Safari\" }") &&
            paywall.contains("if shouldFixPremiumMacBlocking { return \"Set up Mac\" }") &&
            paywall.contains("if shouldTurnOnPremiumMacBlocking { return \"Turn on Mac\" }"),
        "Completed Premium setup must name the local missing setup step before offering Start Focus."
    )

    try require(
        paywall.contains("private var macBlockingNeedsSignedBuild: Bool") &&
            paywall.contains("return \"Chrome still opens.\"") &&
            paywall.contains("if macBlockingNeedsSignedBuild { return \"Set up\" }") &&
            paywall.contains("dismissAndNavigate(tab: \"settings\", screen: \"protection-diagnostics\")"),
        "Premium setup must preserve the signed Mac build boundary instead of implying paid sync can make an unsigned build block websites."
    )

    try require(
            paywall.contains("@State private var premiumMacBlockingFixCopiedAt: Date?") &&
            paywall.contains("private var premiumMacBlockingFixReport: String") &&
            paywall.contains("\"ReFocus Mac Blocking Setup\"") &&
            paywall.contains("\"3. Preview detected team: swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto\"") &&
            paywall.contains("\"4. Apply detected team: swift Tools/Signing/SetDevelopmentTeam.swift --auto\"") &&
            paywall.contains("\"5. If auto-detect finds multiple teams, apply the exact team: swift Tools/Signing/SetDevelopmentTeam.swift TEAMID\"") &&
            paywall.contains("\"7. Check it: swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready\"") &&
            paywall.contains("private func copyPremiumMacBlockingFixReport()"),
        "Premium Fix Mac must prepare the same plain Mac+iPhone blocking setup handoff as Settings."
    )

    let firstProtectedSetupAction = try section(
        paywall,
        from: "private func openFirstProtectedSetup()",
        to: "private func dismissAndNavigate"
    )
    try requireBefore(
        firstProtectedSetupAction,
        "copyPremiumMacBlockingFixReport()",
        "dismissAndNavigate(tab: \"settings\", screen: \"protection-diagnostics\")",
        "Premium Fix Mac must copy the Mac blocking setup handoff before routing to diagnostics."
    )

    try require(
        contentView.contains("case \"onboarding-ready\", \"setup-ready\", \"ready-setup\", \"first-session-setup\":") &&
            contentView.contains("showOnboarding(step: 4)") &&
            contentView.contains("showOnboarding(step: 3)"),
        "ContentView must still route first-session-setup to the iOS and macOS readiness checklists."
    )

    try require(
        references.contains("Premium Paid Path Opal Calm Simplification") &&
            references.contains("https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978") &&
            references.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
            references.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
            references.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "Mobbin reference ledger must record the Opal/Calm paid protection handoff pass."
    )

    try require(
        developmentStatus.contains("Premium Paid Path Opal Calm Simplification") &&
            developmentStatus.contains("VerifyPremiumProtectionHandoffContract.swift"),
        "Development status must list and describe the Premium protection handoff verifier."
    )

    try require(
        designQA.contains("VerifyPremiumProtectionHandoffContract.swift") &&
            designQA.contains("Premium Paid Path Opal Calm Simplification") &&
            designQA.contains("Help & Support"),
        "Design QA ledger must record paid setup handoff verification."
    )

    print("Premium protection handoff contract verified: paid setup now shows platform protection readiness and routes completed buyers into first protected-session setup.")
}

do {
    try run()
} catch {
    let message = "Premium protection handoff contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
