import Foundation

enum FirstSessionNextActionContractError: Error, CustomStringConvertible {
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
        throw FirstSessionNextActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FirstSessionNextActionContractError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FirstSessionNextActionContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw FirstSessionNextActionContractError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let contentView = try source("ReFocus/App/ContentView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let iosOnboarding = try section(contentView, from: "struct OnboardingFlowView: View", to: "struct MacContentView: View")
let readyStep = try section(iosOnboarding, from: "// MARK: - Ready Step", to: "// MARK: - Actions")
let readyActionTitle = try section(iosOnboarding, from: "private var onboardingReadyPrimaryActionTitle: String", to: "private var onboardingReadyNextDetail: String")
let readyAction = try section(iosOnboarding, from: "private func runOnboardingReadyPrimaryAction()", to: "private func finishOnboarding(")

try require(
    contentView.contains("blockEnforcementManager.localAppSelection.hasSelections") &&
        contentView.contains("blockEnforcementManager.localAppSelection.totalCount") &&
        contentView.contains("private var onboardingReadyTotal: Int { 5 }"),
    "iOS onboarding Ready must still track actual local app/category targets, while keeping app blocking out of the first mental model."
)

try require(
    contentView.contains("private var hasPaidDeviceSync: Bool") &&
        contentView.contains("supabaseManager.isAuthenticated") &&
        contentView.contains("deviceRegistry.currentDeviceIsRegistered") &&
        contentView.contains("deviceRegistry.hasRecentWebsitePolicyMatch") &&
        contentView.contains("onboardingSyncReadinessDetail"),
    "iOS onboarding Ready must score real paid sync proof instead of treating Premium active as Mac and iPhone sync readiness."
)

try require(
    readyActionTitle.contains("\"Choose what to block\"") &&
        readyActionTitle.contains("\"Turn on Safari\"") &&
        readyActionTitle.contains("\"Start Focus\"") &&
        !readyActionTitle.contains("\"See yearly plan\"") &&
        !readyActionTitle.contains("\"Sign in with Apple\"") &&
        !readyActionTitle.contains("\"Update Mac and iPhone\""),
    "iOS onboarding Ready must expose one simple next action: choose blockers, turn on Safari, or start Focus."
)

try require(
    contentView.contains("private var hasAnyOnboardingBlockers: Bool") &&
        contentView.contains("hasLocalAppTargets || !websiteSyncManager.blockedWebsites.isEmpty") &&
        contentView.contains("private func onboardingBlockListIcon(size: CGFloat)") &&
        contentView.contains("ReFocusTargetSummaryMark(") &&
        contentView.contains("count: blockEnforcementManager.localAppSelection.totalCount + websiteSyncManager.blockedWebsites.count") &&
        !contentView.contains("ScreenTimeTargetIconStack(") &&
        contentView.contains("private var onboardingAppBlockingIcon: some View") &&
        readyStep.contains("Text(onboardingReadySupportDetail)") &&
        !readyStep.contains("DisclosureGroup") &&
        !readyStep.contains("Text(\"What's included\")"),
    "iOS onboarding Ready must summarize selected app/site blockers with one clean count mark while selected rows keep native identity."
)

try require(
    readyAction.contains("finishOnboarding(tab: \"blocks\")") &&
        readyAction.contains("withAnimation { currentStep = 3 }") &&
        readyAction.contains("finishOnboarding(tab: \"focus\", screen: \"runtime-proof-test\")") &&
        !readyAction.contains("showingPaywall = true") &&
        !readyAction.contains("finishOnboarding(tab: \"settings\", screen: \"sync\")") &&
        !readyAction.contains("finishOnboarding(tab: \"settings\", screen: \"connected-devices\")"),
    "iOS onboarding Ready primary action must route to blockers, Safari, or Focus without surprise paywall/settings gates."
)

try require(
    contentView.contains("private func finishOnboarding(tab: String? = nil, screen: String? = nil)") &&
        contentView.contains("NotificationCenter.default.post(") &&
        contentView.contains("ReFocusDeepLinkKey.tab") &&
        contentView.contains("ReFocusDeepLinkKey.screen"),
    "Onboarding completion must preserve route handoff after dismissing the full-screen setup flow."
)

try require(
    mobbinReferences.contains("First Session Next-Best Action") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Calm"),
    "MOBBIN_REFERENCES.md must record the readiness-to-action references."
)

try require(
    designQA.contains("First Session Next-Best Action") &&
        designQA.contains("Start Focus") &&
        designQA.contains("VerifyFirstSessionNextActionContract.swift"),
    "DESIGN_QA.md must record the first-session next-action QA pass."
)

try require(
    developmentStatus.contains("First Session Next-Best Action") &&
        developmentStatus.contains("Start Focus") &&
        developmentStatus.contains("VerifyFirstSessionNextActionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the first-session next-action implementation and verifier."
)

print("First Session Next-Best Action verified: iOS onboarding routes only to blockers, Safari, or Focus, with no final-step paywall/settings ambush.")
