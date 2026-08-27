import Foundation

enum SafariOnboardingHonestEnforcementCopyError: Error, CustomStringConvertible {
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
        throw SafariOnboardingHonestEnforcementCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SafariOnboardingHonestEnforcementCopyError.missingContract(message)
    }
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let planner = try source("ReFocus/Core/Models/OnboardingProofStartPlanner.swift")
    let design = try source("DESIGN.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !ios.contains("\"Website enforcement ready\"") &&
            !ios.contains("Your website policy can now protect Safari during focus sessions.") &&
            !ios.contains("Distracting domains can be blocked in Safari.") &&
            !ios.contains("badge: contentBlocker.isEnabled ? \"Ready\"") &&
            !ios.contains("WebsitePresetPack") &&
            !ios.contains("onboardingWebsitePresetPacksSection"),
        "Safari first-run must not claim blocking from an enabled extension or remount leftover packs."
    )
    try require(
        ios.contains("if hasWebsiteTargets && !contentBlocker.isEnabled { return \"Turn on Safari blocking\"") &&
            ios.contains("OnboardingProofStartPlanner.permissionContinueTitle") &&
            planner.contains("static let permissionContinueTitle = \"Continue to Focus\""),
        "Permission must keep Turn on Safari as the pipe verb. Continue to Focus is not a receipt."
    )
    try require(
        design.contains("Permission can continue to Focus without the pipe. That continue is not a receipt."),
        "DESIGN.md must lock that permission continue is not a Safari receipt."
    )

    try require(
        developmentStatus.contains("Safari Onboarding Honest Enforcement Copy") &&
            developmentStatus.contains("VerifySafariOnboardingHonestEnforcementCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Safari onboarding honest-enforcement verifier."
    )
    try require(
        designQA.contains("Safari Onboarding Honest Enforcement Copy") &&
            designQA.contains("VerifySafariOnboardingHonestEnforcementCopyContract.swift"),
        "DESIGN_QA.md must record the Safari onboarding honest-enforcement verifier."
    )
    try require(
        mobbinReferences.contains("Safari Onboarding Honest Enforcement Copy") &&
            mobbinReferences.contains("Enabled extension is not the same as proven blocking"),
        "MOBBIN_REFERENCES.md must record the Safari onboarding honest-enforcement references."
    )

    print("Safari onboarding honest enforcement copy verified: enabled Safari is not proven blocking; leftover packs stay gone.")
} catch {
    let message = "Safari onboarding honest enforcement copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
