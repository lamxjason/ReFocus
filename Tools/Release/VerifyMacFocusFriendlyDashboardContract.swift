import Foundation

enum MacFocusFriendlyDashboardContractError: Error, CustomStringConvertible {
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
        throw MacFocusFriendlyDashboardContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw MacFocusFriendlyDashboardContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw MacFocusFriendlyDashboardContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func markdownSection(_ source: String, header: String) throws -> String {
    guard let start = source.range(of: header) else {
        throw MacFocusFriendlyDashboardContractError.missingContract("Missing markdown section: \(header)")
    }

    let remaining = source[start.upperBound..<source.endIndex]
    if let next = remaining.range(of: "\n## ") {
        return String(source[start.lowerBound..<next.lowerBound])
    }

    return String(source[start.lowerBound..<source.endIndex])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusFriendlyDashboardContractError.missingContract(message)
    }
}

func occurrenceCount(_ haystack: String, _ needle: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

func run() throws {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let macFocusBody = try section(macFocus, from: "var body: some View", to: ".sheet(isPresented: $showingPaywall)")
    let heroPanel = try section(macFocus, from: "private var macHeroPanel: some View", to: "private var macHeroTitleRow: some View")
    let modeSelector = try section(macFocus, from: "private var modeSelector: some View", to: "private func macModeTile")
    let timerBelowRingContent = try section(macFocus, from: "private var timerBelowRingContent: some View", to: "// MARK: - Schedule Below Ring Content")
    let scheduleBelowRingContent = try section(macFocus, from: "private var scheduleBelowRingContent: some View", to: "private var schedulePlanPanel: some View")
    let schedulePlanPanel = try section(macFocus, from: "private var schedulePlanPanel: some View", to: "private var schedulePlanSubtitle: String")
    let scheduleSummaryRow = try section(macFocus, from: "private var scheduleSummaryRow: some View", to: "private var selectedScheduleSummary: String")
    let macPreflightPanel = try section(macFocus, from: "private var macProtectionPreflightPanel: some View", to: "private func macPreflightRow")
    let modeToggle = try section(macFocus, from: "private var viewModeToggle: some View", to: "private var timerRingArea: some View")
    let macWebsitesBody = try section(macWebsites, from: "var body: some View", to: ".navigationTitle(\"Distracting sites\")")
    let macWebsitesSyncNotice = try section(macWebsites, from: "private var syncStatusNotice: some View", to: "private var websiteTogetherSubtitle: String")
    let referenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-26: Blocking Readiness Opal Calm Setup Truth")

    try require(
        designSystem.contains("static let background = Color(hex: \"F6F7FB\")") &&
            designSystem.contains("static let brand = Color(hex: \"101114\")") &&
            designSystem.contains("static let backgroundCard = Color(hex: \"FFFFFF\")") &&
            designSystem.contains("static let backgroundCardHover = Color(hex: \"EEF1F6\")") &&
            designSystem.contains("static let backgroundSubtle = Color(hex: \"ECEFF5\")") &&
            designSystem.contains("static let accent = Color(hex: \"101114\")") &&
            designSystem.contains("static let info = Color(hex: \"626874\")") &&
            designSystem.contains("static let focusSurfaceGradient = LinearGradient") &&
            designSystem.contains("static let linkedDeviceGradient = LinearGradient") &&
            brandIcon.contains("case .idle:\n            return DesignSystem.Colors.textSecondary") &&
            brandIcon.contains("Image(systemName: symbolName)") &&
            brandIcon.contains("return \"macbook.and.iphone\"") &&
            !brandIcon.contains("Image(systemName: \"laptopcomputer\")") &&
            !brandIcon.contains("Image(systemName: \"safari\")"),
        "Brand tokens and idle marks must use paper + ink, with one plain native Mac+iPhone symbol reserved for sync/proof marks."
    )

    try require(
        macFocus.contains("ScrollView(showsIndicators: false)") &&
            macFocus.contains("private var macDashboardColumns: some View") &&
            !macFocus.contains("if isTimerActive || scheduleManager.isScheduleActive || scheduleManager.isOnBreak {\n                blockTogetherStatusStrip") &&
            macFocus.contains("macHeroPanel") &&
            macFocus.contains(".frame(maxWidth: 1040, alignment: .topLeading)") &&
            macFocus.contains("if hasMacControlRailContent") &&
            macFocus.contains("macControlRail") &&
            macFocus.contains(".frame(maxWidth: .infinity, alignment: .topLeading)") &&
            !macFocus.contains("ScrollView(showsIndicators: false) {\n                        macControlRail") &&
            !macFocusBody.contains("blockTogetherCard"),
        "Mac Focus must use one scroll-safe dashboard and avoid adding a second tutorial/setup card under the main focus remote."
    )

    try require(
        heroPanel.contains("VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg)") &&
            heroPanel.contains("HStack(alignment: .center, spacing: DesignSystem.Spacing.xl)") &&
            heroPanel.contains(".font(.system(size: 68") &&
            heroPanel.contains("macHeroAction") &&
            heroPanel.contains("macHeroSyncSummary") &&
            heroPanel.contains("if shouldShowMacHeroSyncSummary") &&
            heroPanel.contains(".frame(width: 270, alignment: .center)") &&
            heroPanel.contains("macMetricStrip") &&
            heroPanel.contains("Text(macHeroTimeString)") &&
            heroPanel.contains("Text(macHeroStateTitle)") &&
            heroPanel.contains("Text(macHeroStateDetail)") &&
            macFocus.contains("return activeBlockedAppCount > 0 ? \"Apps blocking\" : \"Timer running\"") &&
            macFocus.contains("return activeBlockedAppCount + activeBlockedSiteCount > 0 ? \"Blocking now\" : \"Timer only\"") &&
            macFocus.contains("return hasTimerProtectionTargets ? \"Start Focus\" : \"Choose what to block\"") &&
            macFocus.contains("if macWebsiteBlockingNeedsSetupForActiveSites { return \"Sites selected\" }") &&
            macFocus.contains("Chrome still opens until Mac is set up.") &&
            macFocus.contains("private var macHeroProtectionTargetText: String") &&
            macFocus.contains("return hasTimerProtectionTargets ? \"Start Focus\" : \"Choose what to block\"") &&
            !macFocus.contains("return isTimerActive ? \"Blocking now\" : \"Ready\"") &&
            macFocus.contains("private var macHeroSyncSummary: some View") &&
            macFocus.contains("Text(macHeroSyncSummaryDetail)") &&
            macFocus.contains("private var shouldShowMacHeroSyncSummary: Bool") &&
            macFocus.contains("let shouldShowDeviceMetric = premiumManager.isPremium && supabaseManager.isAuthenticated") &&
            macFocus.contains("macStatusRow(") &&
            !macFocus.contains("macSyncStatusButton\n        }") &&
            !heroPanel.contains("ReFocusHeroObject(size: 112") &&
            !heroPanel.contains(".frame(width: 315, alignment: .topLeading)") &&
            !heroPanel.contains("maxHeight: .infinity") &&
            !heroPanel.contains("macProtectionPreflightPanel"),
        "Mac hero panel must be wide, readable, timer-led, and use a plain action/sync summary instead of the old decorative right-side status stack."
    )

    try require(
        modeSelector.contains("title: \"Routine\"") &&
            modeSelector.contains("title: \"Blocks\"") &&
            modeSelector.contains("macSetupAttention") &&
            modeSelector.contains("macSetupRow(") &&
            !modeSelector.contains("LazyVGrid") &&
            !modeSelector.contains("ForEach(modeManager.modes)") &&
            !modeSelector.contains("Text(\"Blocklist for this session\")") &&
            !modeSelector.contains("Apps block locally on Mac. Website domains can sync to iPhone."),
        "Mac routine/blocklist card must be two editable rows plus one relevant attention row, not a mode grid or technical blocklist card."
    )

    try require(
        timerBelowRingContent.contains("if isTimerActive") &&
            timerBelowRingContent.contains("blockingPreview") &&
            !timerBelowRingContent.contains("else if let attention = macSetupAttention") &&
            !timerBelowRingContent.contains("macSetupAttentionStrip(attention)") &&
            !timerBelowRingContent.contains("modeSelector") &&
            !timerBelowRingContent.contains("macProtectionPreflightPanel") &&
            scheduleBelowRingContent.contains("breakBelowRingContent") &&
            !scheduleBelowRingContent.contains("schedulePlanPanel") &&
            macFocus.contains("private var hasMacControlRailContent: Bool") &&
            !macFocus.contains("return isTimerActive || macSetupAttention != nil || sessionIsStrict") &&
            macFocus.contains("private func macSetupAttentionStrip(_ attention: MacSetupAttention) -> some View") &&
            macFocus.contains("private var macSetupAttention: MacSetupAttention?") &&
            macFocus.contains("title: \"Nothing to block yet\"") &&
            macFocus.contains("title: macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on Mac\"") &&
            macFocus.contains("Chrome still opens.") &&
            macFocus.contains("actionTitle: macBlockingNeedsSignedBuild ? \"Set up Mac\" : (isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\")") &&
            !macFocus.contains("title: \"Mac websites need filter\""),
        "Timer setup must keep duplicate Routine/Blocks cards, proof/preflight detail, and inactive duplicate setup strips out of the first viewport; the hero action owns setup until Focus is running and signed-build copy wins when needed."
    )

    try require(
        schedulePlanPanel.contains("Text(selectedSchedule == nil ? \"Schedule\" : \"Next schedule\")") &&
            schedulePlanPanel.contains("Text(\"Manage\")") &&
            schedulePlanPanel.contains("scheduleSummaryRow") &&
            schedulePlanPanel.contains("scheduleActionButtons") &&
            !schedulePlanPanel.contains("scheduleSelector") &&
            !schedulePlanPanel.contains("slider.horizontal.3") &&
            !scheduleSummaryRow.contains("Capsule()") &&
            occurrenceCount(macFocus, "scheduleSelector") == 1,
        "Schedule support must stay one selected schedule row behind management; the first viewport must not render the old chip parade or duplicate lower card."
    )

    try require(
        macPreflightPanel.contains("let firstAction = macPreflightRows.first { $0.status != .ready }") &&
            macPreflightPanel.contains("Text(firstAction?.title ?? \"All set\")") &&
            macPreflightPanel.contains("DisclosureGroup") &&
            macPreflightPanel.contains("Text(\"Help\")") &&
            !macPreflightPanel.contains("readyMacPreflightCount") &&
            !macPreflightPanel.contains("/\\(macPreflightRows.count) ready"),
        "Mac setup repair must show one next item with collapsed details, not a visible readiness score."
    )

    try require(
        modeToggle.contains(".fill(DesignSystem.Colors.backgroundSubtle)") &&
            modeToggle.contains(".fill(DesignSystem.Colors.accent)") &&
            modeToggle.contains("viewMode == mode ? DesignSystem.Colors.background : DesignSystem.Colors.textSecondary") &&
            !modeToggle.contains("LinearGradient("),
        "Mac Timer/Schedule segmented control must use a neutral track with an ink selected segment, not the old pale brand pill or generic blue fill."
    )

    try require(
            macFocus.contains("Text(\"Focus\")") &&
            macFocus.contains("Text(macFocusHeaderSubtitle)") &&
            macFocus.contains("if macWebsiteBlockingNeedsSetupForActiveSites { return \"Sites selected.\" }") &&
            macFocus.contains("if !premiumManager.isPremium { return \"See plan\" }") &&
            macFocus.contains("title: syncMetricTitle") &&
            macFocus.contains("private var syncMetricTitle: String") &&
            macFocus.contains("private var syncStatusHelperText: String") &&
            macFocus.contains("private var macWebsiteBlockingNeedsSetupForActiveSites: Bool") &&
            macFocus.contains("if macWebsiteBlockingNeedsSetupForActiveSites { return \"Saved sites\" }") &&
            macFocus.contains("if macWebsiteBlockingNeedsSetupForActiveSites { return \"Mac\" }") &&
            macFocus.contains("Chrome still opens.") &&
            macFocus.contains("See plan for iPhone.") &&
            macFocus.contains("return macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on Mac\"") &&
            macFocus.contains("if !premiumManager.isPremium { return \"iPhone\" }") &&
            !macFocus.contains("$99/year for one website list on Mac and iPhone.") &&
            macFocus.contains("if !supabaseManager.isAuthenticated { return \"Account\" }") &&
            !macFocus.contains("title: \"iPhone\",\n                value: syncStatusTitle") &&
            macFocus.contains("ReFocusTargetMark(kind: .apps, size: iconSize") &&
            macFocus.contains("ReFocusTargetMark(kind: .websites, size: iconSize") &&
            macFocus.contains("private var macFocusBackdrop: some View") &&
            macFocus.contains("LinearGradient(") &&
            !macFocus.contains("RadialGradient(") &&
            !macFocus.contains("title: \"Target policy\"") &&
            !macFocus.contains("title: \"Website filter\"") &&
            !macFocus.contains("title: \"Device sync\""),
        "Mac Focus must simplify header/status/check copy, use custom empty-state marks, avoid muddy radial backdrops, and avoid old technical setup labels."
    )

    try require(
        macWebsitesSyncNotice.contains("Text(websiteTogetherTitle)") &&
            macWebsitesSyncNotice.contains("HStack(alignment: .center") &&
            macWebsitesSyncNotice.contains("websiteTogetherPrimaryActionTitle") &&
            macWebsitesBody.contains("websiteBlockingTestRow") &&
            macWebsitesBody.contains(".frame(maxWidth: 760, alignment: .topLeading)") &&
            !macWebsitesSyncNotice.contains("ReFocusTogetherSetupCard") &&
            !macWebsitesBody.contains("websiteSyncReceiptCard") &&
            !macWebsitesBody.contains("websitePolicyProofReportCard") &&
            !macWebsitesBody.contains("websitePolicySnapshotHistoryCard") &&
            !macWebsitesBody.contains("websiteProtectionTestCard"),
        "Mac Websites must lead with add field + one next-action row; proof receipts, policy history, and test cards must not sit in the main path."
    )

    try require(
            referenceSection.contains("[Blocking setup](https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373)") &&
            referenceSection.contains("[Setup state](https://mobbin.com/screens/8001d3fd-d197-473b-a062-648fbf47aed8)") &&
            referenceSection.contains("[Focus setup](https://mobbin.com/screens/5dae6b78-7ae1-4a1a-8304-67f568f32047)") &&
            referenceSection.contains("[Settings row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)") &&
            referenceSection.localizedCaseInsensitiveContains("one visible next action") &&
            referenceSection.localizedCaseInsensitiveContains("quiet, short, and non-technical") &&
            referenceSection.localizedCaseInsensitiveContains("single `Ready for Focus` action row"),
        "Mobbin references must record the current Opal/Calm-only setup-readiness references and design language."
    )

    try require(
        designQA.contains("Blocking Readiness Opal Calm Setup Truth") &&
            designQA.contains("Current direction: only Opal and Calm wording/design language was used for this pass.") &&
            designQA.contains("VerifyMacFocusFriendlyDashboardContract.swift"),
        "Design QA must record the current Mac setup simplification, Opal/Calm-only direction, and verifier."
    )

    try require(
        developmentStatus.contains("Blocking Readiness Opal Calm Setup Truth") &&
            developmentStatus.contains("VerifyMacFocusFriendlyDashboardContract.swift") &&
            developmentStatus.contains("This pass does **not** prove live Mac/iPhone sync or real blocking."),
        "Development status must record the current Mac Focus setup simplification and physical-proof boundary."
    )

    print("Mac Focus friendly dashboard verified: graphite/paper action system, timer-led Focus remote, one selected schedule row, simple Websites path, and Mobbin references are guarded.")
}

do {
    try run()
} catch {
    let message = "Mac Focus friendly dashboard verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
