import Foundation

enum BlockerIdentityIconContractError: Error, CustomStringConvertible {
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
        throw BlockerIdentityIconContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockerIdentityIconContractError.missingContract(message)
    }
}

let contentView = try source("ReFocus/App/ContentView.swift")
let appSelectionRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let websiteFavicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")

try require(
    websiteFavicon.contains("Website favicon that fetches real icons") &&
        websiteFavicon.contains("https://www.google.com/s2/favicons") &&
        websiteFavicon.contains("WebsiteBrandFallback.matching(domain: domain)") &&
        websiteFavicon.contains("Mac app icon that prefers the app's real identity mark") &&
        websiteFavicon.contains("NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleId)") &&
        websiteFavicon.contains("NSWorkspace.shared.icon(forFile: url.path)") &&
        websiteFavicon.contains("NSWorkspace.shared.runningApplications"),
    "Website and Mac app blocker icons must prefer real favicons/app icons before generic fallbacks."
)

try require(
        !appSelectionRail.contains("struct ScreenTimeTargetIconStack: View") &&
        !appSelectionRail.contains("ReFocusTargetSummaryMark(") &&
        appSelectionRail.contains(".labelStyle(.iconOnly)") &&
        appSelectionRail.contains(".labelStyle(.titleOnly)") &&
        appSelectionRail.contains("Text(\"Selected blockers\")") &&
        !appSelectionRail.contains("Text(\"Selected apps\")") &&
        appSelectionRail.contains("Text(\"Clear all\")") &&
        appSelectionRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")"),
    "iOS selected app/category/web targets must keep the header text/action only and use native Screen Time token labels in the actual selected blocker rows."
)

try require(
    blocksOverview.contains("private var websiteLaneIcon: some View") &&
        blocksOverview.contains("ReFocusTargetMark(kind: .websites, size: 34") &&
        !blocksOverview.contains("private var websiteLaneDomains: [String]") &&
        !blocksOverview.contains("domains: websiteLaneDomains") &&
        blocksOverview.contains("ReFocusScreenTimeTargetIcon(") &&
        blocksOverview.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
        blocksOverview.contains("ReFocusTargetMark(kind: .apps") &&
        blocksOverview.contains("private var appsLaneIcon: some View") &&
        !blocksOverview.contains("ScreenTimeTargetIconStack(") &&
        !blocksOverview.contains("MacAppIconStack("),
    "Blocks overview must keep the Sites lane as a category mark, while concrete selected iPhone blocker rows use one native Screen Time token icon."
)

try require(
    contentView.contains("private func onboardingBlockListIcon(size: CGFloat)") &&
        contentView.contains("private func macBlockListIcon(size: CGFloat)") &&
        contentView.contains("ReFocusTargetSummaryMark(") &&
        !contentView.contains("ScreenTimeTargetIconStack("),
    "First-session onboarding must summarize app/site blockers with a clean count mark instead of repeated icon stacks."
)

try require(
    focusSession.contains("private func focusTargetIdentityPreview(iconSize: CGFloat, maxVisible: Int) -> some View") &&
        focusSession.contains("ReFocusScreenTimeTargetIcon(") &&
        focusSession.contains("WebsiteFavicon(domain: domain, size: iconSize, style: .bare)") &&
        focusSession.contains("focusPreviewOverflowBadge(") &&
        !focusSession.contains("ScreenTimeTargetIconStack(") &&
        !focusSession.contains("MacAppIconStack(") &&
        !focusSession.contains("WebsiteFaviconStack(") &&
        !focusSession.contains("HStack(spacing: -max(6, iconSize * 0.24))") &&
        focusSession.contains("if activeBlockedAppCount > 0 || activeBlockedSiteCount > 0"),
    "Focus-session compact previews must show one clean real blocker identity plus a count when apps or sites are selected."
)

try require(
        focusSession.contains("private var quickBlockAppMetricIcon: some View") &&
        focusSession.contains("ReFocusTargetSummaryMark(") &&
        focusSession.contains("private var quickBlockAppHeaderIcon: some View") &&
        focusSession.contains("private var quickBlockWebsiteMetricIcon: some View") &&
        focusSession.contains("count: editedMode.websiteDomains.count") &&
        focusSession.contains("private var quickBlockWebsiteHeaderIcon: some View") &&
        focusSession.contains("private func metricPill<Icon: View>("),
    "Quick block editor summaries must use clean app/site count marks before generic symbols."
)

try require(
    macFocus.contains("private func macPreflightRowIcon(_ row: MacProtectionPreflightRow) -> some View") &&
        macFocus.contains("MacAppIconStack(") &&
        macFocus.contains("WebsiteFaviconStack(") &&
        macFocus.contains("icon.usesTargetIdentity"),
    "macOS preflight rows must widen and show app/site identity icons for target rows."
)

print("Blocker identity icon contract verified: onboarding stays calm, while selected rows and concrete site/app details keep real identity before generic fallbacks.")
