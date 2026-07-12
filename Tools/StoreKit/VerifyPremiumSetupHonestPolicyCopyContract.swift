import Foundation

enum PremiumSetupHonestPolicyCopyContractError: Error, CustomStringConvertible {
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
        throw PremiumSetupHonestPolicyCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSetupHonestPolicyCopyContractError.missingContract(message)
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let syncSignInContract = try source("Tools/StoreKit/VerifySyncSignInActivationCockpitContract.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        !paywall.contains("ready for active protection") &&
            !paywall.contains("Ready on Mac and iPhone") &&
            !paywall.contains("Your saved sites are ready on Mac and iPhone.") &&
            !paywall.contains("return \"Mac and iPhone ready\""),
        "Premium paywall must not say synced websites or paired devices are ready before runtime proof."
    )

    try require(
            paywall.contains("Sites saved.") &&
            paywall.contains("Add sites once.") &&
            paywall.contains("return \"Add sites once.\"") &&
            paywall.contains("return \"Sites saved. Apps stay on \\(currentDeviceName).\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            paywall.contains("Choose apps for \\(currentDeviceName).") &&
            !paywall.contains("Text(\"Then\")") &&
            paywall.contains("premiumPurchaseNextStepPreviewText"),
        "Premium paywall website rows must use simple saved-sites copy for iOS and macOS setup."
    )

    try require(
        !syncSignIn.contains("Website policy ready to upload") &&
            !syncSignIn.contains("website policy, and paired device are ready") &&
            !syncSignIn.contains("ready for sync proof.") &&
            !syncSignIn.contains("ready for active protection") &&
            !syncSignIn.contains("Your website list is ready."),
        "Sync sign-in must not overstate website policy readiness before paired proof and runtime validation."
    )

    try require(
            syncSignIn.contains("return \"Saved sites\"") &&
            syncSignIn.contains("Text(\"$99/year. Sites on Mac and iPhone.\")") &&
            syncSignIn.contains("return \"Add sites\"") &&
            syncSignIn.contains("return \"Add sites once.\"") &&
            !syncSignIn.contains("sharedBlockingGuideSection") &&
            !syncSignIn.contains("return \"Add once. Use on Mac and iPhone.\"") &&
            !syncSignIn.contains("Then add a distracting site.") &&
            syncSignIn.contains("Saved here.") &&
            syncSignIn.contains("\"Saved.\"") &&
            !syncSignIn.contains("Block the same saved sites on Mac and iPhone.") &&
            !syncSignIn.contains("Open ReFocus with the same Apple account."),
        "Sync sign-in should describe website sync once in the header/action flow while avoiding finished-protection claims."
    )

    try require(
        syncSignInContract.contains("return \\\"Saved sites\\\"") &&
            syncSignInContract.contains("Text(\\\"$99/year. Sites on Mac and iPhone.\\\")") &&
            syncSignInContract.contains("return \\\"Add sites\\\"") &&
            syncSignInContract.contains("!syncSignIn.contains(\"sharedBlockingGuideSection\")") &&
            syncSignInContract.contains("!syncSignIn.contains(\"Add once. Use on Mac and iPhone.\")") &&
            syncSignInContract.contains("Text(syncRecoverySubtitle)") &&
            syncSignInContract.contains("private var syncRecoverySubtitle: String") &&
            syncSignInContract.contains("!syncSignIn.contains(\"This \\\\(currentDeviceName) still needs setup.\")") &&
            syncSignInContract.contains("!syncSignIn.contains(\"Setup did not finish.\")") &&
            !syncSignInContract.contains("Website policy ready to upload"),
        "Existing sync sign-in contract must guard the simple same-websites recovery language."
    )

    try require(
        references.contains("Premium Setup Honest Policy Copy") &&
            references.contains("Ready belongs to verified entitlement, active enforcement, or matched proof states"),
        "Mobbin reference ledger must record the Premium setup honest-policy-copy pass."
    )

    try require(
        developmentStatus.contains("Premium Setup Honest Policy Copy") &&
            developmentStatus.contains("VerifyPremiumSetupHonestPolicyCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Premium setup honest-policy-copy verifier."
    )

    try require(
        designQA.contains("Premium Setup Honest Policy Copy") &&
            designQA.contains("VerifyPremiumSetupHonestPolicyCopyContract.swift"),
        "DESIGN_QA.md must record the Premium setup honest-policy-copy verifier."
    )

    print("Premium setup honest policy copy verified: paid setup sells shared website sync without claiming active blocking before runtime proof.")
} catch {
    let message = "Premium setup honest policy copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
