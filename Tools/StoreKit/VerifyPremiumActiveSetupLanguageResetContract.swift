import Foundation

enum PremiumActiveSetupLanguageResetError: Error, CustomStringConvertible {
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
        throw PremiumActiveSetupLanguageResetError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumActiveSetupLanguageResetError.violation(message)
    }
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
            paywall.contains("Text(isRetryingPremiumSetupSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")") &&
            paywall.contains("return \"Save on \\(currentDeviceName).\"") &&
            paywall.contains("return \"Add sites once.\"") &&
            paywall.contains("return \"Sites saved. Apps stay on \\(currentDeviceName).\"") &&
            paywall.contains("return \"Add sites\"") &&
            paywall.contains("return premiumProtectionReadyCount == premiumProtectionTotal ? \"Done\" : \"Choose apps\"") &&
            paywall.contains("return \"Choose apps for \\(currentDeviceName).\"") &&
            paywall.contains("Text(\"What's included\")") &&
            paywall.contains("Text(\"Help & Support\")") &&
            paywall.contains("premiumSetupHandoffActionLabel(\"Copy\"") &&
            paywall.contains("premiumSetupHandoffActionLabel(\"Share\"") &&
            paywall.contains("Text(\"Try again\")"),
        "Active Premium setup must use setup/action language, short support controls, and a friendly retry label."
    )

    try require(
            !paywall.contains("Text(isRetryingPremiumSetupSync ? \"Linking\" : \"Link this \\(currentDeviceName)\")") &&
            !paywall.contains("return \"Link this \\(currentDeviceName)\"") &&
            !paywall.contains("Link this \\(currentDeviceName) to your saved website list.") &&
            !paywall.contains("Set up this \\(currentDeviceName) with your saved website list.") &&
            !paywall.contains("return \"Connect your devices\"") &&
            !paywall.contains("return \"Pick local blockers, then test once.\"") &&
            !paywall.contains("return \"Mac and iPhone linked\"") &&
            !paywall.contains("return \"Mac and iPhone ready\"") &&
            !paywall.contains("Your saved sites are ready on Mac and iPhone.") &&
            !paywall.contains("return \"Keep the same saved sites on Mac and iPhone. Each device turns blocking on once.\"") &&
            !paywall.contains("return \"Same saved sites\"") &&
            !paywall.contains("return \"Websites are ready\"") &&
            !paywall.contains("Text(\"Details\")") &&
            !paywall.contains("premiumProtectionReadyCount == premiumProtectionTotal ? \"Ready\" : \"Set up\"") &&
            !paywall.contains(".accessibilityValue(isPurchasing ? \"Confirming purchase\" : \"Ready\")") &&
            !paywall.contains("premiumSetupHandoffActionLabel(\"Copy Report\"") &&
            !paywall.contains("premiumSetupHandoffActionLabel(\"Share Report\"") &&
            !paywall.contains("Text(\"Retry Sync\")"),
        "Active Premium setup must not regress to link-device or report-console wording."
    )

    try require(
        settings.contains("return \"Saved sites\"") &&
            settings.contains("return \"Save on \\(connectedDevicesCurrentDeviceNoun).\"") &&
            settings.contains("return openOtherDeviceSetupTitle") &&
            settings.contains("return \"Saved here. Open \\(connectedDevicesOtherDeviceLabel).\"") &&
            settings.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !settings.contains("Link this device") &&
            !settings.contains("Link this app") &&
            !settings.contains("Link your other device") &&
            !settings.contains("This device is linked") &&
            !settings.contains("return \"Mac and iPhone ready\"") &&
            !settings.contains("The same saved sites are active on Mac and iPhone.") &&
            !settings.contains("Set up this device with your Premium account.") &&
            !settings.contains("This device is ready."),
        "Settings paid Mac/iPhone setup must use saved/setup language instead of link-device or false-ready wording."
    )

    try require(
        mobbinReferences.contains("Premium Paid Path Opal Calm Simplification") &&
            mobbinReferences.contains("https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978") &&
            mobbinReferences.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
            mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
            mobbinReferences.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "Mobbin reference ledger must record the Opal and Calm paywall/subscription references for this language reset."
    )

    try require(
        designQA.contains("Premium Paid Path Opal Calm Simplification") &&
            designQA.contains("VerifyPremiumActiveSetupLanguageResetContract.swift") &&
            designQA.contains("Save on iPhone") &&
            designQA.contains("Saved sites on Mac and iPhone.") &&
            designQA.contains("scratch/qa/premium-no-one-site-20260626/iphone17-paywall-after.png"),
        "DESIGN_QA.md must record the active Premium setup language reset and verifier."
    )

    try require(
        developmentStatus.contains("Premium Paid Path Opal Calm Simplification") &&
            developmentStatus.contains("VerifyPremiumActiveSetupLanguageResetContract.swift") &&
            developmentStatus.contains("Save on iPhone") &&
            developmentStatus.contains("Saved sites on Mac and iPhone.") &&
            developmentStatus.contains("scratch/qa/premium-no-one-site-20260626/iphone17-paywall-after.png"),
        "DEVELOPMENT_STATUS.md must record the active Premium setup language reset and verifier."
    )

    try require(
        physicalQA.contains("Premium Paid Path Opal Calm Simplification") &&
            physicalQA.contains("source/contract proof") &&
            physicalQA.contains("Save on iPhone") &&
            physicalQA.contains("This pass does **not** prove StoreKit sandbox purchase"),
        "PHYSICAL_DEVICE_QA.md must keep this source/design pass separate from physical StoreKit and blocking proof."
    )

    print("Premium active setup language reset verified: paid setup uses Opal/Calm-style saved-sites language, keeps support controls short, and records proof boundaries.")
}

do {
    try run()
} catch {
    let message = "Premium active setup language reset verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
