import Foundation

enum OnboardingOpalCalmFirstRunSimplicityError: Error, CustomStringConvertible {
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
        throw OnboardingOpalCalmFirstRunSimplicityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingOpalCalmFirstRunSimplicityError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
    let model = try source("ReFocus/Features/Onboarding/OnboardingModel.swift")
    let planner = try source("ReFocus/Core/Models/OnboardingProofStartPlanner.swift")
    let design = try source("DESIGN.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(model, "initialStep: OnboardingStep = .blockers", "Live first-run must start on blockers.")
    try requireContains(planner, "static let permissionContinueTitle = \"Continue to Focus\"", "Permission continue must stay Continue to Focus.")
    try requireContains(design, "First-run is blockers, then permission only if a chosen pipe is off, then Focus.", "DESIGN.md must lock the live first-run walk.")
    try requireContains(design, "Sites have no starter packs.", "DESIGN.md must lock that Sites have no starter packs.")

    let onboardingSource = ios + mac
    for token in [
        "title: \"Choose what pulls you away\"",
        "OnboardingBlockerIdentityCatalog",
        "websiteSyncManager.addWebsite",
        "primaryButton(\"Continue\")",
        "finishFirstRun()",
        "OnboardingProofStartPlanner.permissionContinueTitle"
    ] {
        try requireContains(onboardingSource, token, "Live first-run must stay short: blockers, Continue, then Focus.")
    }

    for token in [
        "Choose a starter list. Edit anytime.",
        "Skip for now",
        "WebsitePresetPack",
        "onboardingWebsitePresetPacksSection",
        "macOnboardingWebsitePresetPacksSection",
        "Pick a starter list. Edit it anytime.",
        "Mac + iPhone"
    ] {
        try requireNotContains(onboardingSource, token, "Live first-run must not remount leftover packs, Skip for now, or checklist copy.")
    }

    let ledgerNeedles = [
        "Onboarding Opal Calm First Run Simplicity",
        "VerifyOnboardingOpalCalmFirstRunSimplicityContract.swift",
        "https://mobbin.com/flows/91394aa7-8b77-461f-b95a-ad3f177e98f3",
        "https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b",
        "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245",
        "https://mobbin.com/screens/1c39558d-3f43-42bf-b2f6-3f2c37b495e3"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm onboarding simplicity pass.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep onboarding source proof separate from real blocking and live sync proof.")

    print("Onboarding Opal/Calm first-run simplicity verified: live first-run is blockers then Focus; leftover packs stay gone.")
} catch {
    let message = "Onboarding Opal/Calm first-run simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
