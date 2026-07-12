import Foundation

enum FirstLaunchAddBlockersPrimaryContractError: Error, CustomStringConvertible {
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
        throw FirstLaunchAddBlockersPrimaryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FirstLaunchAddBlockersPrimaryContractError.missingContract(message)
    }
}

func requireOrder(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw FirstLaunchAddBlockersPrimaryContractError.missingContract(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw FirstLaunchAddBlockersPrimaryContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw FirstLaunchAddBlockersPrimaryContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let setupHero = try section(focus, from: "private var focusSetupHeroCard: some View", to: "private var focusHeroSurface")
let addBlockersSummary = try section(focus, from: "private var policySummary: some View", to: "private var appPolicySection: some View")

try require(
    focus.contains("private var shouldShowAddBlockersPrimary: Bool") &&
        focus.contains("viewMode == .timer && !isTimerActive && !hasTimerProtectionTargets"),
    "Focus first launch must detect the empty blocker state before choosing the primary action."
)

try require(
    focus.contains("private var focusStartActionTitle: String") &&
        focus.contains("title: focusStartActionTitle") &&
        focus.contains("if shouldShowAddBlockersPrimary") &&
        focus.contains("openQuickBlockEditor()") &&
        focus.contains("else if needsSafariWebsiteBlockingSetup") &&
        focus.contains("startFocusSession()"),
    "The Focus primary button must route empty setup first, local blocker setup second, and only then start a session."
)

let actionButton = try section(focus, from: "private var actionButton: some View", to: "private var strictModeActionButton: some View")
try requireOrder(
    actionButton,
    "if shouldShowAddBlockersPrimary",
    "else if needsSafariWebsiteBlockingSetup",
    "The empty Focus state must open Add Blockers before any local website-blocker setup branch."
)
try requireOrder(
    actionButton,
    "else if needsSafariWebsiteBlockingSetup",
    "startFocusSession()",
    "Focus must finish the local blocker setup gate before Start Focus can run."
)

try require(
    focus.contains(".sheet(isPresented: $showingQuickBlockEditor) {\n            if let mode = modeManager.selectedMode {") &&
        focus.contains("QuickBlockEditorView(mode: mode)") &&
        focus.contains("} else {\n                FocusModesView()\n            }") &&
        focus.contains("case \"blocking-editor\", \"block-editor\", \"quick-block-editor\", \"quick-blocklist\", \"blocklist\":\n            viewModeString = FocusViewMode.timer.rawValue\n            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {\n                openQuickBlockEditor()\n            }"),
    "The Add Blockers sheet must be mounted on the root Focus view and reused by QA/deep-link routes, not only attached to a lower panel that can be hidden on first launch."
)

try require(
        focus.contains("private var hasQuickBlockTargets: Bool") &&
        focus.contains(".navigationTitle(hasQuickBlockTargets ? \"Edit Blocks\" : \"Choose Blocks\")") &&
        !focus.contains("Text(\"BLOCKERS\")") &&
        focus.contains("Text(editedMode.isStrictMode ? \"Hard mode is on.\" : \"Choose apps and sites.\")") &&
        focus.contains("metricPill(count: localScreenTimeTargetCount, title: \"apps\")") &&
        focus.contains("quickBlockAppMetricIcon") &&
        focus.contains("quickBlockAppHeaderIcon") &&
        focus.contains("metricPill(count: editedMode.websiteDomains.count, title: \"websites\")") &&
        focus.contains("quickBlockWebsiteMetricIcon") &&
        focus.contains("quickBlockWebsiteHeaderIcon") &&
        focus.contains("title: \"Apps\"") &&
        focus.contains("detail: \"iPhone.\"") &&
        focus.contains("Text(localScreenTimeTargetCount > 0 ? \"Change apps\" : \"Choose apps\")") &&
        focus.contains("Text(localScreenTimeTargetCount > 0 ? \"\\(localScreenTimeTargetCount) selected. Deselect below.\" : \"Only iPhone.\")") &&
        focus.contains("title: \"Sites\"") &&
        focus.contains("detail: \"Mac and iPhone.\"") &&
        !focus.contains("Text(\"Synced domain\")") &&
        !focus.contains("Text(\"Add websites once for Mac and iPhone. Apps are separate on each device.\")") &&
        addBlockersSummary.contains("DesignSystem.Colors.backgroundCard") &&
        addBlockersSummary.contains("DesignSystem.Colors.borderSubtle") &&
        addBlockersSummary.contains("DesignSystem.Colors.textPrimary") &&
        !addBlockersSummary.contains("LinearGradient") &&
        !addBlockersSummary.contains("Image(systemName: \"lock\")") &&
        !focus.contains("title: \"No apps yet\"") &&
        !focus.contains("title: \"No websites yet\"") &&
        !addBlockersSummary.contains(".foregroundStyle(.white)") &&
        !addBlockersSummary.contains("DesignSystem.Colors.info.opacity(0.90)") &&
        !focus.contains("Color(hex: editedMode.effectiveGradient.secondaryHex).opacity(0.92)") &&
        !focus.contains("Apps, categories, or websites"),
    "The Add Blockers destination must stay plain-language and buyer-friendly while preserving local apps versus synced websites in the calmer paper shell."
)

try require(
    focus.contains("shouldShowAddBlockersPrimary ? \"Next\" : \"Set\"") &&
        focus.contains("return \"Choose what to block.\"") &&
        focus.contains("return \"\\(compactDuration(selectedDuration)) session.\"") &&
        focus.contains("return \"Start Focus\""),
    "Focus must keep simple start copy after setup while making the empty first launch setup-led."
)

let timerBelowRingContent = try section(
    focus,
    from: "private var timerBelowRingContent: some View",
    to: "    // MARK: - Schedule Below Ring Content"
)
try require(
    timerBelowRingContent.contains("if isTimerActive") &&
        timerBelowRingContent.contains("blockingPreview") &&
        !timerBelowRingContent.contains("modeSelector") &&
        !focus.contains("modeSelector\n                sessionPreflightPanel"),
    "The empty and prepared first viewport must avoid duplicate lower blocklist, mode grid, and preflight panels under the floating tab bar."
)

try require(
    !setupHero.contains("ReFocusHeroObject(size: 108, isActive: false)") &&
        setupHero.contains("Text(remainingTimeString)") &&
        setupHero.contains("Text(focusHeroLine)") &&
        setupHero.contains("actionButton") &&
        !setupHero.contains("focusSetupWebsiteListRow") &&
        !setupHero.contains("Text(\"Websites\")") &&
        !setupHero.contains("subtitle: \"Add sites here. Open Mac for the same list.\""),
    "The empty Focus first viewport must stay simple: one timer line, one setup line, one action, no decorative center object, and no cross-device tutorial row."
)

try require(
    mobbinReferences.contains("First Launch Add Blockers Primary") &&
        mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
        mobbinReferences.contains("https://mobbin.com/screens/02ccc6e4-7831-4ebf-af0c-5c8e4e5e901a") &&
        mobbinReferences.contains("https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a") &&
        mobbinReferences.contains("https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac") &&
        mobbinReferences.contains("https://mobbin.com/screens/42c77c83-ef4f-4b95-8cbe-176270918860"),
    "MOBBIN_REFERENCES.md must record the Opal and WhatsApp first-launch setup/clearance/editor references."
)

try require(
    designQA.contains("First Launch Add Blockers Primary") &&
        designQA.contains("/tmp/refocus-onboarding-first-launch-before.png") &&
        designQA.contains("/tmp/refocus-first-launch-add-blockers-after.png") &&
        designQA.contains("/tmp/refocus-first-launch-tab-clearance-after.png") &&
        designQA.contains("/tmp/refocus-quick-block-editor-friendly.png") &&
        designQA.contains("/tmp/refocus-add-blockers-shared-list-final.png"),
    "DESIGN_QA.md must record before/after screenshot evidence for the first-launch setup action."
)

try require(
    developmentStatus.contains("First Launch Add Blockers Primary") &&
        developmentStatus.contains("VerifyFirstLaunchAddBlockersPrimaryContract.swift"),
    "DEVELOPMENT_STATUS.md must record the first-launch Add Blockers implementation and verifier."
)

print("First-launch Add Blockers primary verified: empty Focus opens blocker setup before offering one-tap Start Focus.")
