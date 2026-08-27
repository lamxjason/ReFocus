import Foundation

enum SafariOnboardingPrimaryActionError: Error, CustomStringConvertible {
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
        throw SafariOnboardingPrimaryActionError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SafariOnboardingPrimaryActionError.missingContract(message)
    }
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let planner = try source("ReFocus/Core/Models/OnboardingProofStartPlanner.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/safari-onboarding-primary-action-20260618/ios-onboarding-safari-primary.png"

    try require(
        ios.contains("permissionStep") &&
            ios.contains("primaryButton(permissionPrimaryTitle") &&
            ios.contains("OnboardingProofStartPlanner.permissionContinueTitle") &&
            ios.contains("finishFirstRun()") &&
            !ios.contains("WebsitePresetPack") &&
            !ios.contains("Choose a starter list. Edit anytime."),
        "iOS permission must keep one primary pipe action and Continue to Focus. That continue is not a receipt."
    )
    try require(
        planner.contains("static let permissionContinueTitle = \"Continue to Focus\""),
        "Permission continue must stay Continue to Focus."
    )

    try require(
        developmentStatus.contains("Safari Onboarding Primary Action") &&
            developmentStatus.contains("VerifySafariOnboardingPrimaryActionContract.swift") &&
            developmentStatus.contains(screenshotPath) &&
            !developmentStatus.contains("| Safari Onboarding Primary Action | 🔄"),
        "DEVELOPMENT_STATUS.md must record the Safari onboarding primary-action pass."
    )
    try require(
        designQA.contains("Safari Onboarding Primary Action") &&
            designQA.contains("Opal setup reference") &&
            designQA.contains(screenshotPath),
        "DESIGN_QA.md must record the Safari onboarding primary-action design decision."
    )
    try require(
        physicalQA.contains("Safari Onboarding Primary Action: **passed source/Mobbin/contract/screenshot/build verification; physical runtime proof blocked**") &&
            !physicalQA.contains("Safari Onboarding Primary Action: **source/Mobbin/contract verification in progress"),
        "PHYSICAL_DEVICE_QA.md must record this slice as verified while keeping physical runtime proof blocked."
    )
    try require(
        mobbinReferences.contains("Safari Onboarding Primary Action") &&
            mobbinReferences.contains("https://mobbin.com/screens/502b160e-bd5a-40a5-8445-f1978787f26d"),
        "MOBBIN_REFERENCES.md must record the Mobbin setup reference for the Safari primary action."
    )
    print("Safari onboarding primary action verified: live permission keeps one pipe verb plus Continue to Focus; leftover packs stay gone.")
} catch {
    let message = "Safari onboarding primary action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
