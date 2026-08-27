import Foundation

enum OnboardingSyncHonestPolicyCopyError: Error, CustomStringConvertible {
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
        throw OnboardingSyncHonestPolicyCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingSyncHonestPolicyCopyError.missingContract(message)
    }
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
    let design = try source("DESIGN.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for (name, text) in [("iOS", ios), ("macOS", mac)] {
        try require(
            !text.contains("\"Sync ready\"") &&
                !text.contains("prepared for proof") &&
                !text.contains("website policy") &&
                !text.contains("WebsitePresetPack") &&
                !text.contains("macOnboardingWebsitePresetPacksSection") &&
                !text.contains("because Apple does not let app selections sync"),
            "\(name) first-run must not call paid sync ready, remount leftover packs, or use policy jargon."
        )
    }

    try require(
        design.contains("Never say Mac and iPhone from Premium or sign-in alone.") &&
            design.contains("Premium stays in Settings."),
        "DESIGN.md must keep Premium off the live walk and refuse a Mac-and-iPhone claim from purchase alone."
    )

    try require(
        developmentStatus.contains("Onboarding Same-Sites Plain Language") &&
            developmentStatus.contains("Saved sites") &&
            developmentStatus.contains("VerifyOnboardingSyncHonestPolicyCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the onboarding saved-sites plain-language verifier."
    )
    try require(
        designQA.contains("Onboarding Same-Sites Plain Language") &&
            designQA.contains("Saved sites") &&
            designQA.contains("VerifyOnboardingSyncHonestPolicyCopyContract.swift"),
        "DESIGN_QA.md must record the onboarding saved-sites plain-language verifier."
    )
    try require(
        mobbinReferences.contains("Onboarding Same-Sites Plain Language") &&
            mobbinReferences.contains("https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61") &&
            mobbinReferences.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "MOBBIN_REFERENCES.md must record the Opal and Calm references for onboarding saved-sites plain language."
    )

    print("Onboarding saved-sites plain language verified: live first-run has no leftover packs and no ready-from-Premium claim.")
} catch {
    let message = "Onboarding sync honest policy copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
