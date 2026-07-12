import Foundation

enum MacOnboardingQASnapshotRoutingContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacOnboardingQASnapshotRoutingContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacOnboardingQASnapshotRoutingContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

do {
    let app = try source("ReFocus/App/ReFocusApp.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(app, "private static func macOnboardingSnapshotStep(for screen: String?) -> Int?", "Mac QA snapshot routing must map onboarding routes before rendering.")
    try requireContains(app, "MacOnboardingView(initialStep: onboardingStep)", "Mac onboarding snapshots must render the requested onboarding step, not always step zero.")
    try requireContains(app, #"case "onboarding-sync", "setup-sync", "sync-setup":"#, "Mac QA must capture the paid Mac/iPhone onboarding step directly.")
    try requireContains(app, #"case "onboarding-apps", "setup-apps", "apps-setup":"#, "Mac QA must capture the local app onboarding step directly.")
    try requireContains(app, #"case "onboarding-ready", "setup-ready", "ready-setup", "first-session-setup", "first-session-setup-saved-sites", "onboarding-ready-saved-sites", "setup-ready-saved-sites":"#, "Mac QA must capture the final onboarding/start step directly.")
    try require(!app.contains(#"MacOnboardingView(initialStep: 0) { _ in }"#), "Mac onboarding QA snapshots must not be locked to the first step.")
    try requireContains(contentView, #"eyebrow: "Yearly plan""#, "Mac onboarding sync step must use a plan eyebrow instead of repeating the device pair.")
    try requireContains(contentView, #"title: premiumManager.isPremium ? "Sign in once" : "Saved sites""#, "Mac onboarding sync step must lead with the saved object instead of repeating the device value.")
    try requireContains(contentView, #"return "Plan""#, "Mac onboarding shell header must not repeat Mac and iPhone above the same page title.")
    try requireContains(contentView, #"Text("Annual")"#, "Mac onboarding sync step must avoid repeating the Saved sites label inside the plan card.")
    try requireContains(contentView, #"Text(premiumManager.isPremium ? "Use one account." : "$99/year. Sites on Mac and iPhone.")"#, "Mac onboarding sync step must keep the annual plan detail calm and sparse.")
    try requireContains(contentView, "private var macOnboardingHeaderTitle: String", "Mac onboarding shell header must change with each step.")
    try requireContains(contentView, #"Text(macOnboardingHeaderTitle)"#, "Mac onboarding shell header must not be hard-coded to Saved sites.")
    try requireContains(contentView, #"Text(macOnboardingHeaderSubtitle)"#, "Mac onboarding shell subtitle must not repeat stale step labels.")
    try require(!contentView.contains("Text(\"Saved sites\")\n                    .font(DesignSystem.Typography.headline)"), "Mac onboarding shell header must not stay stuck on Saved sites.")

    let screenshotPaths = [
        "scratch/qa/goal-continuation-20260626/onboarding-sync-after-macos.png",
        "scratch/qa/goal-continuation-20260626/mac-onboarding-flow/onboarding-sync-after.png",
        "scratch/qa/goal-continuation-20260626/mac-onboarding-flow/onboarding-apps-after.png",
        "scratch/qa/goal-continuation-20260626/mac-onboarding-flow/onboarding-ready-after.png"
    ]

    for screenshotPath in screenshotPaths {
        try require(
            FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
            "Missing Mac onboarding screenshot evidence: \(screenshotPath)"
        )
    }

    let ledgerNeedles = [
        "Mac Onboarding QA Snapshot Routing",
        "Mac Onboarding Dynamic Step Header",
        "VerifyMacOnboardingQASnapshotRoutingContract.swift",
        "onboarding-sync-after-macos.png",
        "onboarding-apps-after.png",
        "onboarding-ready-after.png"
    ]

    for ledger in [developmentStatus, designQA, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Mac onboarding QA route fix.")
        }
    }

    print("Mac onboarding QA snapshot routing verified: onboarding, Mac/iPhone, apps, and ready steps render directly for screenshot audit.")
} catch {
    let message = "Mac onboarding QA snapshot routing verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
