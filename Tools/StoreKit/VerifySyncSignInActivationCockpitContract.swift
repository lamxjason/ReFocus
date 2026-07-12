import Foundation

enum SyncSignInActivationCockpitContractError: Error, CustomStringConvertible {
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
        throw SyncSignInActivationCockpitContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInActivationCockpitContractError.missingContract(message)
    }
}

func run() throws {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        syncSignIn.contains("@StateObject private var syncCoordinator = SyncCoordinator.shared") &&
            syncSignIn.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared") &&
            syncSignIn.contains("@StateObject private var websiteSyncManager = WebsiteSyncManager.shared"),
        "Sync sign-in sheet must observe sync, device registry, and website policy state so account activation is inspectable before Apple auth."
    )

    try require(
        syncSignIn.contains("return \"Saved sites\"") &&
            syncSignIn.contains("return \"Sign in once\"") &&
            syncSignIn.contains("return \"Saved sites\"") &&
            syncSignIn.contains("return \"Add sites\"") &&
            !syncSignIn.contains("sharedBlockingGuideSection") &&
            !syncSignIn.contains("ReFocusLinkMark(size: 34, tone: .idle)") &&
            !syncSignIn.contains("Text(\"One website list\")") &&
            !syncSignIn.contains("Add a site once. Use it on Mac and iPhone.") &&
            !syncSignIn.contains("Add once. Use on Mac and iPhone.") &&
            syncSignIn.contains("Text(\"Yearly plan\")") &&
            syncSignIn.contains("Text(\"See yearly plan\")") &&
            syncSignIn.contains("private var currentDeviceName: String") &&
            !syncSignIn.contains("Block the same saved sites on Mac and iPhone.") &&
            !syncSignIn.contains("Text(\"Same sites on both\")") &&
            !syncSignIn.contains("Text(\"Both\")") &&
            !syncSignIn.contains("Open ReFocus with the same Apple account.") &&
            !syncSignIn.contains("Apps are chosen on each device.") &&
            !syncSignIn.contains("Sign in to sync") &&
            !syncSignIn.contains("Websites are ready") &&
            !syncSignIn.contains("Text(\"Next step\")") &&
            !syncSignIn.contains("ReFocusBrandIcon(size: 52, style: .sync)") &&
            !syncSignIn.contains("syncGuideDeviceChip") &&
            !syncSignIn.contains("private func syncGuideRow"),
        "Sync sign-in sheet must keep the Mac/iPhone value in the yearly-plan row, then show one current action instead of a duplicate value card or numbered tutorial."
    )

    try require(
        !syncSignIn.contains("Activate Mac and iPhone Sync") &&
            !syncSignIn.contains("SYNC ACTIVATION") &&
            !syncSignIn.contains("Data boundary") &&
            !syncSignIn.contains("FIRST SYNC NEEDS RETRY") &&
            !syncSignIn.contains("Continue to Diagnostics") &&
            !syncSignIn.contains("activationChecklistSection") &&
            !syncSignIn.contains("SETUP CHECK") &&
            !syncSignIn.contains("What syncs"),
        "Sync sign-in must not regress to technical setup-check or activation-cockpit language."
    )

    try require(
            syncSignIn.contains("$99/year. Add sites once.") &&
            syncSignIn.contains("Text(\"$99/year. Sites on Mac and iPhone.\")") &&
            !syncSignIn.contains("Text(\"$99/year. Mac and iPhone.\")") &&
            !syncSignIn.contains("Text(\"Start Focus\")") &&
            syncSignIn.contains("Included in yearly plan.") &&
            syncSignIn.contains("Save on \\(currentDeviceName)") &&
            syncSignIn.contains("Saved here.") &&
            syncSignIn.contains("Add sites once.") &&
            !syncSignIn.contains("Add sites for Mac and iPhone.") &&
            syncSignIn.contains("Open ReFocus on \\(otherDeviceName).") &&
            !syncSignIn.contains("Ready") &&
            !syncSignIn.contains("Same saved sites on Mac and iPhone.") &&
            !syncSignIn.contains("Sign in here. Then open ReFocus") &&
            !syncSignIn.contains("load the same sites") &&
            syncSignIn.contains("savedWebsiteSetupCompleteText"),
        "Sync sign-in next-action copy must keep the paid device value to one yearly-plan line and use plain setup actions everywhere else."
    )

    try require(
            syncSignIn.contains("private var currentDeviceMarkKind: ReFocusLinkMark.Kind") &&
            syncSignIn.contains("private var otherDeviceMarkKind: ReFocusLinkMark.Kind") &&
            syncSignIn.contains("ReFocusLinkMark(size: 30, tone: .idle, kind: currentDeviceMarkKind)") &&
            syncSignIn.contains("if syncSetupNeedsFinish { return currentDeviceMarkKind }") &&
            !syncSignIn.contains("ReFocusLinkMark(size: 30, tone: .idle, kind: .devices)") &&
            syncSignIn.contains("Text(currentDeviceName)") &&
            syncSignIn.contains("Text(syncRecoverySubtitle)") &&
            syncSignIn.contains("private var syncRecoverySubtitle: String") &&
            syncSignIn.contains("Text(isRetryingSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")") &&
            !syncSignIn.contains("This \\(currentDeviceName) still needs setup.") &&
            !syncSignIn.contains("Setup did not finish.") &&
            syncSignIn.contains("Help") &&
            !syncSignIn.contains("Signed in") &&
            !syncSignIn.contains("Try again, or open Help.") &&
            !syncSignIn.contains("If it fails again, open Help.") &&
            !syncSignIn.contains("Text(\"Link this \\(currentDeviceName)\")") &&
            !syncSignIn.contains("Set Up \\(currentDeviceName)") &&
            !syncSignIn.contains("link this device") &&
            !syncSignIn.contains("One more tap links this device.") &&
            !syncSignIn.contains("This device will use the same saved websites.") &&
            !syncSignIn.contains("syncRecoveryChecklist") &&
            !syncSignIn.contains("savedWebsiteCountText") &&
            !syncSignIn.contains("strokeBorder(DesignSystem.Colors.positive") &&
            !syncSignIn.contains("strokeBorder(DesignSystem.Colors.warning.opacity(0.35), lineWidth: 1)"),
        "Account-connected recovery must preserve identity success while using setup language and neutral styling instead of sync diagnostics or warning chrome."
    )

    try require(
        references.contains("Sync Sign-In Mac/iPhone Copy") &&
            references.contains("Sync Sign-In Shared Blocking Simplification") &&
            references.contains("Sync Sign-In First Viewport Simplification") &&
            references.contains("Paid Handoff Simplicity") &&
            references.contains("Sync Sign-In Opal Calm No Count Paid Path") &&
            references.contains("https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a") &&
            references.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "Mobbin reference ledger must record the Opal and Calm references for shared blocking setup."
    )

    try require(
        developmentStatus.contains("Sync Sign-In Mac/iPhone Copy") &&
            developmentStatus.contains("Sync Sign-In Shared Blocking Simplification") &&
            developmentStatus.contains("Sync Sign-In First Viewport Simplification") &&
            developmentStatus.contains("Paid Handoff Simplicity") &&
            developmentStatus.contains("Sync Sign-In Sparse Yearly Plan") &&
            developmentStatus.contains("VerifySyncSignInSparseYearlyPlanContract.swift") &&
            developmentStatus.contains("VerifySyncSignInActivationCockpitContract.swift"),
        "DEVELOPMENT_STATUS.md must record the sync sign-in simplification work and verifier."
    )

    try require(
        designQA.contains("Sync Sign-In Mac/iPhone Copy") &&
            designQA.contains("Sync Sign-In Shared Blocking Simplification") &&
            designQA.contains("Sync Sign-In First Viewport Simplification") &&
            designQA.contains("Paid Handoff Simplicity") &&
            designQA.contains("Sync Sign-In Sparse Yearly Plan") &&
            designQA.contains("VerifySyncSignInSparseYearlyPlanContract.swift") &&
            designQA.contains("VerifySyncSignInActivationCockpitContract.swift"),
        "DESIGN_QA.md must record the sync sign-in simplification verifier."
    )

    print("Sync sign-in shared blocking verified: Apple sign-in uses one friendly Mac/iPhone next action.")
}

do {
    try run()
} catch {
    let message = "Sync sign-in simple activation verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
