import Foundation

enum OnboardingActionHonestyError: Error, CustomStringConvertible {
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
        throw OnboardingActionHonestyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingActionHonestyError.contractViolation(message)
    }
}

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

for (name, text) in [("iOS", ios), ("Mac", mac)] {
    try require(
        text.contains("primaryButton(\"Continue\")") &&
            text.contains("continueFromBlockers()") &&
            text.contains("OnboardingBlockerIdentityCatalog") &&
            text.contains("websiteSyncManager.addWebsite") &&
            !text.contains("WebsitePresetPack") &&
            !text.contains("Add websites") &&
            !text.contains("Skip for now"),
        "\(name) first-run Continue must mean continue from chosen blockers, not leftover pack add or skip."
    )
}

try require(
    developmentStatus.contains("Onboarding Add Websites Action Honesty") &&
        developmentStatus.contains("VerifyOnboardingActionHonestyContract.swift"),
    "DEVELOPMENT_STATUS.md must record the onboarding action-honesty pass."
)
try require(
    designQA.contains("Onboarding Add Websites Action Honesty") &&
        designQA.contains("`Add Websites` still opens Websites when no site is saved"),
    "DESIGN_QA.md must record the action-label audit and decision."
)
try require(
    mobbinReferences.contains("Onboarding Add Websites Action Honesty") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Calm"),
    "MOBBIN_REFERENCES.md must record the Opal/Calm references used for the action-honesty pass."
)
try require(
    physicalQA.contains("Onboarding Add Websites Action Honesty") &&
        physicalQA.contains("physical runtime proof blocked"),
    "PHYSICAL_DEVICE_QA.md must keep the physical runtime boundary explicit for this onboarding pass."
)

print("Onboarding action honesty verified: live first-run Continue is blockers, not leftover starter-pack add.")
