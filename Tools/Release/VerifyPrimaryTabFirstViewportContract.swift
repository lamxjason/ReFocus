import Foundation

enum PrimaryTabFirstViewportContractError: Error, CustomStringConvertible {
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
        throw PrimaryTabFirstViewportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PrimaryTabFirstViewportContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var lowerBound = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: lowerBound..<text.endIndex) else {
            throw PrimaryTabFirstViewportContractError.missingContract("\(message) Missing ordered token: \(token)")
        }
        lowerBound = range.upperBound
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw PrimaryTabFirstViewportContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw PrimaryTabFirstViewportContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    for token in [
        "private var tabContent: some View",
        "private struct ReFocusTabRail",
        "ReFocusTabMark(kind: item.mark",
        "Item(id: 0, title: \"Focus\", mark: .focus)",
        "Item(id: 1, title: \"Blocks\", mark: .blocks)",
        "Item(id: 2, title: \"Activity\", mark: .stats)",
        "Item(id: 3, title: \"Settings\", mark: .settings)",
        "private var chromeAccentColor: Color",
        ".tint(chromeAccentColor)"
    ] {
        try requireContains(contentView, token, "The iOS shell must keep the custom ReFocus tab rail.")
    }
    try requireNotContains(contentView, "TabView(selection: $selectedTab)", "The iOS shell must not fall back to stock TabView chrome.")
    try requireNotContains(contentView, "Item(id: 2, title: \"Stats\"", "The main tab label must stay Activity.")

    try requireOrder(focus, ["actionButton", "compactPreflightStrip"], "Focus repair notice must stay after the primary action.")
    for token in [
        ".font(.system(size: 66, weight: .light, design: .rounded))",
        "private var compactPreflightStrip: some View",
        "&& preflightNeedsRepair",
        "focusNoticeTitle",
        ".lineLimit(2)"
    ] {
        try requireContains(focus, token, "Focus first viewport must stay timer-led and reserve compact notices for repair.")
    }
    let timerBelowRingContent = try section(
        focus,
        from: "private var timerBelowRingContent: some View",
        to: "    // MARK: - Schedule Below Ring Content"
    )
    try requireContains(timerBelowRingContent, "if isTimerActive", "Focus timer lower content must render only after a session starts.")
    try requireContains(timerBelowRingContent, "blockingPreview", "Active Focus still needs a compact view of what is currently on.")
    try requireNotContains(timerBelowRingContent, "modeSelector", "Inactive Focus first viewport must not show the mode grid after blockers are selected.")

    try requireOrder(stats, ["statsCommandHeader", "weeklyProtectionReport", "primaryMetrics"], "Activity first viewport must lead with command, weekly proof, then metrics.")
    let statsBody = try section(stats, from: "var body: some View", to: ".navigationTitle(\"Activity\")")
    try requireContains(statsBody, "statsCommandHeader", "Activity body must render the simple protected-time header.")
    try requireContains(statsBody, "weeklyProtectionReport", "Activity body must render the weekly protection receipt.")
    try requireContains(statsBody, "primaryMetrics", "Activity body must render proof metrics.")
    try requireNotContains(statsBody, "crossDeviceReadiness", "Activity must avoid the duplicate all-device readiness card before metrics.")

    try requireOrder(settings, ["settingsEssentialsSection", "settingsCommandHeader", "premiumSubscriptionControlPanel", "syncHealthDetailsSection", "minimalModeSettingsRow", "notificationsSettingsRow"], "Settings first viewport order must stay one grouped utility list.")
    let settingsBody = try section(settings, from: "var body: some View", to: "private func handleNavigationRequest")
    try requireContains(settingsBody, "settingsEssentialsSection", "Settings body must include the compact grouped essentials list.")
    try requireNotContains(settingsBody, "syncHealthControlRoom", "Settings body must not show the old duplicate control room.")
    try requireNotContains(settingsBody, "launchReadinessSection", "Launch readiness belongs below the collapsed details, not the first viewport.")

    let commandHeader = try section(settings, from: "private var settingsCommandHeader: some View", to: "private func settingsStatusChip")
    try requireContains(settings, "return \"Saved sites\"", "Settings command card must use the current paid saved-sites promise.")
    try requireContains(settings, "return \"Check saved sites\"", "Settings command card must keep a plain saved-sites check state.")
    try requireContains(commandHeader, "Saved sites on Mac and iPhone.", "Settings command card must explain the buyer value plainly without becoming setup copy.")
    try requireContains(commandHeader, "runSyncHealthPrimaryAction()", "Settings command card must keep one primary next step.")
    try requireNotContains(commandHeader, "syncHealthMetricGrid", "Metrics belong below the first command card.")
    try requireNotContains(commandHeader, "Copy Details", "Reports belong below the first command card.")

    let syncDetails = try section(settings, from: "private var syncHealthDetailsSection: some View", to: "private func syncHealthMetric(icon:")
    for token in ["\"Mac and iPhone\"", "syncHealthMetricGrid", "syncHealthStatusRow(", "syncHistoryPanel", "launchReadinessSection", "Copy summary", "Share", "Check blocking", "Apps stay on each device"] {
        try requireContains(syncDetails, token, "Settings setup details must preserve friendly device rows and report actions below the next-step card.")
    }

    try requireContains(developmentStatus, "Primary Tab First Viewport", "DEVELOPMENT_STATUS.md must record the first-viewport polish guard.")
    try requireContains(developmentStatus, "VerifyPrimaryTabFirstViewportContract.swift", "DEVELOPMENT_STATUS.md must mention this verifier.")
    try requireContains(designQA, "Primary tab first viewport", "DESIGN_QA.md must record the primary-tab first-viewport pass.")
    try requireContains(designQA, "Opal focus stats", "DESIGN_QA.md must cite the Activity reference set.")

    print("Primary tab first viewport verified: Focus CTA, Activity proof, Settings setup details, and custom tab chrome are source-guarded.")
} catch {
    let message = "Primary tab first viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
