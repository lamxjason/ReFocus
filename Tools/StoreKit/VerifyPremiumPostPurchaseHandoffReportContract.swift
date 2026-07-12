import Foundation

enum PremiumPostPurchaseHandoffReportContractError: Error, CustomStringConvertible {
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
        throw PremiumPostPurchaseHandoffReportContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPostPurchaseHandoffReportContractError.missingContract(message)
    }
}

func requireOrder(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw PremiumPostPurchaseHandoffReportContractError.missingContract(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PremiumPostPurchaseHandoffReportContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PremiumPostPurchaseHandoffReportContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
let references = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let activeSetupFirstViewport = try section(paywall, from: "private var premiumSetupSection: some View", to: "private var premiumSetupDetailsDisclosure")

try require(
    paywall.contains("@State private var premiumSetupHandoffCopiedAt: Date?") &&
        paywall.contains("premiumSetupHandoffSection") &&
        paywall.contains("private var premiumSetupHandoffSection: some View"),
    "Premium paywall must keep copy state and render a post-purchase setup handoff inside Premium setup."
)

try requireOrder(
    paywall,
    "premiumSetupDetailsDisclosure",
    "premiumSetupHandoffSection",
    "Premium setup handoff must live inside the setup details disclosure, not as first-viewport chrome."
)

try requireOrder(
    paywall,
    "premiumSetupDetailsDisclosure",
    "premiumProtectionSetupSection",
    "Local blocker checklist must live inside the setup details disclosure, not as first-viewport chrome."
)

try require(
    !activeSetupFirstViewport.contains("premiumSetupHandoffSection") &&
        !activeSetupFirstViewport.contains("premiumProtectionSetupSection") &&
        !activeSetupFirstViewport.contains("premiumSetupDeviceBridgeSection") &&
        activeSetupFirstViewport.contains("premiumSetupDetailsDisclosure"),
    "Active Premium first viewport must show one action and a details disclosure, not duplicate relationship rows, reports, or blocker checklists."
)

try require(
    paywall.contains("Text(\"What's included\")") &&
        paywall.contains("Text(\"Help & Support\")") &&
        paywall.contains("Text(premiumSetupHandoffSummary)") &&
        paywall.contains("Text(premiumSetupHandoffCopiedText)") &&
        paywall.contains("premiumSetupHandoffActionLabel(\"Copy\"") &&
        paywall.contains("premiumSetupHandoffActionLabel(\"Share\"") &&
        paywall.contains("ShareLink(item: premiumSetupHandoffReport)"),
    "Premium setup handoff must show a compact setup-help section with copy/share actions."
)

try require(
    paywall.contains("Private until you copy or share."),
    "Premium setup help must be framed as private secondary detail, not a required setup step."
)

try require(
        paywall.contains("private var premiumSetupHandoffReport: String") &&
        paywall.contains("ReFocus Plan Help") &&
        paywall.contains("\"Purchase event: \\(premiumPurchaseEventSummary)\"") &&
        paywall.contains("\"Next action: \\(premiumSetupNextActionTitle)\"") &&
        paywall.contains("\"Next detail: \\(premiumSetupNextStepDetail)\"") &&
        paywall.contains("\"Subscription active: \\(premiumManager.isPremium ? \"yes\" : \"no\")\"") &&
        paywall.contains("\"Apple account: \\(supabaseManager.isAuthenticated ? \"connected\" : \"needed\")\"") &&
        paywall.contains("\"Current device registered: \\(deviceRegistry.currentDeviceIsRegistered ? \"yes\" : \"no\")\"") &&
        paywall.contains("\"\\(currentDeviceName): \\(premiumDeviceSyncStatus) - \\(premiumDeviceSyncDetail)\"") &&
        paywall.contains("\"Saved sites: \\(websiteSyncManager.blockedWebsites.count)\"") &&
        paywall.contains("\"Protection: \\(premiumProtectionReadyCount)/\\(premiumProtectionTotal)\"") &&
        paywall.contains("\"Needs attention: \\(premiumSetupProblemText ?? \"none\")\"") &&
        paywall.contains("\"Signed-device check still needed for Screen Time, Safari, and Network Filter blocking.\""),
    "Premium setup handoff report must export purchase event, next action/detail, device registration, setup issue, website policy, protection count, and proof boundary."
)

    try require(
            paywall.contains("private var premiumPurchaseEventSummary: String") &&
        paywall.contains("private var premiumSetupNextActionTitle: String") &&
        paywall.contains("return \"Sign in with Apple\"") &&
        paywall.contains("return \"Save on \\(currentDeviceName)\"") &&
        paywall.contains("Text(isRetryingPremiumSetupSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")") &&
        paywall.contains("return \"Start Focus\""),
    "Premium setup handoff must derive the current next action from account, sync, and protection readiness."
)

try require(
    paywall.contains("copyToPasteboard(premiumSetupHandoffReport)") &&
        paywall.contains("premiumSetupHandoffCopiedAt = Date()") &&
        paywall.contains("premiumSetupHandoffActionLabel("),
    "Premium setup handoff must support copy feedback through the existing pasteboard helper and shared action labels."
)

try require(
    iconography.contains("static let setupHandoff = \"doc.on.clipboard\""),
    "Premium iconography must use a copyable-handoff icon for setup handoff rows instead of a completed-check symbol."
)

try require(
    references.contains("Premium Paid Path Opal Calm Simplification") &&
        references.contains("https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978") &&
        references.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
        references.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
        references.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
    "Mobbin reference ledger must record only Opal and Calm references for the current post-purchase setup language."
)

try require(
    designQA.contains("Premium Paid Path Opal Calm Simplification") &&
        designQA.contains("VerifyPremiumPostPurchaseHandoffReportContract.swift") &&
        designQA.contains("Help & Support"),
    "Design QA must record the post-purchase handoff verification."
)

try require(
    developmentStatus.contains("Premium Paid Path Opal Calm Simplification") &&
        developmentStatus.contains("VerifyPremiumPostPurchaseHandoffReportContract.swift"),
    "Development status must record the post-purchase handoff verifier."
)

print("Premium post-purchase setup handoff verified: paid setup now exports compact setup help with next action, sync state, policy readiness, and signed-device proof boundary.")
