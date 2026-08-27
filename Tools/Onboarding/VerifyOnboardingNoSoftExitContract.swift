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

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
let model = try source("ReFocus/Features/Onboarding/OnboardingModel.swift")
let planner = try source("ReFocus/Core/Models/OnboardingProofStartPlanner.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

for (name, text) in [("iOS first-run", ios), ("Mac first-run", mac)] {
    try requireAbsent(
        text,
        [
            "Skip Setup",
            "Skip for Now",
            "Finish Setup Later",
            "Skip For Now",
            "I'll Choose Apps Later",
            "Skip for now",
            "WebsitePresetPack",
            "onboardingWebsitePresetPacksSection",
            "macOnboardingWebsitePresetPacksSection",
        ],
        "\(name) must not offer vague soft-exit copy or remount leftover starter packs."
    )
    try require(
        text.contains("OnboardingBlockerIdentityCatalog") &&
            text.contains("finishFirstRun()") &&
            text.contains("OnboardingProofStartPlanner.permissionContinueTitle"),
        "\(name) must finish to Focus; permission continue is not a skip."
    )
}

try require(
    model.contains("initialStep: OnboardingStep = .blockers"),
    "Live first-run must default to blockers."
)
try require(
    planner.contains("static let permissionContinueTitle = \"Continue to Focus\""),
    "Permission continue must stay Continue to Focus, not Skip for now."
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

print("Onboarding no-soft-exit contract verified: live first-run has no Skip for now and no leftover starter packs.")
