import Foundation

enum AppSelectionEditingContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected app-selection editing contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AppSelectionEditingContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw AppSelectionEditingContractError.missingPattern(message)
    }
}

func body(of marker: String, in source: String) -> String {
    guard let markerRange = source.range(of: marker),
          let openingBrace = source[markerRange.upperBound...].firstIndex(of: "{") else {
        return ""
    }

    var depth = 0
    var bodyStart: String.Index?
    var index = openingBrace

    while index < source.endIndex {
        let character = source[index]
        if character == "{" {
            depth += 1
            if depth == 1 {
                bodyStart = source.index(after: index)
            }
        } else if character == "}" {
            depth -= 1
            if depth == 0, let bodyStart {
                return String(source[bodyStart..<index])
            }
        }

        index = source.index(after: index)
    }

    return ""
}

func run() throws {
    let removalRail = try contents(of: "ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    func section(_ text: String, from start: String, to end: String) throws -> String {
        guard let startRange = text.range(of: start) else {
            throw AppSelectionEditingContractError.missingPattern("Missing section start: \(start)")
        }

        let rest = text[startRange.lowerBound..<text.endIndex]
        guard let endRange = rest.range(of: end) else {
            throw AppSelectionEditingContractError.missingPattern("Missing section end after \(start): \(end)")
        }

        return String(rest[..<endRange.lowerBound])
    }

    _ = try section(
        removalRail,
        from: "private func tokenRow<IconContent: View, TitleContent: View>",
        to: "\n    }\n}\n#endif"
    )

    try require(
        removalRail.contains("struct AppSelectionRemovalRail: View") &&
        removalRail.contains("let onClearAll: () -> Void") &&
        removalRail.contains("let onRemoveApplication: (ApplicationToken) -> Void") &&
        removalRail.contains("let onRemoveCategory: (ActivityCategoryToken) -> Void") &&
        removalRail.contains("let onRemoveWebDomain: (WebDomainToken) -> Void") &&
        removalRail.contains("Text(\"Selected blockers\")") &&
        !removalRail.contains("Text(\"Selected apps\")") &&
        removalRail.contains("selectionBreakdown") &&
        removalRail.contains("tokenGroup(title: \"Apps\"") &&
        removalRail.contains("tokenGroup(title: \"Categories\"") &&
        removalRail.contains("tokenGroup(title: \"Sites\"") &&
        removalRail.contains("private func tokenRow<IconContent: View, TitleContent: View>") &&
        removalRail.contains(".labelStyle(.iconOnly)") &&
        removalRail.contains(".labelStyle(.titleOnly)") &&
        removalRail.contains("icon()") &&
        removalRail.contains("title()") &&
        removalRail.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
        !removalRail.contains("Label(\"Remove\", systemImage: ReFocusIconography.AppSelection.removeTarget)") &&
        !removalRail.contains(".labelStyle(.titleAndIcon)") &&
        removalRail.contains(".frame(minHeight: 52)") &&
        removalRail.contains("Text(\"Clear all\")") &&
        removalRail.contains(".frame(minHeight: 34)") &&
        removalRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
        removalRail.contains("onClearAll()") &&
        removalRail.contains("Deselect selected app") &&
        removalRail.contains("Deselect selected category") &&
        removalRail.contains("Deselect selected website") &&
        removalRail.contains("Button(role: .destructive)") &&
        removalRail.contains(".contentShape(Rectangle())") &&
        removalRail.contains("ReFocusIconography.AppSelection.removeTarget"),
        "Selected Screen Time tokens must render as grouped, named, icon-led blocker rows with bare trailing deselect actions and an inline clear-all action."
    )

    let blocksOverview = try contents(of: "ReFocus/Features/Apps/BlocksOverviewView.swift")
    try require(
        blocksOverview.contains("private func clearAppSelection()") &&
        blocksOverview.contains("AppSelectionRemovalRail(") &&
        blocksOverview.contains("onClearAll: clearAppSelection") &&
        blocksOverview.contains("private func removeApplicationToken(_ token: ApplicationToken)") &&
        blocksOverview.contains("private func removeCategoryToken(_ token: ActivityCategoryToken)") &&
        blocksOverview.contains("private func removeWebDomainToken(_ token: WebDomainToken)") &&
        blocksOverview.contains("private func persistAppSelection(_ selection: FamilyActivitySelection)") &&
        blocksOverview.contains("blockEnforcementManager.updateAppSelection(LocalAppSelection(selection: selection, lastModified: Date()))") &&
        blocksOverview.contains(".screenTimeTokenIdentityCommitGate(") &&
        blocksOverview.contains("mode: .persistGlobalHosts") &&
        !blocksOverview.contains("applyTokenIdentityProbe("),
        "The global iOS app-selection screen must offer an explicit clear-all path that updates persisted Screen Time selections, and must not persist identity hosts from a live picker probe."
    )

    let onboarding = try contents(of: "ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    try require(
        onboarding.contains(".screenTimeTokenIdentityCommitGate(") &&
        onboarding.contains("mode: .persistGlobalHosts") &&
        !onboarding.contains("applyTokenIdentityProbe("),
        "First-run must use the same picker commit gate and must not persist identity hosts from a live probe."
    )

    let tokenProbe = try contents(of: "ReFocus/Platform/iOS/ScreenTimeTokenDisplayNameReader.swift")
    try require(
        tokenProbe.contains("struct ScreenTimeTokenIdentityCommitGate: ViewModifier") &&
        tokenProbe.contains("contextAlreadyCommitted: true") &&
        tokenProbe.contains("discardUncommittedTokenIdentityHosts") &&
        tokenProbe.contains("commitStagedTokenIdentityProbe") &&
        tokenProbe.contains("if pickerIsPresented") &&
        tokenProbe.contains("return"),
        "The Screen Time identity gate must stage titles while the picker is open and persist or discard only after dismiss."
    )

    let enforcement = try contents(of: "ReFocus/Core/Managers/BlockEnforcementManager.swift")
    try require(
        enforcement.contains("func discardUncommittedTokenIdentityHosts(") &&
        !body(of: "func updateAppSelection(_ selection: LocalAppSelection)", in: enforcement)
            .contains("syncKnownIdentitiesFromScreenTimeSelection"),
        "Saving Screen Time tokens must not write catalog hosts until the picker context is committed."
    )

    let focusModes = try contents(of: "ReFocus/Features/FocusModes/FocusModesView.swift")
    try require(
        focusModes.contains("private func clearAppSelection()") &&
        focusModes.contains("AppSelectionRemovalRail(") &&
        focusModes.contains("onClearAll: clearAppSelection") &&
        focusModes.contains("private func removeApplicationToken(_ token: ApplicationToken)") &&
        focusModes.contains("private func removeCategoryToken(_ token: ActivityCategoryToken)") &&
        focusModes.contains("private func removeWebDomainToken(_ token: WebDomainToken)") &&
        focusModes.contains("selection.applicationTokens.remove(token)") &&
        focusModes.contains("selection.categoryTokens.remove(token)") &&
        focusModes.contains("selection.webDomainTokens.remove(token)") &&
        focusModes.contains("appSelection = FamilyActivitySelection()") &&
        focusModes.contains("mode: .stageTitlesOnly") &&
        !focusModes.contains("applyTokenIdentityProbe("),
        "Focus-mode editing must offer an explicit clear-all path for Screen Time selections and must not persist identity hosts before Save."
    )

    let focusSession = try contents(of: "ReFocus/Features/Timer/FocusSessionView.swift")
    try require(
        focusSession.contains("private func clearAppSelection()") &&
        focusSession.contains("AppSelectionRemovalRail(") &&
        focusSession.contains("onClearAll: clearAppSelection") &&
        focusSession.contains("private func removeApplicationToken(_ token: ApplicationToken)") &&
        focusSession.contains("private func removeCategoryToken(_ token: ActivityCategoryToken)") &&
        focusSession.contains("private func removeWebDomainToken(_ token: WebDomainToken)") &&
        focusSession.contains("editedMode.setAppSelection(selection)") &&
        focusSession.contains("editedMode.setAppSelection(FamilyActivitySelection())") &&
        focusSession.contains("mode: .stageTitlesOnly") &&
        !focusSession.contains("applyTokenIdentityProbe("),
        "Quick block editing must offer an explicit clear-all path for Screen Time selections and must not persist identity hosts before Save."
    )

    let scheduleEditor = try contents(of: "ReFocus/Features/Timer/ScheduleEditorView.swift")
    try require(
        scheduleEditor.contains("private func clearAppSelection()") &&
        scheduleEditor.contains("AppSelectionRemovalRail(") &&
        scheduleEditor.contains("onClearAll: clearAppSelection") &&
        scheduleEditor.contains("private func removeApplicationToken(_ token: ApplicationToken)") &&
        scheduleEditor.contains("private func removeCategoryToken(_ token: ActivityCategoryToken)") &&
        scheduleEditor.contains("private func removeWebDomainToken(_ token: WebDomainToken)") &&
        scheduleEditor.contains("private func updateAppSelection(_ selection: FamilyActivitySelection)") &&
        scheduleEditor.contains("familyActivitySelection = FamilyActivitySelection()") &&
        scheduleEditor.contains("mode: .stageTitlesOnly") &&
        !scheduleEditor.contains("applyTokenIdentityProbe("),
        "Schedule editing must offer an explicit clear-all path for Screen Time selections and must not persist identity hosts before Save."
    )

    print("App selection editing contract verified: iOS Screen Time selections render as grouped icon-led blocker rows with visible Deselect and Clear all actions on every app-picking surface.")
}

do {
    try run()
} catch {
    let message = "App selection editing contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
