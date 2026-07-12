import Foundation

enum CleanAppIconSummaryTreatmentError: Error, CustomStringConvertible {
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
        throw CleanAppIconSummaryTreatmentError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CleanAppIconSummaryTreatmentError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw CleanAppIconSummaryTreatmentError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw CleanAppIconSummaryTreatmentError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let premiumPaywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        brandIcon.contains("struct ReFocusTargetSummaryMark: View") &&
            brandIcon.contains("private var badgeText: String") &&
            brandIcon.contains("case .apps:") &&
            brandIcon.contains("return \"square.grid.2x2\""),
        "Design system must expose a calm app/site/blocklist count mark for summary surfaces."
    )
    let targetSummaryMark = try section(
        brandIcon,
        from: "struct ReFocusTargetSummaryMark: View",
        to: "struct ReFocusScreenTimeTargetIcon: View"
    )
    let targetMark = try section(
        brandIcon,
        from: "struct ReFocusTargetMark: View",
        to: "struct ReFocusTargetSummaryMark: View"
    )
    try require(
        targetMark.contains("Image(systemName: symbolName)") &&
            targetMark.contains(".frame(width: size, height: size)") &&
            !targetMark.contains("RoundedRectangle(") &&
            !targetMark.contains("backgroundSubtle") &&
            !targetMark.contains("shouldUseShell"),
        "Shared app/site/blocklist fallback marks must render as clean symbols, not fake bordered app tiles."
    )
    try require(
        targetSummaryMark.contains("Image(systemName: symbolName)") &&
            targetSummaryMark.contains(".frame(width: size, height: size)") &&
            !targetSummaryMark.contains("RoundedRectangle(") &&
            !targetSummaryMark.contains("DesignSystem.Colors.backgroundSubtle"),
        "Summary app/site/blocklist marks must render as clean symbols with a count badge, not as gray bordered tiles."
    )
    let nativeScreenTimeIcon = try section(
        brandIcon,
        from: "struct ReFocusScreenTimeTargetIcon: View",
        to: "#endif"
    )
    try require(
        nativeScreenTimeIcon.contains("Label(token)") &&
            nativeScreenTimeIcon.contains(".labelStyle(.iconOnly)") &&
            nativeScreenTimeIcon.contains(".frame(width: size, height: size)") &&
            nativeScreenTimeIcon.contains("Apple's Screen Time token label already supplies the native icon shape.") &&
            !nativeScreenTimeIcon.contains(".scaleEffect(") &&
            !nativeScreenTimeIcon.contains(".clipShape(RoundedRectangle(") &&
            nativeScreenTimeIcon.contains("Text(badgeText)") &&
            !nativeScreenTimeIcon.contains("strokeBorder") &&
            !nativeScreenTimeIcon.contains("Color.white.opacity"),
        "Selected Screen Time target identity must use one native token icon with an optional +N badge, never a scaled/clipped fake bordered app tile."
    )

    let selectedRailHeader = try section(
        removalRail,
        from: "HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {",
        to: "Button(role: .destructive)"
    )
    try require(
        selectedRailHeader.contains("Text(\"Selected blockers\")") &&
            selectedRailHeader.contains("Text(selectionBreakdown)") &&
            removalRail.contains("Text(\"Clear all\")") &&
            removalRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
            !selectedRailHeader.contains("Text(\"Selected apps\")") &&
            !selectedRailHeader.contains("ReFocusTargetSummaryMark(") &&
            !selectedRailHeader.contains("ScreenTimeTargetIconStack("),
        "Selected header must stay text/action only so real selected app icons appear once in the rows."
    )

    let selectedTokenIconContainer = try section(
        removalRail,
        from: "private struct ScreenTimeTokenIdentityIcon",
        to: "#endif"
    )
    let focusModesScreenTimeStack = try section(
        focusModes,
        from: "private var screenTimeTargetStack: some View",
        to: "#endif"
    )
    let quickBlockAppTokenRail = try section(
        focusSession,
        from: "private var appTokenRail: some View",
        to: "private var websiteInputRow: some View"
    )
    let quickBlockAppTokenLoop = try section(
        quickBlockAppTokenRail,
        from: "ForEach(Array(appTokens.prefix(12).enumerated())",
        to: "ForEach(Array(categoryTokens.prefix(6).enumerated())"
    )
    let quickBlockCategoryTokenLoop = try section(
        quickBlockAppTokenRail,
        from: "ForEach(Array(categoryTokens.prefix(6).enumerated())",
        to: "if localScreenTimeTargetCount > 18"
    )
    let focusProtectionIconStack = try section(
        focusSession,
        from: "private var focusProtectionIconStack: some View",
        to: "private var focusSummaryIconSize: CGFloat"
    )
    let activityReadyTargetIconStack = try section(
        statsView,
        from: "private var activityReadyTargetsIconStack: some View",
        to: "private var activitySyncReceiptSourceRow"
    )
    try require(
        removalRail.contains("icon()\n                .frame(width: 36, height: 36)") &&
            selectedTokenIconContainer.contains("var size: CGFloat = 32") &&
            selectedTokenIconContainer.contains(".frame(width: size, height: size)") &&
            selectedTokenIconContainer.contains("FamilyControls labels already draw real app/category/site artwork.") &&
            !selectedTokenIconContainer.contains(".scaleEffect(") &&
            !selectedTokenIconContainer.contains(".clipShape(RoundedRectangle(") &&
            !selectedTokenIconContainer.contains("background") &&
            !selectedTokenIconContainer.contains("overlay") &&
            !selectedTokenIconContainer.contains("Color.white.opacity") &&
            !selectedTokenIconContainer.contains("strokeBorder"),
        "Selected app/category token icons must render cleanly without forced scale, clipped shells, fake white tiles, overlays, or borders around the native icon."
    )
    try require(
        removalRail.contains(".labelStyle(.iconOnly)") &&
            removalRail.contains(".labelStyle(.titleOnly)"),
        "Selected-token rows must still use the native Screen Time app/category identity in the actual removal rows."
    )
    try require(
            !removalRail.contains("struct ScreenTimeTargetIconStack"),
        "The old overlapping selected-app icon stack must be removed so future summary surfaces cannot reintroduce repeated bordered app icons."
    )
    try require(
        focusModesScreenTimeStack.contains("ReFocusScreenTimeTargetIcon(") &&
            focusModesScreenTimeStack.contains("showsCountBadge: screenTimeTargetCount > 1") &&
            !focusModesScreenTimeStack.contains("HStack(spacing: -") &&
            !focusModesScreenTimeStack.contains("ForEach(Array(visibleApplications") &&
            !focusModesScreenTimeStack.contains("strokeBorder") &&
            !focusModesScreenTimeStack.contains("Color.white.opacity"),
        "Focus mode Screen Time preview icons must render one clean native app icon with a count badge, not an overlapping bordered pile."
    )
    try require(
        [quickBlockAppTokenLoop, quickBlockCategoryTokenLoop].allSatisfy { loop in
            loop.contains(".scaleEffect(0.92)") &&
                loop.contains(".frame(width: 46, height: 46)") &&
                !loop.contains("strokeBorder") &&
                !loop.contains(".background") &&
                !loop.contains(".clipShape")
        },
        "Quick block app-token rail must not put selected app/category icons inside bordered mini-cards."
    )
    try require(
        focusProtectionIconStack.contains("ReFocusScreenTimeTargetIcon(") &&
            focusProtectionIconStack.contains("HStack(spacing: 6)") &&
            !focusProtectionIconStack.contains("HStack(spacing: -") &&
            !focusProtectionIconStack.contains("ForEach(Array(focusSummaryApplicationTokens") &&
            !focusProtectionIconStack.contains("focusSummaryTokenIcon") &&
            !focusProtectionIconStack.contains("strokeBorder"),
        "Active Focus summary token icons must collapse to one clean native target icon plus count, not a mini pile or bordered tile."
    )

    let macAppIcon = try section(
        favicon,
        from: "struct MacAppIcon: View",
        to: "struct MacAppIconStack: View"
    )
    let macAppInitialTile = try section(
        favicon,
        from: "struct MacAppInitialTile: View",
        to: "/// Mac app icon that prefers"
    )
    let appPickerIcon = try section(
        macApps,
        from: "private var appIdentityArtwork: some View",
        to: "#Preview"
    )
    let pickerHeaderIcon = try section(
        macApps,
        from: "private var pickerHeaderIcon: some View",
        to: "private var searchAndStatus: some View"
    )
    let resolvedMacIconBranch = try section(
        macAppIcon,
        from: "if let resolvedIcon {",
        to: "} else {"
    )
    try require(
        resolvedMacIconBranch.contains("Image(nsImage: resolvedIcon)") &&
            !resolvedMacIconBranch.contains("background(Color.white") &&
            !resolvedMacIconBranch.contains("clipShape") &&
            !resolvedMacIconBranch.contains("strokeBorder"),
        "Real Mac app icons must render as native artwork with no white tile, forced clipping shell, or border."
    )
    try require(
        macAppInitialTile.contains("Text(initials.isEmpty ? \"?\" : initials)") &&
            macAppInitialTile.contains(".frame(width: size, height: size)") &&
            !macAppInitialTile.contains("RoundedRectangle(") &&
            !macAppInitialTile.contains(".fill(fill)") &&
            !macAppInitialTile.contains("strokeBorder") &&
            !macAppInitialTile.contains("background"),
        "Missing-icon Mac app fallbacks must render as plain initials in a stable slot, not as another bordered or filled app-icon shell."
    )
    try require(
        macAppIcon.contains("MacAppInitialTile(") &&
            !macAppIcon.contains("strokeBorder(DesignSystem.Colors.borderSubtle"),
        "Missing-icon Mac app fallbacks should keep the initials tile but avoid the old outlined badge treatment."
    )
    let resolvedPickerIconBranch = try section(
        appPickerIcon,
        from: "if let icon = app.icon {",
        to: "} else {"
    )
    try require(
        resolvedPickerIconBranch.contains("Image(nsImage: icon)") &&
            !resolvedPickerIconBranch.contains("background(Color.white") &&
            !resolvedPickerIconBranch.contains("clipShape") &&
            !resolvedPickerIconBranch.contains("strokeBorder"),
        "Real Mac app picker icons must render as clean app artwork without a white tile, clipping shell, or border."
    )
    try require(
        appPickerIcon.contains("MacAppInitialTile(") &&
            !appPickerIcon.contains("strokeBorder(DesignSystem.Colors.borderSubtle") &&
            !appPickerIcon.contains("selectedAppIconBadge"),
        "Unresolved Mac app picker fallbacks should use a plain initials tile, and selection state must not sit as a badge on top of app artwork."
    )
    try require(
        pickerHeaderIcon.contains("ReFocusTargetSummaryMark(") &&
            pickerHeaderIcon.contains("count: appBlocker.blockedApps.count") &&
            !pickerHeaderIcon.contains("MacAppIconStack("),
        "Mac app picker header must use one clean selected-app count mark instead of a repeated bordered app-icon stack."
    )

    let summarySurfaceFiles = [
        ("ContentView", contentView),
        ("BlocksOverviewView", blocksOverview),
        ("FocusSessionView", focusSession),
        ("ScheduleEditorView", scheduleEditor),
        ("ScheduleListView", scheduleList),
        ("FocusModesView", focusModes),
        ("PremiumPaywallView", premiumPaywall)
    ]

    for (name, text) in summarySurfaceFiles {
        try require(
            !text.contains("ScreenTimeTargetIconStack(") &&
                !text.contains("MacAppIconStack("),
            "\(name) must not use repeated app-icon stacks on summary/header/preview surfaces."
        )
    }

    try require(
        !statsView.contains("ScreenTimeTargetIconStack(") &&
            activityReadyTargetIconStack.contains("ReFocusScreenTimeTargetIcon(") &&
            activityReadyTargetIconStack.contains("showsCountBadge: readyLocalAppTargetCount > 1") &&
            !activityReadyTargetIconStack.contains("HStack(spacing: -8)") &&
            activityReadyTargetIconStack.contains("WebsiteFaviconObjectPreview(") &&
            activityReadyTargetIconStack.contains("style: .bare") &&
            activityReadyTargetIconStack.contains("MacAppIconStack("),
        "StatsView must keep old repeated Screen Time icon stacks out of summaries while allowing the Activity ready-target proof row to show one real app/site object icon with a count."
    )

    try require(
            blocksOverview.contains("private var appsLaneIcon: some View") &&
            blocksOverview.contains("private var websiteLaneIcon: some View") &&
            blocksOverview.contains("ReFocusTargetMark(kind: .websites, size: 34") &&
            !blocksOverview.contains("domains: websiteLaneDomains") &&
            blocksOverview.contains("ReFocusScreenTimeTargetIcon(") &&
            blocksOverview.contains("private var appsSetupLeadingIcon: some View") &&
            blocksOverview.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            !blocksOverview.contains("private var appsPlaceholderMark: some View"),
        "Blocks overview must keep the Sites row as a calm category mark while selected iPhone blockers use one native app/category icon instead of a generic app tile."
    )
    try require(
        focusSession.contains("private var focusReadyIdentityMark: some View") &&
            focusSession.contains("private var previewIconStack: some View") &&
            focusSession.contains("focusTargetIdentityPreview(iconSize: 42, maxVisible: 3)") &&
            focusSession.contains("WebsiteFavicon(domain: domain, size: iconSize, style: .bare)") &&
            focusSession.contains("private func selectedScreenTimeTargetIcon(size: CGFloat) -> some View") &&
            focusSession.contains("selectedScreenTimeTargetIcon(size: 42)") &&
            focusSession.contains("Label(token)\n                .labelStyle(.iconOnly)") &&
            focusSession.contains("ReFocusTargetSummaryMark("),
        "Focus start and quick editing must show real blocker identity, with the count mark kept as an empty or secondary fallback."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Clean App Icon Summary Treatment") &&
                ledger.contains("Native Screen Time App Icon Treatment") &&
                ledger.contains("Clean Mac App Picker Icons") &&
                ledger.contains("Clean App Icon Fallback Mark") &&
                ledger.contains("VerifyCleanAppIconSummaryTreatmentContract.swift") &&
                ledger.contains("ReFocusScreenTimeTargetIcon") &&
                ledger.contains("https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
                ledger.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3"),
            "Design, status, Mobbin, and physical QA ledgers must record the clean app-icon summary pass with Mobbin references."
        )
    }

    print("Clean app-icon summary treatment verified: real app/site icons render without fake borders, primary blocker rows can show object identity, and decorative repeated app-icon stacks stay out of headers.")
} catch {
    let message = "Clean app-icon summary treatment verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
