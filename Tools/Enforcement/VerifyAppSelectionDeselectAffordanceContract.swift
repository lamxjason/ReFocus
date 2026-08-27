import Foundation

enum AppSelectionDeselectAffordanceContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing app-selection deselect affordance contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AppSelectionDeselectAffordanceContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw AppSelectionDeselectAffordanceContractError.missingPattern(message)
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw AppSelectionDeselectAffordanceContractError.missingPattern("Missing section start: \(startToken)")
    }

    guard let end = text.range(of: endToken, range: startRange.upperBound..<text.endIndex)?.lowerBound else {
        throw AppSelectionDeselectAffordanceContractError.missingPattern("Missing section end after \(startToken): \(endToken)")
    }

    return String(text[startRange.lowerBound..<end])
}

func requireAppearsBefore(_ text: String, _ firstToken: String, _ secondToken: String, _ message: String) throws {
    guard let first = text.range(of: firstToken) else {
        throw AppSelectionDeselectAffordanceContractError.missingPattern("Missing first ordering token: \(firstToken)")
    }

    guard let second = text.range(of: secondToken) else {
        throw AppSelectionDeselectAffordanceContractError.missingPattern("Missing second ordering token: \(secondToken)")
    }

    try require(first.lowerBound < second.lowerBound, message)
}

