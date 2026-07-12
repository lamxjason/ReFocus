import Foundation

enum FocusHeroIconRepetitionContractError: Error, CustomStringConvertible {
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
        throw FocusHeroIconRepetitionContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusHeroIconRepetitionContractError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusHeroIconRepetitionContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw FocusHeroIconRepetitionContractError.missingContract("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let heroCard = try section(
        focus,
        from: "private var focusSessionHeroCard: some View",
        to: "private var focusSetupHeroCard: some View"
    )
    let titleMark = try section(
        focus,
        from: "private var focusTitleIdentityMark: some View",
        to: "private var focusReadyIdentityMark: some View"
    )
    let readyMark = try section(
        focus,
        from: "private var focusReadyIdentityMark: some View",
        to: "private func focusTargetIdentityPreview(iconSize: CGFloat, maxVisible: Int) -> some View"
    )
    let summaryRow = try section(
        focus,
        from: "private var focusProtectionSummaryRow: some View",
        to: "private var shouldShowFocusProtectionSummaryIcons: Bool"
    )

    try require(
        titleMark.contains("ReFocusTargetMark(kind: .blocklist") &&
            !titleMark.contains("focusTargetIdentityPreview"),
        "The Focus title row must stay brand-only instead of repeating selected app/site icons."
    )

    try require(
        !heroCard.contains("focusReadyVisual") &&
            heroCard.contains("focusProtectionSummaryRow") &&
            heroCard.contains("if shouldShowFocusHeroLine"),
        "The prepared Focus card must not repeat selected blockers as both a large idle preview and a summary row."
    )

    try require(
        readyMark.contains("focusTargetIdentityPreview(iconSize: 42, maxVisible: 3)") &&
            readyMark.contains(".frame(width: 74, height: 46, alignment: .leading)") &&
            readyMark.contains("ReFocusTargetMark(kind: .blocklist") &&
            !readyMark.contains("ReFocusTargetSummaryMark("),
        "If the Focus ready visual is reused later, it must show actual selected blocker identity instead of a bordered generic count badge."
    )

    try require(
        focus.contains("private var shouldShowFocusProtectionSummaryIcons: Bool") &&
            focus.contains("hasFocusProtectionTargets") &&
            !focus.contains("isTimerActive && hasFocusProtectionTargets") &&
            summaryRow.contains("if shouldShowFocusProtectionSummaryIcons {\n                    focusProtectionIconStack\n                }"),
        "The one prepared Focus summary row must show real selected target icons before and during a session."
    )

    print("Focus hero icon repetition verified: title stays brand-only, prepared Focus uses one icon-led summary row, and the old large idle preview is not rendered.")
} catch {
    let message = "Focus hero icon repetition verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
