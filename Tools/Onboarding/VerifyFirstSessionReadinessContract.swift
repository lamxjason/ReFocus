import Foundation

enum FirstSessionReadinessContractError: Error, CustomStringConvertible {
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
        throw FirstSessionReadinessContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FirstSessionReadinessContractError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FirstSessionReadinessContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw FirstSessionReadinessContractError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func run() throws {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let iosOnboarding = try section(contentView, from: "struct OnboardingFlowView: View", to: "struct MacContentView: View")
    let readyStep = try section(iosOnboarding, from: "// MARK: - Ready Step", to: "// MARK: - Actions")
    let readyActionTitle = try section(iosOnboarding, from: "private var onboardingReadyPrimaryActionTitle: String", to: "private var onboardingReadyNextDetail: String")

    try require(
        contentView.contains("private let totalSteps = 5") &&
            contentView.contains("private let stepTitles = [\"Sites\", \"Mac and iPhone\", \"Apps\", \"Safari\", \"Start\"]") &&
            contentView.contains("readyStep.tag(4)") &&
            contentView.contains("showOnboarding(step: 4)") &&
            contentView.contains(".id(onboardingInitialStep)"),
        "iOS onboarding must include a fifth Ready step that can be deep-linked for QA."
    )

    try require(
            contentView.contains("@StateObject private var websiteSyncManager = WebsiteSyncManager.shared") &&
            contentView.contains("private var readyStep: some View") &&
            contentView.contains("Start one focus") &&
            contentView.contains("Text(onboardingReadySummaryTitle)") &&
            contentView.contains("Text(onboardingReadySummaryDetail)") &&
            readyStep.contains("Text(onboardingReadySupportDetail)") &&
            !readyStep.contains("Text(\"Details\")") &&
            !readyStep.contains("Text(\"What's included\")") &&
            contentView.contains("onboardingReadyCount") &&
            contentView.contains("onboardingReadyTotal"),
        "Ready step must observe shared websites while presenting one object-first summary and one quiet support line instead of a visible checklist."
    )

    try require(
        contentView.contains("private var onboardingReadyPageTitle: String") &&
            contentView.contains("return \"Turn on Safari\"") &&
            contentView.contains("return \"So saved sites can block during Focus.\"") &&
            !contentView.contains("Text(onboardingReadyPrimaryActionTitle)\n                            .font(DesignSystem.Typography.headline)"),
        "Saved-site first-session readiness must show the blocked objects as the hero summary, not repeat the primary action as the card title."
    )

    try require(
            readyStep.contains("Yearly plan adds Mac and iPhone.") &&
            readyStep.contains("Safari is the only setup left.") &&
            readyStep.contains("Change sites and apps anytime.") &&
            readyStep.contains("$99/year. Sites on Mac and iPhone.") &&
            readyStep.contains("Sign in once.") &&
            !readyStep.contains("DisclosureGroup"),
        "Ready step must keep the first scan quiet and avoid checklist/tutorial density."
    )

    try require(
        readyActionTitle.contains("return \"Choose what to block\"") &&
            readyActionTitle.contains("return \"Turn on Safari\"") &&
            readyActionTitle.contains("return \"Start Focus\"") &&
            !readyActionTitle.contains("See yearly plan"),
        "Ready step must use plain blocker, Safari, and Start Focus actions instead of sync/proof jargon."
    )

    try require(
        !contentView.contains("Open Blocks Setup") &&
            contentView.contains("selectedTab = 1") &&
            contentView.contains("first-session-setup"),
        "Ready onboarding must keep one visible primary action while preserving route handoff to the correct setup surface."
    )

    try require(
        contentView.contains("finishOnboarding(tab: \"blocks\", screen: \"websites\")") &&
            contentView.contains("Start Focus") &&
            !contentView.contains("Text(contentBlocker.isEnabled ? \"Start Focusing\" : \"Finish Setup Later\")"),
        "Safari setup should lead to readiness review, while the welcome Add Websites action should go to the website list instead of a vague setup exit."
    )

    try require(
        !contentView.contains("SETUP CHECK") &&
            !contentView.contains("Text(\"\\(onboardingReadyCount)/\\(onboardingReadyTotal) done\")") &&
            !contentView.contains("Ready to test") &&
            !contentView.contains("Finish setup"),
        "The first-session Ready step must not render a dashboard-style setup score in the first viewport."
    )

    try require(
        developmentStatus.contains("swift Tools/Onboarding/VerifyFirstSessionReadinessContract.swift"),
        "Development status must list the first-session readiness contract in the verification checklist."
    )

    try require(
        designQA.contains("First protected-session readiness") &&
            mobbinReferences.contains("First Protected Session Readiness"),
        "Design QA and Mobbin reference ledgers must document the first-session readiness pass."
    )

    print("First-session readiness contract verified: iOS onboarding ends in one app/site blocker next action with setup details tucked away.")
}

do {
    try run()
} catch {
    let message = "First-session readiness contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
