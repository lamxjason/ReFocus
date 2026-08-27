import Foundation

enum PremiumSyncIconographyParityError: Error, CustomStringConvertible {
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
        throw PremiumSyncIconographyParityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSyncIconographyParityError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func containsRawIconLiteral(_ text: String) -> Bool {
    let patterns = [
        #"systemImage:\s*""#,
        #"Image\s*\(\s*systemName:\s*""#,
        #"icon:\s*[^,\n]*"[A-Za-z0-9][A-Za-z0-9._-]*""#
    ]

    return patterns.contains { pattern in
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return false
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, range: range) != nil
    }
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(iconography, "enum Premium", "ReFocusIconography must expose a Premium namespace for paid conversion and sync activation actions.")

    for constant in [
        "dismiss",
        "deviceSync",
        "websitePolicyEmpty",
        "nativeBlocking",
        "setupProof",
        "purchaseVerified",
        "purchaseAvailable",
        "accountConnected",
        "accountNeeded",
        "syncRetry",
        "receiptCopy",
        "receiptShare",
        "billingSupport",
        "diagnostics",
        "localApps",
        "syncUploading",
        "syncProblem",
        "syncMatched",
        "safari",
        "networkFilter"
    ] {
        try requireContains(iconography, "static let \(constant)", "Premium iconography must name \(constant).")
    }

    try requireContains(iconography, "static let setupHandoff = \"doc.on.clipboard\"", "Premium setup handoff must use a copyable-handoff icon, not a completed-check icon.")
    try require(!iconography.contains("static let startSetup"), "Leftover unused Premium.startSetup stays deleted.")
    try require(!iconography.contains("static let iosDevice"), "Leftover unused Premium.iosDevice stays deleted.")
    try require(!iconography.contains("static let macDevice"), "Leftover unused Premium.macDevice stays deleted.")
    try require(!iconography.contains("static let catalogWarning"), "Leftover unused Premium.catalogWarning stays deleted.")
    try require(!iconography.contains("static let retry ="), "Leftover unused Premium.retry stays deleted.")
    try require(!iconography.contains("static let setupHandoff = \"checkmark.circle\""), "Premium setup handoff must not regress to a checkmark action icon.")

    try requireContains(paywall, "ReFocusIconography.Premium.", "Premium paywall must use the Premium icon vocabulary.")
    try requireContains(paywall, "private var premiumHeaderIdentityMark: some View", "Premium status should resolve through one shared identity mark.")
    try requireContains(paywall, "private var premiumSavedWebsiteSetupIcon: some View", "Premium setup target rows should own saved website favicons when the list exists.")
    try requireContains(paywall, "domains: savedWebsiteDomains", "Premium setup target rows must use saved website domains for real favicon identity.")
    try requireContains(paywall, "if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)", "Only active Premium status should use the shared website-list object.")
    try require(!paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98"), "Unpaid Premium must not show the abstract shared-list hero.")
    try require(!paywall.contains("domains: paywallWebsitePreviewDomains"), "Premium hero must not repeat starter or saved favicons in paid chrome.")
    try require(!paywall.contains("ReFocusBrandIcon(size: 40, style: .sync)"), "Premium paywall must not show the paired-device brand mark for a website-list subscription.")
    try requireContains(syncSignIn, "private var currentDeviceMarkKind: ReFocusLinkMark.Kind", "Sync sign-in must define literal current-device row marks.")
    try requireContains(syncSignIn, "private var otherDeviceMarkKind: ReFocusLinkMark.Kind", "Sync sign-in must define literal other-device row marks.")
    try requireContains(syncSignIn, "ReFocusLinkMark(size: 30, tone: .idle, kind: currentDeviceMarkKind)", "Sync sign-in recovery must use the current-device mark, not the compressed pair mark.")
    try requireContains(syncSignIn, "if syncSetupNeedsFinish { return currentDeviceMarkKind }", "Sync sign-in next step must use the current-device mark while setup is unfinished.")
    try require(!syncSignIn.contains("ReFocusLinkMark(size: 30, tone: .idle, kind: .devices)"), "Sync sign-in compact recovery rows must not use the compressed Mac+iPhone pair glyph.")
    try requireContains(syncSignIn, "Text(isRetryingSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")", "Sync sign-in primary action should stay text-only and use concrete Mac/iPhone recovery copy.")
    try require(!syncSignIn.contains("Set Up \\(currentDeviceName)"), "Sync sign-in must use sentence-case setup copy.")
    try require(!syncSignIn.contains("Text(isRetryingSync ? \"Linking\" : \"Link \\(currentDeviceName)\")"), "Sync sign-in must not regress to the old link-device CTA wording.")

    for (name, text) in [
        ("Premium paywall", paywall),
        ("Sync sign-in", syncSignIn)
    ] {
        try require(
            !containsRawIconLiteral(text),
            "\(name) must not use raw quoted SF Symbols for paid conversion or sync activation actions."
        )
    }

    try requireContains(developmentStatus, "Premium Sync Iconography Parity", "DEVELOPMENT_STATUS.md must record premium sync iconography parity.")
    try requireContains(developmentStatus, "VerifyPremiumSyncIconographyParityContract.swift", "DEVELOPMENT_STATUS.md must mention the premium sync iconography verifier.")
    try requireContains(designQA, "Premium Sync Iconography Parity", "DESIGN_QA.md must record premium sync iconography parity.")
    try requireContains(designQA, "Premium Paywall Opal Calm Hero Simplification", "DESIGN_QA.md must record the Opal/Calm paywall simplification.")
    try requireContains(designQA, "VerifyPremiumSyncIconographyParityContract.swift", "DESIGN_QA.md must mention the premium sync iconography verifier.")
    try requireContains(mobbinReferences, "Premium Paywall Opal Calm Hero Simplification", "MOBBIN_REFERENCES.md must record the Opal/Calm premium sync reference pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810", "Mobbin references must cite the inspected Opal subscription reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/d29cda7f-2539-42e7-b7da-a35636e42e19", "Mobbin references must cite the inspected Calm subscription reference.")
    try requireContains(physicalQA, "Premium sync iconography parity", "PHYSICAL_DEVICE_QA.md must record source/design scope for premium sync iconography parity.")
    try requireContains(physicalQA, "Premium Paywall Opal Calm Hero Simplification", "PHYSICAL_DEVICE_QA.md must record that this paywall pass is source/design proof only.")

    print("Premium sync iconography parity verified: paid conversion and sync activation share a named action vocabulary with Mobbin-ledgered proof boundaries.")
} catch {
    let message = "Premium sync iconography parity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
