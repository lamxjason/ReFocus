import Foundation

enum BlockingSelectedAppIconPolishContractError: Error, CustomStringConvertible {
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
        throw BlockingSelectedAppIconPolishContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockingSelectedAppIconPolishContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw BlockingSelectedAppIconPolishContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw BlockingSelectedAppIconPolishContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let railHeader = try section(
        removalRail,
        from: "HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {",
        to: "Button(role: .destructive)"
    )
    let quickAppPolicy = try section(
        focusSession,
        from: "private var appPolicySection: some View",
        to: "private var websitePolicySection: some View"
    )
    let pickerHeader = try section(
        macApps,
        from: "private var pickerHeader: some View",
        to: "private var searchAndStatus: some View"
    )
    let pickerRow = try section(
        macApps,
        from: "struct AppPickerRowView: View",
        to: "#Preview"
    )

    try require(
        railHeader.contains("Text(\"Selected blockers\")") &&
            railHeader.contains("Text(selectionBreakdown)") &&
            removalRail.contains("Text(\"Clear all\")") &&
            removalRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
            removalRail.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
            !removalRail.contains("Label(\"Remove\", systemImage: ReFocusIconography.AppSelection.removeTarget)") &&
            removalRail.contains(".frame(minHeight: 52)") &&
            !railHeader.contains("ReFocusTargetSummaryMark(") &&
            !railHeader.contains("ScreenTimeTargetIconStack(") &&
            railHeader.range(of: "Text(\"Selected blockers\")")!.lowerBound < railHeader.range(of: "Text(selectionBreakdown)")!.lowerBound,
        "Selected blockers rail must keep the header text/action only so selected app icons are not repeated above the rows."
    )

    try require(
        quickAppPolicy.contains("private var appPolicyLeadingIcon: some View") &&
            quickAppPolicy.contains("selectedScreenTimeTargetIcon(size: 42)") &&
            quickAppPolicy.contains("private func selectedScreenTimeTargetIcon(size: CGFloat) -> some View") &&
            quickAppPolicy.contains("Label(token)\n                .labelStyle(.iconOnly)") &&
            quickAppPolicy.contains("Image(systemName: \"plus\")") &&
            !quickAppPolicy.contains("Image(systemName: localScreenTimeTargetCount > 0 ? \"slider.horizontal.3\" : \"plus\")"),
        "Quick blocker editing must lead selected apps/categories with a real native token icon and keep plus as the empty fallback."
    )

    try require(
        pickerHeader.contains("private var pickerHeaderIcon: some View") &&
            pickerHeader.contains("ReFocusTargetSummaryMark(") &&
            pickerHeader.contains("count: appBlocker.blockedApps.count") &&
            pickerHeader.contains("ReFocusTargetMark(") &&
            pickerHeader.contains("kind: .apps") &&
            !pickerHeader.contains("MacAppIconStack(") &&
            !pickerHeader.contains("Image(systemName: \"app.badge.fill\")"),
        "Mac app picker header must use one clean selected-app count mark instead of a repeated app-icon pile."
    )

    try require(
        pickerRow.contains("private var appIdentityIcon: some View") &&
            pickerRow.contains("private var appIdentityArtwork: some View") &&
            pickerRow.contains("Image(nsImage: icon)") &&
            !pickerRow.contains("selectedAppIconBadge") &&
            !pickerRow.contains("private func statusBadge") &&
            !pickerRow.contains("statusBadge(\"Selected\"") &&
            !pickerRow.contains(".overlay(alignment: .leading)") &&
            !pickerRow.contains("Text(\"Remove\")") &&
            !pickerRow.contains("background(Color.white.opacity") &&
            !pickerRow.contains("clipShape(RoundedRectangle(cornerRadius: 8") &&
            !pickerRow.contains("strokeBorder(DesignSystem.Colors.borderSubtle") &&
            !pickerRow.contains(".opacity(isBlocked ? 0.5 : 1)"),
        "Mac app picker rows must keep real app icons fully visible with one trailing plus/check action, not selected badges, colored rails, or bordered artwork."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Blocking Selected App Icon Polish") &&
                ledger.contains("VerifyBlockingSelectedAppIconPolishContract.swift") &&
                ledger.contains("https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9") &&
                ledger.contains("https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d") &&
                ledger.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
                ledger.contains("https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e"),
            "Design, status, Mobbin, and physical QA ledgers must record the icon-first selected-app polish pass."
        )
    }

    print("Blocking selected-app icon polish verified: summaries avoid repeated icon stacks, selected rows keep real target icons, and selected state stays secondary.")
} catch {
    let message = "Blocking selected-app icon polish verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
