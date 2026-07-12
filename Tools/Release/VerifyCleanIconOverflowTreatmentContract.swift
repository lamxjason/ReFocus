import Foundation

enum CleanIconOverflowTreatmentContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/icon-cleanup-20260623/iphone17-blocks-icon-cleanup.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw CleanIconOverflowTreatmentContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw CleanIconOverflowTreatmentContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CleanIconOverflowTreatmentContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw CleanIconOverflowTreatmentContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw CleanIconOverflowTreatmentContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

func requirePlainOverflow(_ text: String, label: String) throws {
    try require(
        text.contains("Text(\"+\\(") &&
            text.contains(".foregroundStyle(DesignSystem.Colors.textMuted)") &&
            text.contains(".fixedSize(horizontal: true, vertical: false)") &&
            !text.contains(".background") &&
            !text.contains("RoundedRectangle(") &&
            !text.contains("Circle()") &&
            !text.contains(".frame(width:"),
        "\(label) overflow count must stay plain metadata text, not another square app/site icon."
    )
}

do {
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let macAppIconStack = try section(
        favicon,
        from: "struct MacAppIconStack: View",
        to: "#endif"
    )
    let websiteFaviconStack = try section(
        favicon,
        from: "struct WebsiteFaviconStack: View",
        to: "/// Website row component"
    )
    let focusModeOverflow = try section(
        focusModes,
        from: "private func extraTargetTile(_ count: Int)",
        to: "private var fallbackTile"
    )
    let focusSummaryOverflow = try section(
        focusSession,
        from: "if focusProtectionHiddenTargetCount > 0",
        to: "}\n            }\n            .frame(height: focusSummaryIconSize)"
    )
    let focusPreviewOverflow = try section(
        focusSession,
        from: "private func focusPreviewOverflowBadge(count: Int, size: CGFloat)",
        to: "#if os(iOS)\n    private var activeLocalTargetTokenCount"
    )
    let quickBlockOverflow = try section(
        focusSession,
        from: "if localScreenTimeTargetCount > 18",
        to: ".padding(.vertical, 1)"
    )

    try requirePlainOverflow(macAppIconStack, label: "Mac app icon stack")
    try requirePlainOverflow(websiteFaviconStack, label: "Website favicon stack")
    try requirePlainOverflow(focusModeOverflow, label: "Routine target preview")
    try requirePlainOverflow(focusSummaryOverflow, label: "Active Focus summary")
    try requirePlainOverflow(focusPreviewOverflow, label: "Focus setup preview")
    try requirePlainOverflow(quickBlockOverflow, label: "Quick block token rail")

    try requireFile(screenshotPath)

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Icon Overflow Metadata Cleanup") &&
                ledger.contains("VerifyCleanIconOverflowTreatmentContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9") &&
                ledger.contains("https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a"),
            "Ledgers must record the icon overflow metadata cleanup with screenshot and Mobbin references."
        )
    }

    print("Clean icon overflow treatment verified: app/site overflow counts stay plain metadata text, and screenshot/Mobbin evidence is ledgered.")
} catch {
    let message = "Clean icon overflow treatment verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
