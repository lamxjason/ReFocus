import Foundation

enum PremiumOneWebsiteListBuyerPathContractError: Error, CustomStringConvertible {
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
        throw PremiumOneWebsiteListBuyerPathContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumOneWebsiteListBuyerPathContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumOneWebsiteListBuyerPathContractError.violation(message)
    }
}

func countOccurrences(of needle: String, in haystack: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    try require(
        contentView.contains("title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"") &&
            countOccurrences(of: "subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"", in: contentView) >= 2 &&
            countOccurrences(of: "Text(\"Annual\")", in: contentView) >= 2 &&
            countOccurrences(of: "Text(premiumManager.isPremium ? \"Use one account.\" : \"$99/year. Sites on Mac and iPhone.\")", in: contentView) >= 2 &&
            contentView.contains("private var onboardingHeaderTitle: String") &&
            contentView.contains("Text(onboardingHeaderTitle)") &&
            contentView.contains("Text(\"Apps stay on each device.\")") &&
            contentView.contains("ReFocusSharedListObject(size: 82") &&
            contentView.contains("Text(premiumManager.isPremium ? \"Continue\" : \"See yearly plan\")"),
        "iOS and Mac onboarding paid steps must sell saved sites on Mac and iPhone with one primary action, dynamic step headers, and plain Opal/Calm-style annual value copy."
    )

    try require(
        !designSystem.contains("static let signalBlue") &&
            !designSystem.contains("static let signalCoral") &&
            !designSystem.contains("static let signalAqua") &&
            !designSystem.contains("static let signalLilac") &&
            brandIcon.contains("struct ReFocusSharedListObject") &&
            !brandIcon.contains("struct ReFocusSharedListGlyph") &&
            brandIcon.contains("struct ReFocusLinkMark") &&
            brandIcon.contains("deviceSymbol(\"iphone\")") &&
            brandIcon.contains("deviceSymbol(\"laptopcomputer\")") &&
            brandIcon.contains("symbolRenderingMode(.monochrome)"),
        "The paid buyer path must keep its restrained shared-list/device visual signature. Leftover unused signal aliases and ReFocusSharedListGlyph stay deleted."
    )

    try require(
            !contentView.contains("title: \"Use those sites on Mac and iPhone\"") &&
            !contentView.contains("Your saved sites can appear on Mac and iPhone. Apps stay on each device") &&
            !contentView.contains("Text(premiumManager.isPremium ? \"Sign in once on Mac and iPhone.\" : \"$99/year for Mac and iPhone.\")") &&
            !contentView.contains("eyebrow: \"Mac and iPhone\"") &&
            !contentView.contains("Apps are chosen separately.") &&
            !contentView.contains("Text(\"Only iPhone\")") &&
            !contentView.contains("secondaryAction(\"Only Mac\")") &&
            !contentView.contains("Text(\"Continue on iPhone\")") &&
            !contentView.contains("secondaryAction(\"Continue on Mac\")"),
        "Onboarding buyer path must not drift back to the older wordy sync/setup copy."
    )

    try require(
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            !paywall.contains("premiumBackgroundWash") &&
            paywall.contains("DesignSystem.Colors.background") &&
            paywall.contains("if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)") &&
            !paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98") &&
            paywall.contains("premiumPrimaryActionFill") &&
            paywall.contains("Text(\"Annual\")") &&
            !paywall.contains("annualPlanBadgeText") &&
            paywall.contains("Text(annualPlanSummaryText)") &&
            paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            !paywall.contains("PaywallSyncValueStrip") &&
            !paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("PaywallValueStepList") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            !paywall.contains("Same sites on Mac and iPhone. Apps stay on each device") &&
            !paywall.contains("annualPlanValuePill(") &&
            paywall.contains("return \"Billed by Apple.\"") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !paywall.contains("return \"Same saved sites on Mac and iPhone.\"") &&
            !paywall.contains("return \"Checkout stays in the App Store.\"") &&
            !paywall.contains("return \"Add your first site.\""),
        "Premium paywall must use the same saved-sites value model with a warmer visual stage in header, annual plan, fallback CTA, and post-purchase preview."
    )

    try require(
            !paywall.contains("return \"One website list for Mac and iPhone\"") &&
            !paywall.contains("return \"$99/year. One list on Mac and iPhone.\"") &&
            !paywall.contains("See $99/year plan") &&
            !paywall.contains("Sign in once. Your sites appear on Mac and iPhone.") &&
            !paywall.contains("Text(\"Check Apple Plan\")") &&
            !paywall.contains("Text(\"Load annual plan\")") &&
            !paywall.contains("annualPlanValuePill(\"Apps stay local\")") &&
            !paywall.contains("Text(\"Same saved sites on Mac and iPhone.\")") &&
            !paywall.contains("Set up this \\(currentDeviceName) next"),
        "Premium paywall must not restore the older repetitive or setup-heavy buyer language."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Current design reference rule: new wording and design-language passes use Opal and Calm only.") &&
                ledger.contains("Sync Sign-In Save On Mac iPhone") &&
                ledger.contains("VerifyPremiumOneWebsiteListBuyerPathContract.swift") &&
                ledger.contains("https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a") &&
                ledger.contains("https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"),
            "Development, design, Mobbin, and physical ledgers must record this buyer-path pass with current Opal/Calm references."
        )
    }

    try require(
        physicalQA.contains("does **not** prove StoreKit sandbox purchase") &&
            physicalQA.contains("real Screen Time shields") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must preserve the proof boundary for the buyer-path copy pass."
    )

    print("Premium one-website-list buyer path verified: onboarding and paywall sell one clear paid outcome, keep a branded shared-list visual signature, avoid setup-heavy sync copy, cite Mobbin references, and keep physical proof boundaries explicit.")
} catch {
    let message = "Premium one-website-list buyer path verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
