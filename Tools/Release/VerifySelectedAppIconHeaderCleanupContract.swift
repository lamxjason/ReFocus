import Foundation

enum SelectedAppIconHeaderCleanupContractError: Error, CustomStringConvertible {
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
        throw SelectedAppIconHeaderCleanupContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SelectedAppIconHeaderCleanupContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SelectedAppIconHeaderCleanupContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw SelectedAppIconHeaderCleanupContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let railHeader = try section(
        removalRail,
        from: "HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {",
        to: "Button(role: .destructive)"
    )
    let tokenIconContainer = try section(
        removalRail,
        from: "icon()\n                .frame(width: 36, height: 36)",
        to: "title()"
    )
    let quickAppLeadingIcon = try section(
        focusSession,
        from: "private var appPolicyLeadingIcon: some View",
        to: "private var websitePolicySection: some View"
    )

    try require(
        railHeader.contains("Text(\"Selected blockers\")") &&
        railHeader.contains("Text(selectionBreakdown)") &&
        removalRail.contains("Text(\"Clear all\")") &&
        removalRail.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
        !railHeader.contains("ReFocusTargetSummaryMark(") &&
        !railHeader.contains("Text(\"Selected apps\")") &&
        !railHeader.contains("ScreenTimeTargetIconStack("),
        "Selected blockers header must stay text/action only instead of adding a generic app-count badge above native app icons."
    )

    try require(
        removalRail.contains(".labelStyle(.iconOnly)") &&
            removalRail.contains(".labelStyle(.titleOnly)") &&
            tokenIconContainer.contains(".frame(width: 36, height: 36)") &&
            !tokenIconContainer.contains("strokeBorder") &&
            !tokenIconContainer.contains("clipShape") &&
            !tokenIconContainer.contains("Color.white.opacity"),
        "Selected token rows must keep native Screen Time app/category/web icons bare inside a stable slot."
    )

    try require(
        quickAppLeadingIcon.contains("selectedScreenTimeTargetIcon(size: 42)") &&
            quickAppLeadingIcon.contains("private func selectedScreenTimeTargetIcon(size: CGFloat) -> some View") &&
            quickAppLeadingIcon.contains("Label(token)\n                .labelStyle(.iconOnly)") &&
            quickAppLeadingIcon.contains("appTokens.first") &&
            quickAppLeadingIcon.contains("categoryTokens.first") &&
            quickAppLeadingIcon.contains("appSelection.webDomainTokens.first") &&
            !quickAppLeadingIcon.contains("ReFocusTargetSummaryMark("),
        "Quick block selected-app entry must lead with the first native token icon instead of the generic selected-app count mark."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Selected App Icon Header Cleanup") &&
                ledger.contains("VerifySelectedAppIconHeaderCleanupContract.swift") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/57df3f70-da5e-419e-8db6-f986762c73b2"),
            "Design, status, Mobbin, and physical QA ledgers must record the selected app icon header cleanup with fresh Opal references."
        )
    }

    try require(
        physicalQA.contains("real selected iPhone app icons") &&
            physicalQA.contains("signed physical-device Screen Time QA"),
        "Physical QA must keep the real selected iPhone app icon proof boundary explicit."
    )

    print("Selected app icon header cleanup verified: selected headers are text/action only, rows keep native app icons bare, and quick editing leads with real token artwork.")
} catch {
    let message = "Selected app icon header cleanup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
