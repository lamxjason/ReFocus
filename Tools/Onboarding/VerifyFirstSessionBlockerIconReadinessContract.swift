import Foundation

enum FirstSessionBlockerIconReadinessContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/first-session-blocker-icons-20260622/iphone17-first-session-saved-sites.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FirstSessionBlockerIconReadinessContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FirstSessionBlockerIconReadinessContractError.missingContract(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FirstSessionBlockerIconReadinessContractError.missingFile(path)
    }
}

let contentView = try source("ReFocus/App/ContentView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireFile(screenshotPath)

try require(
    contentView.contains("private func setupRow<IconContent: View>") &&
        contentView.contains("@ViewBuilder icon: () -> IconContent") &&
        contentView.contains("icon()\n                .frame(width: 42, height: 30, alignment: .leading)"),
    "First-session setup rows must accept real icon views instead of only SF Symbol strings."
)

try require(
    contentView.contains("private var hasAnyOnboardingBlockers: Bool") &&
        contentView.contains("private var onboardingBlockListTitle: String") &&
        contentView.contains("private func onboardingBlockListIcon(size: CGFloat)") &&
        contentView.contains("ReFocusTargetSummaryMark(") &&
        contentView.contains("count: blockEnforcementManager.localAppSelection.totalCount + websiteSyncManager.blockedWebsites.count") &&
        !contentView.contains("ScreenTimeTargetIconStack(") &&
        contentView.contains("private var onboardingAppBlockingIcon: some View") &&
        contentView.contains("\"Choose what to block\"") &&
        contentView.contains("finishOnboarding(tab: \"blocks\")"),
    "iOS first-session readiness must use a clean blocker count mark and open the shared Blocks surface when no blockers exist."
)

try require(
        contentView.contains("private var macHasAnyBlockingTargets: Bool") &&
        contentView.contains("private func macBlockListIcon(size: CGFloat)") &&
        contentView.contains("count: appBlocker.blockedApps.count + websiteSyncManager.blockedWebsites.count") &&
        !contentView.contains("MacAppIconStack(") &&
        contentView.contains("private var macAppBlockingIcon: some View") &&
        contentView.contains("return hasMacAppPermission ? \"Start Focus on Mac.\" : \"Turn on Accessibility to block them.\""),
    "macOS first-session readiness must use the same clean blocker count mark, including app-only readiness."
)

for ledger in [mobbinReferences, designQA, developmentStatus, physicalQA] {
    try require(
        ledger.contains("First Session Blocker Icon Readiness") &&
            ledger.contains("VerifyFirstSessionBlockerIconReadinessContract.swift") &&
            ledger.contains(screenshotPath) &&
            ledger.contains("https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9") &&
            ledger.contains("https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f"),
        "Ledgers must record the Mobbin-backed first-session blocker icon pass and screenshot proof."
    )
}

print("First-session blocker icon readiness verified: onboarding setup rows use clean blocker count marks and shared Blocks routing before runtime proof.")
