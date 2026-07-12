import Foundation

enum BlockingObjectIconPriorityContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/blocking-object-icon-priority-20260620/iphone17-blocks-target-icons-summary-after.png"
let websiteRowScreenshotPath = "scratch/qa/website-empty-premium-favicon-20260622/mac-websites-empty-premium-favicon.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlockingObjectIconPriorityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockingObjectIconPriorityContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlockingObjectIconPriorityContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw BlockingObjectIconPriorityContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw BlockingObjectIconPriorityContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let websiteFavicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let appSelectionRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let premiumPaywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let header = try section(
        blocksOverview,
        from: "private var protectionHeaderCard: some View",
        to: "private var hasProtectionTargets: Bool"
    )
    let focusSetupWebsiteRow = try section(
        focusSession,
        from: "private var focusSetupWebsiteListRow: some View",
        to: "private var focusSetupWebsiteListDetail: String"
    )
    let statsBlockedSites = try section(
        statsView,
        from: "Text(\"Blocked sites\")",
        to: "if session.blockedWebsites.count > 6"
    )
    let focusModesScreenTimeStack = try section(
        focusModes,
        from: "private var screenTimeTargetStack: some View",
        to: "#endif"
    )

    try requireFile(screenshotPath)
    try requireFile(websiteRowScreenshotPath)

    try require(
        header.contains("Text(protectionHeaderTitle)") &&
            header.contains("Text(protectionHeaderSubtitle)") &&
            !header.contains("selectionSummaryChip(") &&
            !header.contains("ReFocusTargetSummaryMark(") &&
            !header.contains("ScreenTimeTargetIconStack(") &&
            !header.contains("WebsiteFaviconStack(") &&
            !header.contains("Label(text, systemImage:"),
        "Blocks header summary must stay text-led instead of repeating app/site icon stacks or generic badges."
    )

    try require(
        blocksOverview.contains("#if os(macOS)") &&
            blocksOverview.contains("@StateObject private var macAppBlocker = MacAppBlocker.shared") &&
            blocksOverview.contains("ReFocusScreenTimeTargetIcon(") &&
            blocksOverview.contains("ReFocusTargetMark(kind: .apps") &&
            !blocksOverview.contains("private var macSelectionSummaryIconStack: some View") &&
            !blocksOverview.contains("MacAppIconStack("),
        "Blocks overview must avoid repeated app-icon stacks while using one native Screen Time icon for selected iPhone blockers and a plain fallback app mark when empty."
    )

    try require(
        websiteFavicon.contains("struct MacAppIcon: View") &&
            websiteFavicon.contains("let app: BlockedMacApp") &&
            websiteFavicon.contains("NSImage(data: iconData)") &&
            websiteFavicon.contains("NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleId)") &&
            websiteFavicon.contains("NSWorkspace.shared.runningApplications.first") &&
            websiteFavicon.contains("struct MacAppIconStack: View") &&
            websiteFavicon.contains("struct MacAppInitialTile: View") &&
            websiteFavicon.contains("Text(initials.isEmpty ? \"?\" : initials)") &&
            websiteFavicon.contains("MacAppIcon(app: app") &&
            !websiteFavicon.contains("Image(systemName: \"app.fill\")"),
        "Mac app identity must resolve stored icons, installed app bundle icons, and running app icons before falling back to an app-specific initials tile."
    )

    try require(
        websiteFavicon.contains("private struct WebsiteBrandFallbackIcon: View") &&
            websiteFavicon.contains("private struct WebsiteBrandFallback") &&
            websiteFavicon.contains("WebsiteBrandFallback.matching(domain: domain)") &&
            websiteFavicon.contains("case .failure, .empty:") &&
            websiteFavicon.contains("WebsiteBrandFallbackIcon(domain: domain, size: size, style: style)") &&
            websiteFavicon.contains("hosts: [\"tinder.com\"]") &&
            websiteFavicon.contains("mark: .symbol(\"flame.fill\")") &&
            websiteFavicon.contains("hosts: [\"bumble.com\", \"bumble.app\"]") &&
            websiteFavicon.contains("hosts: [\"hinge.co\", \"hinge.com\"]") &&
            websiteFavicon.contains("hosts: [\"snapchat.com\"]") &&
            websiteFavicon.contains("hosts: [\"youtube.com\", \"youtu.be\"]") &&
            websiteFavicon.contains("hosts: [\"instagram.com\", \"threads.net\"]") &&
            websiteFavicon.contains("hosts: [\"reddit.com\"]") &&
            websiteFavicon.contains("hosts: [\"discord.com\", \"discord.gg\"]") &&
            websiteFavicon.contains("hosts: [\"twitch.tv\"]") &&
            websiteFavicon.contains("hosts: [\"whatsapp.com\"]") &&
            websiteFavicon.contains("hosts: [\"telegram.org\", \"t.me\"]") &&
            websiteFavicon.contains("host == knownHost || host.hasSuffix(\".\\(knownHost)\")"),
        "Website favicon first paint must use domain-specific brand fallbacks for common blocked sites before falling back to the generic website glyph."
    )

    try require(
        macApps.contains("MacAppIcon(\n                app: app,\n                size: 40") &&
            macApps.contains("private var appIdentityArtwork: some View") &&
            macApps.contains("Image(nsImage: icon)") &&
            !macApps.contains("background(Color.white.opacity") &&
            macApps.contains("MacAppInitialTile(\n                name: app.name") &&
            macFocus.contains("private var macHeroBlockIcon: some View") &&
            macFocus.contains("private var macMetricBlockIcon: some View") &&
            macFocus.contains("activeBlockListWebsiteDomains") &&
            macFocus.contains("MacAppIconStack(") &&
            macFocus.contains("apps: appBlocker.blockedApps") &&
            macFocus.contains("MacAppIcon(app: app, size: 32") &&
            premiumPaywall.contains("MacAppIcon(app: app, size: 26"),
        "Saved Mac app rows, picker rows, focus hero/metrics, and premium setup must share real Mac app icons before the app-specific fallback tile."
    )

    try require(
            appSelectionRail.contains(".labelStyle(.iconOnly)") &&
            appSelectionRail.contains(".labelStyle(.titleOnly)") &&
            appSelectionRail.contains("Text(\"Selected blockers\")") &&
            !appSelectionRail.contains("Text(\"Selected apps\")") &&
            appSelectionRail.contains("Text(\"Clear all\")") &&
            appSelectionRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
            appSelectionRail.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
            !appSelectionRail.contains("Label(\"Remove\", systemImage: ReFocusIconography.AppSelection.removeTarget)") &&
            !appSelectionRail.contains("ReFocusTargetSummaryMark(") &&
            !appSelectionRail.contains("ScreenTimeTargetIconStack(") &&
            focusModesScreenTimeStack.contains("ReFocusScreenTimeTargetIcon(") &&
            focusModesScreenTimeStack.contains("showsCountBadge: screenTimeTargetCount > 1") &&
            !focusModesScreenTimeStack.contains("HStack(spacing: -") &&
            !focusModesScreenTimeStack.contains("strokeBorder") &&
            !focusModesScreenTimeStack.contains("Color.white.opacity") &&
            blocksOverview.contains("private var appsSetupLeadingIcon: some View") &&
            blocksOverview.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            premiumPaywall.contains("ReFocusScreenTimeTargetIcon(") &&
            premiumPaywall.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            focusSession.contains("ReFocusScreenTimeTargetIcon(") &&
            focusSession.contains("selectedScreenTimeTargetIcon(size: 42)"),
        "iOS selected Screen Time token rows and selected entry points must use native token labels while summary surfaces avoid repeated or bordered app-icon stacks."
    )

    try require(
        !blocksOverview.contains("private func selectionSummaryChip(text: String)") &&
            !blocksOverview.contains("selectionSummaryChip("),
        "Summary chips must stay removed so the row, not header metadata, carries object identity."
    )

    try require(
        focusSetupWebsiteRow.contains("if activeSessionWebsiteDomains.isEmpty") &&
            focusSetupWebsiteRow.contains("ReFocusTargetMark(kind: .websites") &&
            focusSetupWebsiteRow.contains("WebsiteFavicon(domain: domain, size: 30, style: .bare)") &&
            focusSetupWebsiteRow.contains("focusPreviewOverflowBadge(") &&
            focusSetupWebsiteRow.range(of: "WebsiteFavicon(domain: domain")!.lowerBound < focusSetupWebsiteRow.range(of: "Text(\"Websites\")")!.lowerBound,
        "Focus setup must use clean saved-site favicons before the Websites row text once sites exist."
    )

    try require(
        statsBlockedSites.contains("WebsiteFavicon(domain: domain, size: 18, style: .compact)") &&
            statsBlockedSites.contains("Text(domain)") &&
            statsBlockedSites.range(of: "WebsiteFavicon(domain: domain")!.lowerBound < statsBlockedSites.range(of: "Text(domain)")!.lowerBound,
        "Session history blocked-site chips must render each saved site with its favicon before the domain text."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Blocking Object Icon Priority") &&
                ledger.contains("Native Screen Time App Icon Treatment") &&
                ledger.contains("VerifyBlockingObjectIconPriorityContract.swift") &&
                ledger.contains("ReFocusScreenTimeTargetIcon") &&
                ledger.contains("https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1") &&
                ledger.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
                ledger.contains("Mac app icon fallback") &&
                ledger.contains("Blocking Target Identity Fallback") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("app-specific initials tile"),
            "All ledgers must record the blocking object icon priority pass with screenshot evidence and Mobbin references."
        )

        try require(
            ledger.contains("Website Brand Favicon Fallback") &&
                ledger.contains(websiteRowScreenshotPath) &&
                ledger.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
                ledger.contains("https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac") &&
                ledger.contains("tinder.com") &&
                ledger.contains("flame.fill"),
            "All ledgers must record the website row brand-fallback icon pass with Opal references and screenshot evidence."
        )
    }

    print("Blocking object icon priority verified: blocking summaries and website rows lead with real app/site identity before brand-specific fallback symbols.")
} catch {
    let message = "Blocking object icon priority verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
