import Foundation

enum PremiumSyncPreparedProofCopyError: Error, CustomStringConvertible {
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
        throw PremiumSyncPreparedProofCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSyncPreparedProofCopyError.missingContract(message)
    }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let onboardingSyncContract = try source("Tools/Onboarding/VerifyOnboardingSyncHonestPolicyCopyContract.swift")
    let premiumHonestContract = try source("Tools/StoreKit/VerifyPremiumSetupHonestPolicyCopyContract.swift")

    try require(
            !paywall.contains("Apple account, realtime sync, and this device are ready.") &&
            !paywall.contains("before calling sync ready.") &&
            !paywall.contains("Your paid sync path is ready.") &&
            !paywall.contains("Your saved sites are ready on Mac and iPhone.") &&
            !paywall.contains("Ready on Mac and iPhone") &&
            !paywall.contains("return \"Mac and iPhone ready\"") &&
            !paywall.contains("paid Mac and iPhone blocklist is ready."),
        "Premium paywall must not call entitlement/device sync ready before paired policy and runtime proof."
    )

    try require(
            paywall.contains("Block sites on Mac and iPhone") &&
            paywall.contains("Add sites once. Start Focus on Mac or iPhone.") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            paywall.contains("Add sites once. Use them on Mac and iPhone.") &&
            paywall.contains("Text(\"Annual\")") &&
            paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            !paywall.contains("PaywallSyncValueStrip") &&
            !paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("PaywallValueStepList") &&
            !paywall.contains("Same sites on Mac and iPhone. Apps stay on each device") &&
            !paywall.contains("annualPlanValuePill(") &&
            paywall.contains("Add sites once.") &&
            paywall.contains("Next: sign in once.") &&
            paywall.contains("Text(isRetryingPremiumSetupSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")") &&
            paywall.contains("return \"Sites saved. Apps stay on \\(currentDeviceName).\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            paywall.contains("Choose apps for \\(currentDeviceName).") &&
            paywall.contains("Keep this help here if blocking does not finish.") &&
            paywall.contains("return \"Saved\"") &&
            paywall.contains("Signed-device check still needed for Screen Time, Safari, and Network Filter blocking."),
        "Premium paywall must sell a saved-list setup path without overclaiming completed blocking."
    )

    try require(
        !contentView.contains("before calling it ready.") &&
            !contentView.contains("before calling protection ready.") &&
            !contentView.contains("\"SYNC READY\"") &&
            !contentView.contains("before claiming cross-device protection is ready."),
        "iOS/macOS onboarding must not use ready language for paid sync before proof."
    )

    try require(
            contentView.contains("Saved sites") &&
            !contentView.contains("Text(\"One website list\")") &&
            !contentView.contains("Unlock Mac and iPhone") &&
            contentView.contains("See yearly plan") &&
            contentView.contains("Websites work without app picks.") &&
            contentView.contains("Saved sites do not need app picks.") &&
            contentView.contains("Turn on Safari") &&
            contentView.contains("Turn on Mac") &&
            contentView.contains("Turn on Accessibility") &&
            contentView.contains("title: \"Apps on Mac\"") &&
            contentView.contains("Start Focus") &&
            contentView.contains("Skip apps") &&
            contentView.contains("runtime-proof-test"),
        "iOS/macOS onboarding must sell one simple setup model while keeping runtime proof routed behind the final test."
    )

    try require(
        onboardingSyncContract.contains("Saved sites") &&
            onboardingSyncContract.contains("Onboarding Same-Sites Plain Language") &&
            onboardingSyncContract.contains("Onboarding Same-Sites Plain Language") &&
            premiumHonestContract.contains("saved-sites copy"),
        "Existing Premium/onboarding prepared-copy contracts must remain active beside this broader paid-sync proof guard."
    )

    try require(
        developmentStatus.contains("Premium Sync Prepared Proof Copy") &&
            developmentStatus.contains("VerifyPremiumSyncPreparedProofCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the premium sync prepared-proof-copy verifier."
    )

    try require(
        designQA.contains("Premium Sync Prepared Proof Copy") &&
            designQA.contains("VerifyPremiumSyncPreparedProofCopyContract.swift"),
        "DESIGN_QA.md must record the premium sync prepared-proof-copy pass."
    )

    try require(
        mobbinReferences.contains("Premium Sync Prepared Proof Copy") &&
            mobbinReferences.contains("Paid sync should sell the proof path, not call setup ready before proof."),
        "MOBBIN_REFERENCES.md must record the premium sync prepared-proof-copy references."
    )

    try require(
        physicalQA.contains("Premium sync prepared proof copy") &&
            physicalQA.contains("VerifyPremiumSyncPreparedProofCopyContract.swift"),
        "PHYSICAL_DEVICE_QA.md must record that this pass is source/copy proof, not real paid sync proof."
    )

    print("Premium sync prepared proof copy verified: paid sync surfaces sell a prepared proof path without calling setup ready.")
} catch {
    let message = "Premium sync prepared proof copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
