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

func slice(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw OnboardingSyncHonestPolicyCopyError.missingContract("Missing start marker: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw OnboardingSyncHonestPolicyCopyError.missingContract("Missing end marker after \(startMarker): \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let iosOnboarding = try slice(
        contentView,
        from: "struct OnboardingFlowView",
        to: "struct MacOnboardingView"
    )
    let iosSyncStep = try slice(
        iosOnboarding,
        from: "// MARK: - Sync Step",
        to: "// MARK: - Screen Time Step"
    )
    let macOnboarding = try slice(
        contentView,
        from: "struct MacOnboardingView",
        to: "private var appsStep: some View"
    )
    let macSyncStep = try slice(
        macOnboarding,
        from: "private var syncStep: some View",
        to: "private var macOnboardingWebsitePresetPacksSection: some View"
    )

    try require(
        !iosSyncStep.contains("\"Sync ready\"") &&
            !iosSyncStep.contains("badge: premiumManager.isPremium ? \"Ready\"") &&
            !iosSyncStep.contains("Domains added on Mac can protect Safari on iPhone.") &&
            !iosSyncStep.contains("prepared for proof") &&
            !iosSyncStep.contains("website policy") &&
            !iosSyncStep.contains("\"1. Add sites once\"") &&
            !iosSyncStep.contains("\"2. Sign in on both\"") &&
            !iosSyncStep.contains("\"3. Turn on both blockers\""),
        "iOS onboarding sync step must not call paid sync ready or use policy/proof jargon."
    )

    try require(
        iosSyncStep.contains("eyebrow: \"Yearly plan\"") &&
            iosSyncStep.contains("title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"") &&
            iosSyncStep.contains("subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"") &&
            iosSyncStep.contains("Text(\"Annual\")") &&
            iosSyncStep.contains("Use one account.") &&
            iosSyncStep.contains("$99/year. Sites on Mac and iPhone.") &&
            iosSyncStep.contains("Apps stay on each device.") &&
            !iosSyncStep.contains("$99/year. Mac and iPhone.") &&
            !iosSyncStep.contains("because Apple does not let app selections sync") &&
            iosSyncStep.contains("Text(premiumManager.isPremium ? \"Continue\" : \"See yearly plan\")"),
        "iOS onboarding sync step must explain paid Mac and iPhone setup as one short annual plan row with local app setup kept plain."
    )

    try require(
        !macSyncStep.contains("\"Sync ready\"") &&
            !macSyncStep.contains("\"Website sync is ready\"") &&
            !macSyncStep.contains("badge: premiumManager.isPremium ? \"Ready\"") &&
            !macSyncStep.contains("prepared for proof") &&
            !macSyncStep.contains("website policy") &&
            !macSyncStep.contains("\"1. Add sites once\"") &&
            !macSyncStep.contains("\"2. Sign in on both\"") &&
            !macSyncStep.contains("\"3. Turn on both blockers\""),
        "macOS onboarding sync step must not call website sync ready or use policy/proof jargon."
    )

    try require(
        macSyncStep.contains("eyebrow: \"Yearly plan\"") &&
            macSyncStep.contains("title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"") &&
            macSyncStep.contains("subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"") &&
            macSyncStep.contains("Text(\"Annual\")") &&
            macSyncStep.contains("Use one account.") &&
            macSyncStep.contains("$99/year. Sites on Mac and iPhone.") &&
            macSyncStep.contains("Apps stay on Mac.") &&
            macSyncStep.contains("secondaryAction(\"Skip for now\")") &&
            !macSyncStep.contains("$99/year. Mac and iPhone.") &&
            !macSyncStep.contains("because Apple does not let app selections sync") &&
            !macSyncStep.contains("macOnboardingWebsitePresetPacksSection") &&
            macSyncStep.contains("primaryAction(premiumManager.isPremium ? \"Continue\" : \"See yearly plan\")"),
        "macOS onboarding sync step must mirror the saved-sites setup model without mixing starter packs into device linking."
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

    print("Onboarding saved-sites plain language verified: iOS and macOS onboarding explain Mac/iPhone setup with saved sites, keep apps local, and avoid technical policy/proof jargon in the first scan.")
} catch {
    let message = "Onboarding sync honest policy copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
