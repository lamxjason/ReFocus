import Foundation

enum OnboardingWebsiteFirstQuickAddError: Error, CustomStringConvertible {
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
        throw OnboardingWebsiteFirstQuickAddError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingWebsiteFirstQuickAddError.missingContract(message)
    }
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
    let model = try source("ReFocus/Features/Onboarding/OnboardingModel.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        model.contains("initialStep: OnboardingStep = .blockers"),
        "Live first-run must start on blockers."
    )

    for (name, text) in [("iOS", ios), ("Mac", mac)] {
        try require(
            text.contains("title: \"Choose what pulls you away\"") &&
                text.contains("OnboardingBlockerIdentityCatalog") &&
                text.contains("websiteSyncManager.addWebsite") &&
                !text.contains("WebsitePresetPack") &&
                !text.contains("starterPacks") &&
                !text.contains("onboardingWebsitePresetPacksSection") &&
                !text.contains("macOnboardingWebsitePresetPacksSection") &&
                !text.contains("Choose a starter list"),
            "\(name) first-run must add sites through identity chips or typed add, not leftover packs."
        )
    }

    try require(
        mobbinReferences.contains("Onboarding Website First Quick Add") &&
            mobbinReferences.contains("https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b") &&
            mobbinReferences.contains("https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245"),
        "Mobbin references must record the Opal setup/start and Calm onboarding flows used for this pass."
    )
    try require(
        developmentStatus.contains("Onboarding Website First Quick Add") &&
            developmentStatus.contains("VerifyOnboardingWebsiteFirstQuickAddContract.swift"),
        "Development status must record the onboarding website-first quick-add pass."
    )
    try require(
        designQA.contains("Onboarding Website First Quick Add") &&
            designQA.contains("starter lists now live on the first onboarding screen"),
        "Design QA must record the first-screen quick-add decision."
    )
    try require(
        physicalQA.contains("Onboarding Website First Quick Add") &&
            physicalQA.contains("does not prove Safari, Chrome, StoreKit, or live Mac/iPhone sync"),
        "Physical QA must keep runtime proof boundaries explicit for this onboarding pass."
    )

    print("Onboarding website-first quick add verified: live first-run uses identity chips, not leftover starter packs.")
} catch {
    let message = "Onboarding website-first quick add verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
