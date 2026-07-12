import Foundation

enum OnboardingNoSoftExitError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractViolation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractViolation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OnboardingNoSoftExitError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingNoSoftExitError.contractViolation(message)
    }
}

func requireAbsent(_ source: String, _ forbidden: [String], _ message: String) throws {
    let hits = forbidden.filter { source.contains($0) }
    try require(hits.isEmpty, "\(message) Found: \(hits.joined(separator: ", "))")
}

func slice(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw OnboardingNoSoftExitError.contractViolation("Missing start marker: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw OnboardingNoSoftExitError.contractViolation("Missing end marker after \(startMarker): \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try requireAbsent(
    contentView,
    [
        "Skip Setup",
        "Skip for Now",
        "Finish Setup Later",
        "Skip For Now",
        "I'll Choose Apps Later",
    ],
    "Onboarding must not offer vague soft-exit copy that makes unfinished protection feel optional or complete."
)

let iosWelcome = try slice(contentView, from: "struct OnboardingFlowView", to: "// MARK: - Sync Step")
try require(
    iosWelcome.contains("title: \"Add sites\"") &&
        iosWelcome.contains("subtitle: \"Start with the sites you keep opening. You can add more later.\"") &&
        iosWelcome.contains("onboardingWebsitePresetPacksSection") &&
        iosWelcome.contains("if websiteSyncManager.blockedWebsites.isEmpty") &&
        iosWelcome.contains("finishOnboarding(tab: \"blocks\", screen: \"websites\")") &&
        iosWelcome.contains("Text(websiteSyncManager.blockedWebsites.isEmpty ? \"Add websites\" : \"Continue\")") &&
        iosWelcome.contains("Text(\"Skip for now\")") &&
        iosWelcome.contains("withAnimation { currentStep = 1 }") &&
        !iosWelcome.contains("Text(\"I already added sites\")"),
    "iOS welcome must start from saved sites, keep Add websites honest when empty, continue after quick-add, and keep Mac/iPhone setup as the secondary path."
)

try require(
    contentView.contains("Text(blockEnforcementManager.isScreenTimeAuthorized ? \"Continue\" : \"Skip apps\")"),
    "iOS Screen Time step must make app blocking clearly optional while continuing users toward website setup."
)

try require(
    contentView.contains("Text(\"Continue\")") &&
        !contentView.contains("Text(contentBlocker.isEnabled ? \"Review Readiness\" : \"Finish Setup Later\")"),
    "iOS Safari setup must always continue to readiness review, even when the extension still needs manual setup."
)

let macWelcome = try slice(contentView, from: "struct MacOnboardingView", to: "private var syncStep: some View")
try require(
    macWelcome.contains("title: \"Add sites\"") &&
        macWelcome.contains("subtitle: \"Start with the sites you keep opening. You can add more later.\"") &&
        macWelcome.contains("macOnboardingWebsitePresetPacksSection") &&
        macWelcome.contains("primaryAction(hasWebsitePolicy ? \"Continue\" : \"Add websites\")") &&
        macWelcome.contains("if hasWebsitePolicy") &&
        macWelcome.contains("onComplete(.websites)") &&
        macWelcome.contains("secondaryAction(\"Skip for now\")") &&
        macWelcome.contains("withAnimation(DesignSystem.Animation.standard) { currentStep = 1 }") &&
        !macWelcome.contains("secondaryAction(\"I already added sites\")") &&
        !macWelcome.contains("onComplete(.apps)"),
    "macOS welcome must start from distracting sites, keep Add Websites honest when empty, continue after quick-add, and keep Mac/iPhone setup as the secondary path."
)

try require(
    contentView.contains("secondaryAction(\"Skip apps\")") &&
        contentView.contains("withAnimation(DesignSystem.Animation.standard) { currentStep = 3 }"),
    "macOS Apps step must route optional app blocking into readiness review with clear skip-apps language."
)

try require(
    developmentStatus.contains("Onboarding No Soft Exit") &&
        developmentStatus.contains("VerifyOnboardingNoSoftExitContract.swift"),
    "DEVELOPMENT_STATUS.md must record the no-soft-exit onboarding trust pass."
)

try require(
    designQA.contains("Onboarding No Soft Exit") &&
        designQA.contains("readiness review"),
    "DESIGN_QA.md must record the no-soft-exit design audit."
)

try require(
    mobbinReferences.contains("Onboarding No Soft Exit") &&
        mobbinReferences.contains("setup checklist"),
    "MOBBIN_REFERENCES.md must tie the no-soft-exit pass to setup references."
)

print("Onboarding no-soft-exit contract verified: iOS/macOS setup starts from distracting sites, keeps vague exits out, and lets quick-add continue.")