func run() throws {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    try require(
        iconography.contains("enum AppSelection") &&
        iconography.contains("static let removeTarget = \"minus.circle.fill\"") &&
        !iconography.contains("static let editTargets = \"slider.horizontal.3\"") &&
        !iconography.contains("static let clearTargets = \"xmark\""),
        "App-selection deselect uses the live remove mark; leftover unused tokens stay deleted."
    )

    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    try require(
        removalRail.contains("Text(\"Selected blockers\")") &&
        removalRail.contains("Text(\"Clear all\")") &&
        removalRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
        removalRail.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
        !removalRail.contains("Label(\"Remove\", systemImage: ReFocusIconography.AppSelection.removeTarget)") &&
        removalRail.contains(".accessibilityHint(\"Removes this blocker from the local Screen Time selection.\")") &&
        !removalRail.contains("Text(\"Selected apps\")") &&
        removalRail.contains(".frame(minHeight: 52)"),
        "The shared selected-token editor must use simple blocker-list copy, real token icons, a clear-all header action, and bare trailing deselect controls."
    )

    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    try require(
        blocksOverview.contains("return \"\\(blockEnforcementManager.localAppSelection.totalCount) selected\"") &&
        blocksOverview.contains("return \"Choose\"") &&
        blocksOverview.contains("showingPicker = true") &&
        blocksOverview.contains("return blockEnforcementManager.localAppSelection.hasSelections ? \"Change\" : \"Choose\"") &&
        blocksOverview.contains(".lineLimit(2)") &&
        blocksOverview.contains(".minimumScaleFactor(0.72)") &&
        !blocksOverview.contains("value: \"iPhone\"") &&
        !blocksOverview.contains("value: \"Mac and iPhone\"") &&
        !blocksOverview.contains("private var appsScopeStrip: some View") &&
        !blocksOverview.contains("private func appScopePill") &&
        !blocksOverview.contains("private var appsIconPreviewCard: some View") &&
        !blocksOverview.contains("private var sharedWebsiteBoundaryRow: some View") &&
        blocksOverview.contains("blockEnforcementManager.localAppSelection.hasSelections ? \"Change blockers. Deselect below.\" : \"Choose apps to block during Focus.\"") &&
        !blocksOverview.contains("Screen Time permission opens first.") &&
        !blocksOverview.contains("Pick distracting apps.") &&
        !blocksOverview.contains("Choose apps or categories"),
        "The global app-selection screen must make deselection visible in the selected-state primary action and accessibility label without restoring the old scope badges."
    )

    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let focusModeEditor = try section(
        focusModes,
        from: "struct FocusModeEditorView: View",
        to: "#Preview"
    )
    let focusModeEditorBody = try section(
        focusModeEditor,
        from: "var body: some View",
        to: ".confirmationDialog(\"Delete this mode?\""
    )
    try requireAppearsBefore(
        focusModeEditorBody,
        "Text(\"Apps\")",
        "Text(\"Websites\")",
        "Focus-mode editing must show Apps before Websites."
    )
    try require(
        focusModes.contains("private var localScreenTimeTargetCount: Int") &&
        focusModes.contains("appSelection.applicationTokens.count +") &&
        focusModes.contains("appSelection.categoryTokens.count +") &&
        focusModes.contains("appSelection.webDomainTokens.count") &&
            focusModes.contains("Text(\"Apps\")") &&
            focusModes.contains("Text(\"Websites\")") &&
            focusModes.contains("Text(hasAppSelection ? \"Change apps\" : \"Choose apps\")") &&
            focusModes.contains("Text(hasAppSelection ? \"\\(localScreenTimeTargetCount) selected. Deselect below.\" : \"Only iPhone.\")") &&
            focusModes.contains("ReFocusTargetMark(kind: .apps, size: 34, tint: modeColor)") &&
            focusModes.contains(".accessibilityLabel(hasAppSelection ? \"Change \\(localScreenTimeTargetCount) selected blockers. Deselect items below.\" : \"Choose apps for this routine\")") &&
            !focusModes.contains("private var routineStyleSection: some View") &&
            !focusModes.contains("private var previewCard: some View") &&
            !focusModes.contains("private var strictModeSection: some View") &&
            !focusModes.contains("Add sites for Mac and iPhone.") &&
            !focusModes.contains("Text(\"BLOCK APPS\")") &&
            !focusModes.contains("Text(hasAppSelection ? \"Change blockers\" : \"Select blockers\")") &&
            !focusModes.contains("No blockers selected") &&
            !focusModeEditorBody.contains("previewCard") &&
            !focusModeEditorBody.contains("Text(\"ICON\")") &&
            !focusModes.contains("Image(systemName: \"app.badge\")"),
        "Focus-mode editing is name, duration, and blocks. No style gallery, preview card, or leftover lock section."
    )

    let quickBlockEditor = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    try require(
        quickBlockEditor.contains("private var localScreenTimeTargetCount: Int") &&
        quickBlockEditor.contains("appSelection.applicationTokens.count +") &&
        quickBlockEditor.contains("appSelection.categoryTokens.count +") &&
        quickBlockEditor.contains("appSelection.webDomainTokens.count") &&
        quickBlockEditor.contains("metricPill(count: localScreenTimeTargetCount, title: \"apps\")") &&
        quickBlockEditor.contains("quickBlockAppMetricIcon") &&
        quickBlockEditor.contains("Text(localScreenTimeTargetCount > 0 ? \"Change apps\" : \"Choose apps\")") &&
        quickBlockEditor.contains("Text(localScreenTimeTargetCount > 0 ? \"\\(localScreenTimeTargetCount) selected. Deselect below.\" : \"Only iPhone.\")") &&
        quickBlockEditor.contains(".accessibilityLabel(localScreenTimeTargetCount > 0 ? \"Change \\(localScreenTimeTargetCount) selected blockers. Deselect items below.\" : \"Choose apps for this routine\")"),
        "Quick block editing must expose deselection through its primary selected-state action and count every Screen Time token type."
    )

    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let scheduleEditorBody = try section(
        scheduleEditor,
        from: "var body: some View",
        to: ".navigationTitle(isEditing ? \"Edit Schedule\" : \"New Schedule\")"
    )
    try requireAppearsBefore(
        scheduleEditorBody,
        "appBlockingSection",
        "scheduleStyleSection",
        "Schedule editing must show Apps before optional style controls."
    )
    try requireAppearsBefore(
        scheduleEditorBody,
        "websiteBlockingSection",
        "scheduleStyleSection",
        "Schedule editing must show Websites before optional style controls."
    )
    let scheduleAppBlockingSection = try section(
        scheduleEditor,
        from: "private var appBlockingSection: some View",
        to: "private var appBlockingLeadingIcon: some View"
    )
    let scheduleDurationPreview = try section(
        scheduleEditor,
        from: "private var durationPreview: some View",
        to: "private var daysDescription: String"
    )
    try require(
        scheduleEditor.contains("private var localScreenTimeTargetCount: Int") &&
        scheduleEditor.contains("familyActivitySelection.applicationTokens.count +") &&
        scheduleEditor.contains("familyActivitySelection.categoryTokens.count +") &&
        scheduleEditor.contains("familyActivitySelection.webDomainTokens.count") &&
        scheduleEditor.contains("private var appBlockingButtonTitle: String") &&
        scheduleEditor.contains("hasAppSelection ? \"Change apps\" : \"Choose apps\"") &&
        scheduleEditor.contains("Text(appBlockingButtonTitle)") &&
        scheduleEditor.contains("Text(\"\\(localScreenTimeTargetCount) selected. Deselect below.\")") &&
        scheduleEditor.contains("Text(\"Only iPhone.\")") &&
        scheduleEditor.contains("ReFocusTargetMark(kind: .apps, size: 34, tint: selectedColor)") &&
        scheduleEditor.contains("private var appBlockingButtonAccessibilityLabel: String") &&
        scheduleEditor.contains("hasAppSelection ? \"Change \\(localScreenTimeTargetCount) selected blockers. Deselect items below.\" : \"Choose apps for this schedule\"") &&
        scheduleEditor.contains(".accessibilityLabel(appBlockingButtonAccessibilityLabel)") &&
        scheduleEditor.contains("private var scheduleStyleSection: some View") &&
        scheduleEditor.contains("DisclosureGroup(isExpanded: $showingStyleControls)") &&
        scheduleEditor.contains("private var selectedColor: Color {\n        DesignSystem.Colors.brand") &&
        !scheduleAppBlockingSection.contains("strokeBorder(DesignSystem.Colors.border, lineWidth: 1)") &&
        !scheduleEditorBody.contains("editorSummaryCard") &&
        !scheduleEditorBody.contains("durationPreview") &&
        !scheduleEditorBody.contains("COLOR THEME") &&
        !scheduleEditorBody.contains("Gradient overlay matching selected color") &&
        !scheduleDurationPreview.contains("selectedGradient.primaryHex") &&
        !scheduleDurationPreview.contains("selectedGradient.secondaryHex") &&
        !scheduleEditor.contains("Text(\"BLOCK APPS\")") &&
        !scheduleEditor.contains("No blockers selected") &&
        !scheduleEditor.contains("Image(systemName: \"app.badge\")"),
        "Schedule editing must expose deselection through its primary selected-state action with plain Apps / Choose apps / Only iPhone copy and clean borderless app icons."
    )

    let contentView = try source("ReFocus/App/ContentView.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let sidebarButton = try section(
        contentView,
        from: "struct SidebarButton: View",
        to: "#endif"
    )
    try require(
        !designSystem.contains("borderFocused") &&
            designSystem.contains("static let textMuted") &&
            designSystem.contains("static let textTertiary") &&
            designSystem.contains("static let background") &&
            designSystem.contains("static let backgroundElevated") &&
            designSystem.contains("static let backgroundCard") &&
            !designSystem.contains("static let accentGradient"),
        "Leftover unused borderFocused stays deleted. Live DesignSystem textMuted / textTertiary / background / elevated / card stay."
    )
    try require(
        sidebarButton.contains("ReFocusTabMark(kind: .focus") &&
            sidebarButton.contains("ReFocusTargetMark(kind: .apps") &&
            sidebarButton.contains("ReFocusTargetMark(kind: .websites") &&
            !sidebarButton.contains("private func sidebarSystemMark") &&
            !sidebarButton.contains("RoundedRectangle(cornerRadius: 7, style: .continuous)") &&
            !sidebarButton.contains("strokeBorder(tint.opacity") &&
            !sidebarButton.contains("borderFocused"),
        "The macOS sidebar must use the same bare navigation marks as the product instead of bordered mini app-icon tiles. Leftover unused borderFocused stays deleted."
    )

    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        mobbinReferences.contains("App Selection Change Remove Simplicity") &&
        mobbinReferences.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
        mobbinReferences.contains("https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9") &&
        mobbinReferences.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
        mobbinReferences.contains("Apps Opal Calm Quiet Block List") &&
        mobbinReferences.contains("https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf") &&
        mobbinReferences.contains("https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33"),
        "Mobbin references must record the closer Opal selected-blocker list, selected-row patterns, and Opal/Calm empty Apps simplification."
    )

    try require(
        designQA.contains("App Selection Change Remove Simplicity") &&
        designQA.contains("Selected") &&
        designQA.contains("Deselect all") &&
        designQA.contains("VerifyAppSelectionDeselectAffordanceContract.swift"),
        "Design QA must record the simpler selected-blocker removal guard."
    )

    try require(
        developmentStatus.contains("Routine App Editor Plain Language") &&
        developmentStatus.contains("Change apps") &&
        developmentStatus.contains("VerifyAppSelectionDeselectAffordanceContract.swift"),
        "Development status must record the routine/schedule app editor plain-language follow-up."
    )

    print("App selection deselect contract verified: selected-state buttons and rows clearly offer Change, Deselect, and Clear all across every app-picking surface.")
}

do {
    try run()
} catch {
    let message = "App selection deselect affordance contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
