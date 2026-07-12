import Foundation

enum MacFirstSessionReadinessContractError: Error, CustomStringConvertible {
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
        throw MacFirstSessionReadinessContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFirstSessionReadinessContractError.missingContract(message)
    }
}

func run() throws {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        contentView.contains("MacOnboardingView(initialStep: onboardingInitialStep) { targetSection in") &&
            contentView.contains("selectedSectionRaw = targetSection.rawValue") &&
            contentView.contains("let onComplete: (MacContentView.MacSection) -> Void") &&
            contentView.contains("private var macReadyTargetSection: MacContentView.MacSection"),
        "Mac onboarding completion must route users to the next missing setup section instead of always opening Apps."
    )

    try require(
            contentView.contains("@StateObject private var websiteSyncManager = WebsiteSyncManager.shared") &&
            contentView.contains("@StateObject private var networkManager = NetworkExtensionManager.shared") &&
            contentView.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared") &&
            contentView.contains("Start one focus") &&
            contentView.contains("Text(macReadySummaryTitle)") &&
            contentView.contains("Text(macReadySummaryDetail)") &&
            contentView.contains("Text(\"What's included\")") &&
            contentView.contains("private var macReadyNextDetail: String") &&
            contentView.contains("macReadyCount") &&
            contentView.contains("macReadyTotal"),
        "Mac Ready step must observe website, Network Extension, and device-sync readiness while presenting an object-first readiness summary and one next action instead of a visible setup score."
    )

    try require(
        contentView.contains("private var macReadyPageTitle: String") &&
            contentView.contains("return \"Turn on Mac\"") &&
            contentView.contains("return macBlockListTitle") &&
            contentView.contains("return \"So saved sites can block during Focus.\"") &&
            !contentView.contains("Text(macReadyPrimaryActionTitle)\n                            .font(DesignSystem.Typography.headline)"),
        "Mac first-session readiness must show the blocked objects as the hero summary, not repeat the primary action as the card title."
    )

    try require(
        contentView.contains("Mac app blocking") &&
            contentView.contains("Websites") &&
            contentView.contains("Mac") &&
            contentView.contains("Mac and iPhone"),
        "Mac Ready step must keep websites, this-Mac blocking, Mac and iPhone, and local app details available without putting a checklist in the first scan."
    )

    try require(
        contentView.contains("first-session-setup") &&
            contentView.contains("Open sites") &&
            contentView.contains("Update saved sites") &&
            contentView.contains("Start Focus"),
        "Mac Ready step must support deep-link QA and specific next actions for websites, Mac and iPhone setup, and finished readiness."
    )

    try require(
        !contentView.contains("SETUP CHECK") &&
            !contentView.contains("Text(\"\\(macReadyCount)/\\(macReadyTotal) done\")") &&
            !contentView.contains("ProgressView(value: Double(macReadyCount)") &&
            !contentView.contains("Ready to test"),
        "macOS onboarding must not render a dashboard-style setup score or progress bar in the first viewport."
    )

    try require(
        mobbinReferences.contains("First Protected Session Readiness") &&
            mobbinReferences.contains("1Password") &&
            mobbinReferences.contains("Surfshark") &&
            mobbinReferences.contains("NordVPN") &&
            mobbinReferences.contains("Tailscale"),
        "Mobbin ledger must anchor desktop readiness to high-quality setup checklist references."
    )

    try require(
        developmentStatus.contains("swift Tools/Onboarding/VerifyMacFirstSessionReadinessContract.swift") &&
            developmentStatus.contains("macOS first-session readiness"),
        "Development status must list the macOS first-session readiness contract and status."
    )

    try require(
        designQA.contains("macOS first-session readiness") &&
            physicalQA.contains("macOS first-session readiness"),
        "Design QA and physical QA ledgers must document macOS first-session readiness evidence."
    )

    print("macOS first-session readiness contract verified: onboarding shows one app/site blocker next action and keeps setup details tucked away.")
}

do {
    try run()
} catch {
    let message = "macOS first-session readiness contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
