import Foundation

enum BlockTogetherPaidPathPlainLanguageContractError: Error, CustomStringConvertible {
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
        throw BlockTogetherPaidPathPlainLanguageContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockTogetherPaidPathPlainLanguageContractError.missingContract(message)
    }
}

func run() throws {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
            blocksOverview.contains("return \"Choose what Focus blocks.\"") &&
            blocksOverview.contains("NavigationLink {\n                            WebsiteListView()") &&
            blocksOverview.contains("title: \"Sites\"") &&
            blocksOverview.contains("title: \"iPhone apps\"") &&
            blocksOverview.contains("private var shouldShowBlocksSyncCard: Bool") &&
            blocksOverview.contains("guard premiumManager.isPremium else { return false }") &&
            blocksOverview.contains("if shouldShowBlocksSyncCard {\n                        syncCard") &&
            blocksOverview.contains("return \"Choose apps for Focus.\"") &&
            blocksOverview.contains("return \"Add sites for Focus.\"") &&
            !blocksOverview.contains("return \"Add sites once.\"") &&
            blocksOverview.contains("return \"Saved sites on Mac and iPhone.\"") &&
            blocksOverview.contains("return \"Saved on Mac and iPhone.\"") &&
            blocksOverview.contains("if !premiumManager.isPremium { return \"Plan\" }") &&
            blocksOverview.contains("if websitePolicyProofIsReady { return \"Mac and iPhone\" }") &&
            blocksOverview.contains("private var openPairedDeviceTitle: String") &&
            blocksOverview.contains("\"Open \\(pairedDeviceName)\"") &&
            blocksOverview.contains("private var pairedDeviceName: String") &&
            blocksOverview.contains("return \"Mac\"") &&
            blocksOverview.contains("return \"iPhone\"") &&
            !blocksOverview.contains("return \"Open other device\"") &&
            blocksOverview.contains("Text(deviceRegistry.hasRecentWebsitePolicyMismatch ? \"Update\" : \"Retry\")") &&
            blocksOverview.contains("return \"Mac and iPhone\"") &&
            blocksOverview.contains("return \"Yearly plan for Mac and iPhone.\"") &&
            !blocksOverview.contains("return \"Apps are local. Websites can be shared.\"") &&
            !blocksOverview.contains("return \"Blocks ready\"") &&
            !blocksOverview.contains("return \"Sync needs attention\"") &&
            !blocksOverview.contains("return \"This device is ready\"") &&
            !blocksOverview.contains("return \"Other device is stale\""),
        "Blocks overview must open with simple Sites/iPhone app choices and hide the duplicate unpaid sync card."
    )

    try require(
            syncSignIn.contains("return \"Open \\(otherDeviceName)\"") &&
            syncSignIn.contains("return \"Start Focus\"") &&
            syncSignIn.contains("private var savedWebsiteSetupCompleteText: String") &&
            syncSignIn.contains("? savedWebsiteSetupCompleteText") &&
            !syncSignIn.contains("sharedBlockingGuideSection") &&
            !syncSignIn.contains("Text(\"One website list\")") &&
            !syncSignIn.contains("Text(\"Add distracting sites once. Block them on Mac and iPhone.\")") &&
            syncSignIn.contains("Text(\"See yearly plan\")") &&
            !syncSignIn.contains("Text(\"Next step\")") &&
            syncSignIn.contains("return \"Save on \\(currentDeviceName)\"") &&
            syncSignIn.contains("Text(isRetryingSync ? \"Adding\" : syncNextStepActionTitle)") &&
            syncSignIn.contains("return \"Add sites\"") &&
            !syncSignIn.contains("Set Up \\(currentDeviceName)") &&
            !syncSignIn.contains("Setup did not finish.") &&
            !syncSignIn.contains("Text(\"Finish this \\(currentDeviceName)\")") &&
            !syncSignIn.contains("Text(isRetryingSync ? \"Setting up\" : \"Finish setup\")") &&
            !syncSignIn.contains("Text(\"Link this \\(currentDeviceName)\")") &&
            !syncSignIn.contains("return \"Ready on Mac and iPhone\"") &&
            !syncSignIn.contains("Text(\"Signed in\")") &&
            !syncSignIn.contains("Text(\"Link Mac and iPhone\")") &&
            !syncSignIn.contains("Text(\"Same sites on both\")") &&
            !syncSignIn.contains("Text(\"Apps are chosen on each device.\")") &&
            !syncSignIn.contains("Text(\"DO THIS NOW\")") &&
            !syncSignIn.contains("APPLE SIGN-IN WORKED"),
        "Sync sign-in must use friendly next-step language instead of readiness/cockpit labels."
    )

    try require(
            paywall.contains("return \"Plan is on\"") &&
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("return \"Billed by Apple.\"") &&
            paywall.contains("Text(premiumHeaderSubtitle)") &&
            paywall.contains("Text(\"App Store\")") &&
            paywall.contains("premiumPurchaseNextStepPreviewText") &&
            paywall.contains("Text(\"Annual\")") &&
            paywall.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
            paywall.contains("private var purchaseButtonTitle: String") &&
            paywall.contains("\"Subscribe\"") &&
            !paywall.contains("return \"Start annual\"") &&
            !paywall.contains("return \"Start monthly\"") &&
            paywall.contains("Text(\"$99/year\")") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("Mac and iPhone") &&
            paywall.contains("Apps stay on each device.") &&
            paywall.contains("return \"Sites saved.\"") &&
            !paywall.contains("return \"Block sites on both devices\"") &&
            !paywall.contains("return \"Add sites once. Both devices can use them.\"") &&
            !paywall.contains("return \"Sites saved on both devices.\"") &&
            !paywall.contains("Same saved sites on Mac and iPhone") &&
            !paywall.contains("Add the sites you keep opening.") &&
            !paywall.contains("Checkout stays in the App Store.") &&
            !paywall.contains("Block distracting sites on Mac and iPhone") &&
            !paywall.contains("Add distracting sites once. Block them on Mac and iPhone.") &&
            !paywall.contains("Block every distracting site you add.") &&
            !paywall.contains("$99/year. Add sites once.") &&
            !paywall.contains("$99/year for your saved sites.") &&
            !paywall.contains("One website list.") &&
            !paywall.contains("Same sites on Mac and iPhone. Pick locally") &&
            !paywall.contains("Text(\"Next step\")") &&
            !paywall.contains("Text(\"How it works\")") &&
            !paywall.contains("Text(\"Choose a plan\")") &&
            !paywall.contains("Each device blocks from the same list.") &&
            !paywall.contains("Keep the same saved sites on Mac and iPhone. Each device turns blocking on once.") &&
            !paywall.contains("Text(\"$99/year. Add distracting sites once. Use the same list on Mac and iPhone.\")") &&
            !paywall.contains("Your saved sites are ready on Mac and iPhone.") &&
            !paywall.contains("return \"Mac and iPhone ready\"") &&
            !paywall.contains("Text(isPurchasing ? \"Confirming\" : \"Get Premium\")") &&
            !paywall.contains("Text(isShowingPaidSetupPreview ? \"Hide\" : \"Show\")"),
        "Premium paywall must sell one plain outcome, with only one short setup proof visible by default."
    )

    try require(
        references.contains("Block Together Paid Path Plain Language") &&
            references.contains("Paid Handoff Simplicity") &&
            references.contains("Paid Path Guard Refresh") &&
            references.contains("Sync Sign-In First Viewport Simplification") &&
            references.contains("Premium Paywall Current Value Reconciliation") &&
            references.contains("https://mobbin.com/flows/6e9b4d66-ac85-4659-831b-518b7e3a55e7") &&
            references.contains("https://mobbin.com/flows/91394aa7-8b77-461f-b95a-ad3f177e98f3") &&
            references.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
            references.contains("https://mobbin.com/screens/e51aa830-b8ac-4e53-8638-3ca2688b771e"),
        "Mobbin reference ledger must record Opal subscription/onboarding references for the paid path plain-language pass."
    )

    try require(
            developmentStatus.contains("Block Together Paid Path Plain Language") &&
            developmentStatus.contains("Paid Handoff Simplicity") &&
            developmentStatus.contains("Paid Path Guard Refresh") &&
            developmentStatus.contains("Sync Sign-In First Viewport Simplification") &&
            developmentStatus.contains("Premium Paywall Current Value Reconciliation") &&
            developmentStatus.contains("VerifyBlockTogetherPaidPathPlainLanguageContract.swift"),
        "Development status must record the paid path plain-language verifier."
    )

    try require(
            (designQA.contains("Block Together Paid Path Plain Language") || designQA.contains("Block Together paid path plain language")) &&
            designQA.contains("Paid Handoff Simplicity") &&
            designQA.contains("Paid Path Guard Refresh") &&
            designQA.contains("Premium Paywall Current Value Reconciliation") &&
            designQA.contains("VerifyBlockTogetherPaidPathPlainLanguageContract.swift"),
        "Design QA must record the paid path plain-language pass."
    )

    print("Block Together paid path plain language verified: paywall, sign-in, and Blocks setup stay action-led and avoid technical sync/proof jargon.")
}

do {
    try run()
} catch {
    let message = "Block Together paid path plain language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
