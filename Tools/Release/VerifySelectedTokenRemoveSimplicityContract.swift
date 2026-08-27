import Foundation

enum SelectedTokenRemoveSimplicityContractError: Error, CustomStringConvertible {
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
        throw SelectedTokenRemoveSimplicityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SelectedTokenRemoveSimplicityContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw SelectedTokenRemoveSimplicityContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SelectedTokenRemoveSimplicityContractError.violation(message)
    }
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let header = try section(
        removalRail,
        from: "HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {",
        to: "VStack(alignment: .leading, spacing: 0) {"
    )
    let groupHeader = try section(
        removalRail,
        from: "private func tokenGroup<Token: Hashable, RowContent: View>",
        to: "private func appRow"
    )
    let tokenRow = try section(
        removalRail,
        from: "private func tokenRow<IconContent: View, TitleContent: View>",
        to: "\n    }\n}\n#endif"
    )

    try require(
        iconography.contains("static let removeTarget = \"minus.circle.fill\"") &&
            !iconography.contains("static let clearTargets = \"xmark\""),
        "Selected-token removal uses the live remove mark; leftover unused clear token stays deleted."
    )

    try require(
        header.contains("Text(\"Selected blockers\")") &&
            header.contains("Text(selectionBreakdown)") &&
            header.contains("Text(\"Clear all\")") &&
            header.contains(".accessibilityLabel(\"Deselect all selected Screen Time targets\")") &&
            !header.contains("ReFocusTargetSummaryMark(") &&
            !header.contains("ScreenTimeTargetIconStack(") &&
            !header.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)"),
        "Selected-token header must stay text/action only and must not repeat selected app icons or duplicate remove symbols."
    )

    try require(
        groupHeader.contains("Text(title)") &&
            !groupHeader.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
            !groupHeader.contains("Label(\"Remove\""),
        "Token group captions must not carry a fake remove affordance; only rows can remove items."
    )

    try require(
        tokenRow.contains("icon()") &&
            tokenRow.contains("title()") &&
            tokenRow.contains("Image(systemName: ReFocusIconography.AppSelection.removeTarget)") &&
            tokenRow.contains(".frame(width: 36, height: 36, alignment: .center)") &&
            tokenRow.contains(".frame(minHeight: 52)") &&
            !tokenRow.contains("Label(\"Remove\", systemImage: ReFocusIconography.AppSelection.removeTarget)") &&
            !tokenRow.contains(".labelStyle(.titleAndIcon)") &&
            tokenRow.range(of: "icon()")!.lowerBound < tokenRow.range(of: "title()")!.lowerBound &&
            tokenRow.range(of: "title()")!.lowerBound < tokenRow.range(of: "Image(systemName: ReFocusIconography.AppSelection.removeTarget)")!.lowerBound,
        "Selected-token rows must read as real app/category/site icon, target name, then one bare remove icon."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Selected Token Remove Simplicity") &&
                ledger.contains("Object Icon Border Follow-Up") &&
                ledger.contains("VerifySelectedTokenRemoveSimplicityContract.swift") &&
                ledger.contains("https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf") &&
                ledger.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2"),
            "Design, status, Mobbin, and physical QA ledgers must record the selected-token remove simplification with Mobbin references."
        )
    }

    print("Selected token deselect simplicity verified: iOS selected-token rows use clean object icons, one bare minus-circle Deselect action, and no duplicate remove symbols in headers.")
} catch {
    let message = "Selected token remove simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
