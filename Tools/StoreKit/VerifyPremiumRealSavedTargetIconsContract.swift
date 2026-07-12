import Foundation

enum PremiumRealSavedTargetIconsContractError: Error, CustomStringConvertible {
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
        throw PremiumRealSavedTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumRealSavedTargetIconsContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumRealSavedTargetIconsContractError.violation(message)
    }
}

func countOccurrences(of needle: String, in haystack: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumRealSavedTargetIconsContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw PremiumRealSavedTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let headerIdentity = try section(
        paywall,
        from: "private var premiumHeaderIdentityMark: some View",
        to: "private var premiumHeaderTitle"
    )
    let setupLeadingMark = try section(
        paywall,
        from: "private var premiumSetupLeadingMark: some View",
        to: "private var premiumSetupDetailsDisclosure"
    )
    let savedWebsiteSetupIcon = try section(
        paywall,
        from: "private var premiumSavedWebsiteSetupIcon: some View",
        to: "#if os(iOS)"
    )
    let screenshotPaths = [
        "scratch/qa/premium-real-saved-site-icons-20260620/iphone17-paywall-real-site-icons-final.png",
        "scratch/qa/premium-real-saved-site-icons-20260620/iphone17-sync-signin-real-site-icons-final.png"
    ]

    for path in screenshotPaths {
        try requireFile(path)
    }

    try require(
        favicon.contains("struct WebsiteFaviconStack") &&
            favicon.contains("let domains: [String]") &&
            favicon.contains("WebsiteFavicon(domain: domain, size: size, style: style)") &&
            favicon.contains("Text(\"+\\(extraCount)\")") &&
            favicon.contains("struct MacAppIcon") &&
            favicon.contains("NSImage(data: iconData)") &&
            favicon.contains("Image(nsImage: resolvedIcon)"),
        "WebsiteFaviconStack and MacAppIcon must exist so saved website targets and selected Mac apps can render as real identity previews with overflow."
    )

    try require(
        paywall.contains("private var savedWebsiteDomains: [String]") &&
            paywall.contains("private var premiumHeaderIdentityMark: some View") &&
            paywall.contains("premiumHeaderIdentityMark") &&
            paywall.contains("domains: savedWebsiteDomains") &&
            countOccurrences(of: "WebsiteFaviconStack(", in: paywall) >= 1 &&
            !paywall.contains("paywallWebsitePreviewDomains") &&
            !paywall.contains("paywallExampleWebsiteDomains") &&
            !paywall.contains("previewWebsiteDomains:"),
        "Premium paywall must pass saved website domains into setup target rows without repeating icons in the hero or annual/product rows."
    )

    try require(
        headerIdentity.contains("if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)") &&
            !headerIdentity.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98") &&
            !headerIdentity.contains("WebsiteFaviconStack(") &&
            !setupLeadingMark.contains("WebsiteFaviconStack("),
        "Premium active header may use one shared-list mark; unpaid/header setup chrome must not repeat saved-site favicons as decoration."
    )

    try require(
        paywall.contains("private var premiumSavedWebsiteSetupIcon: some View") &&
            paywall.contains("private var premiumLocalAppSetupIcon: some View") &&
            savedWebsiteSetupIcon.contains("if savedWebsiteDomains.isEmpty") &&
            savedWebsiteSetupIcon.contains("premiumSetupSymbolIcon(ReFocusIconography.Premium.websitePolicyEmpty") &&
            savedWebsiteSetupIcon.contains("WebsiteFaviconStack(") &&
            savedWebsiteSetupIcon.contains("domains: savedWebsiteDomains") &&
            paywall.contains("ReFocusScreenTimeTargetIcon(") &&
            paywall.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            !paywall.contains("ScreenTimeTargetIconStack(") &&
            paywall.contains("MacAppIcon(app: app, size: 26"),
        "Premium setup target rows must use saved-site favicons when domains exist, one native selected iPhone app/category icon on iOS, and real Mac app icons before generic setup icons."
    )

    try require(
        !paywall.contains("icon: websiteSyncManager.blockedWebsites.isEmpty ? ReFocusIconography.Premium.websitePolicyEmpty : ReFocusIconography.Premium.websitePolicy"),
        "Premium website setup rows must not regress to a generic globe when saved domains exist."
    )

    try require(
        syncSignIn.contains("private var savedWebsiteDomains: [String]") &&
            syncSignIn.contains("savedWebsiteDomains: savedWebsiteDomains") &&
            syncSignIn.contains("WebsiteFaviconStack(") &&
            syncSignIn.contains("ReFocusLinkMark(size: 28, tone: tone, kind: kind)"),
        "Sync sign-in saved-sites snapshot must show real favicons when domains exist and keep the generic mark only as fallback."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Real Saved Target Icons") &&
                ledger.contains("Native Screen Time App Icon Treatment") &&
                ledger.contains("ReFocusScreenTimeTargetIcon") &&
                ledger.contains("iphone17-paywall-real-site-icons-final.png") &&
                ledger.contains("iphone17-sync-signin-real-site-icons-final.png") &&
                ledger.contains("https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9") &&
                ledger.contains("https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d") &&
                ledger.contains("https://mobbin.com/screens/4aaa3151-44d3-48ad-a506-2a493cdced98") &&
                ledger.contains("https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf"),
            "Development, design, Mobbin, and physical ledgers must record the real-target-icon pass with screenshots and Mobbin references."
        )
    }

    try require(
        physicalQA.contains("does **not** prove real selected iPhone app icons") &&
            physicalQA.contains("signed physical iPhone app selection") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep the simulator/source proof boundary explicit for selected app icons and blocking."
    )

    print("Premium real saved target icons verified: paid/sync setup shows saved-site favicons, one native selected iPhone app/category icon, and Mac app identity before generic fallbacks.")
} catch {
    let message = "Premium real saved target icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
