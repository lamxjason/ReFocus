import Foundation

enum AppIconFirstSelectionSurfaceContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/opal-calm-apps-simplification-20260625/iphone17-apps-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AppIconFirstSelectionSurfaceContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw AppIconFirstSelectionSurfaceContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AppIconFirstSelectionSurfaceContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw AppIconFirstSelectionSurfaceContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw AppIconFirstSelectionSurfaceContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let tokenRow = try section(
        removalRail,
        from: "private func tokenRow<IconContent: View",
        to: "\n    }\n}\n#endif"
    )

    try requireFile(screenshotPath)

    try require(
        blocksOverview.contains("private var appsSetupCard: some View") &&
            blocksOverview.contains("private var appsInlineAction: some View") &&
            blocksOverview.contains("Text(\"iPhone apps\")") &&
            blocksOverview.contains("Text(appsInlineActionTitle)") &&
            blocksOverview.contains("return \"Blocked during Focus.\"") &&
            blocksOverview.contains("return blockEnforcementManager.localAppSelection.hasSelections ? \"Change\" : \"Choose\"") &&
            blocksOverview.contains("if blockEnforcementManager.isScreenTimeAuthorized &&") &&
            blocksOverview.contains("AppSelectionRemovalRail(") &&
            !blocksOverview.contains("Screen Time permission opens first.") &&
            !blocksOverview.contains("Pick distracting apps.") &&
            !blocksOverview.contains("Choose apps or categories") &&
            !blocksOverview.contains("private var appsIconPreviewCard: some View") &&
            !blocksOverview.contains("Text(\"Apps stay on iPhone.\")") &&
            !blocksOverview.contains("Selected app icons appear here after choosing.") &&
            !blocksOverview.contains("private var appsPlaceholderMark: some View") &&
            !blocksOverview.contains("Text(\"App icons appear here\")") &&
            !blocksOverview.contains("Text(\"Choose apps, then remove them here.\")") &&
            !blocksOverview.contains("private var appsPlaceholderIconStack: some View") &&
            !blocksOverview.contains("ForEach(0..<3, id: \\.self)") &&
            !blocksOverview.contains("private var appsPlaceholderDomains: [String]") &&
            !blocksOverview.contains("WebsiteFavicon(domain: domain, size: 30, style: .standard)") &&
            !blocksOverview.contains("Text(\"No apps selected\")") &&
            !blocksOverview.contains("message.fill") &&
            !blocksOverview.contains("play.rectangle.fill") &&
            !blocksOverview.contains("camera.fill") &&
            !blocksOverview.contains("private var emptyAppsRow: some View"),
        "The empty Apps surface must stay action-led with one setup card, no duplicate placeholder row, no fake website favicons, and no self-describing placeholder copy."
    )

    try require(
        removalRail.contains("Label(token)") &&
            removalRail.contains(".labelStyle(.iconOnly)") &&
            removalRail.contains(".labelStyle(.titleOnly)") &&
            tokenRow.contains("icon()") &&
            tokenRow.contains("title()") &&
            tokenRow.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
            tokenRow.range(of: "icon()")!.lowerBound < tokenRow.range(of: "title()")!.lowerBound &&
            tokenRow.range(of: "title()")!.lowerBound < tokenRow.range(of: "Image(systemName: ReFocusIconography.AppSelection.removeTarget)")!.lowerBound &&
            tokenRow.contains(".accessibilityLabel(\"Deselect\")"),
        "Selected Screen Time rows must put the real app/category/domain token icon first, then the target title, then a clean accessible deselect control."
    )

    try require(
        !removalRail.contains("struct ScreenTimeTargetIconStack: View") &&
            !blocksOverview.contains("ScreenTimeTargetIconStack(") &&
            !focusModes.contains("ScreenTimeTargetIconStack(") &&
            !focusSession.contains("ScreenTimeTargetIconStack(") &&
            !scheduleEditor.contains("ScreenTimeTargetIconStack(") &&
            focusSession.contains("ReFocusScreenTimeTargetIcon(") &&
            !focusSession.contains("focusSummaryTokenIcon") &&
            !focusSession.contains("HStack(spacing: -max(6, iconSize * 0.24))") &&
            scheduleEditor.contains("private var appBlockingLeadingIcon: some View") &&
            !focusSession.contains("Generic icon when only categories selected"),
        "Summary surfaces must not restore the old overlapping Screen Time icon stack; real token labels belong in selected rows while summaries collapse to one native icon plus count."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Apps Opal Calm Quiet Block List") &&
                ledger.contains("VerifyAppIconFirstSelectionSurfaceContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf") &&
                ledger.contains("https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33") &&
                ledger.contains("one primary action") &&
                ledger.contains("token icon, target title, compact remove icon"),
            "All ledgers must record the Opal/Calm Apps icon surface pass with screenshot evidence."
        )
    }

    print("App icon-first selection surface verified: empty Apps is one action-led setup card, selected rows start with native token labels, and evidence is ledgered.")
} catch {
    let message = "App icon-first selection surface verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
