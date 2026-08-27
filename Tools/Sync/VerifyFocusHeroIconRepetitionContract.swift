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
    let idle = try source("ReFocus/Features/Timer/FocusIdleView.swift")
    let active = try source("ReFocus/Features/Timer/FocusActiveView.swift")

    try require(
        focus.contains("FocusIdleView(") &&
            focus.contains("FocusActiveView(") &&
            idle.contains("FocusProtectionSummaryView(") &&
            active.contains("FocusProtectionSummaryView(") &&
            !focus.contains("private var focusSessionHeroCard: some View") &&
            !focus.contains("private var focusReadyVisual: some View") &&
            !focus.contains("private func focusTargetIdentityPreview"),
        "Live Start must keep one blockers row. Leftover dashboard hero cards and unused identity previews stay deleted."
    )

    try require(
        focus.contains("private var focusProtectionIconStack: some View") &&
            focus.contains("hasFocusProtectionTargets") &&
            !focus.contains("focusTargetIdentityPreview(") &&
            !idle.contains("ReFocusHeroObject(") &&
            !idle.contains("sessionWindowText") &&
            !active.contains("progress:") &&
            !active.contains("remainingTimeText") &&
            !active.contains("lock.fill"),
        "The one live blockers row shows real selected target icons. Leftover session-window, remainingTimeText, lock glyph, unused dashboard progress, and leftover hero objects stay off the instrument."
    )

    let tokens = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let mac = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let design = try source("DESIGN.md")

    try require(
        idle.contains(".buttonStyle(FocusPressButtonStyle())") &&
            active.contains(".buttonStyle(FocusPressButtonStyle())") &&
            tokens.contains("struct FocusPressButtonStyle: ButtonStyle") &&
            tokens.contains("DesignSystem.Interaction.pressScale") &&
            !idle.contains("private struct FocusPressButtonStyle") &&
            !active.contains("FocusActivePressButtonStyle") &&
            !active.contains("private struct FocusPressButtonStyle") &&
            !idle.contains("0.97") &&
            !active.contains("0.97"),
        "Idle and active share one token-owned press style. Leftover duplicate idle/active press styles stay deleted."
    )

    try require(
        !focus.contains("showingModesPicker") &&
            !mac.contains("showingModesPicker") &&
            !focus.contains(".sheet(isPresented: $showingModesPicker)") &&
            !mac.contains(".sheet(isPresented: $showingModesPicker)") &&
            idle.contains("case chooseSoft") &&
            idle.contains("case chooseLocked") &&
            focus.contains("HowStrictPlanner") &&
            mac.contains("HowStrictPlanner") &&
            focus.contains("modeManager.updateMode(updatedMode)") &&
            focus.contains("} else {\n                FocusModesView()\n            }") &&
            design.contains("Leftover unused modes picker mount stays deleted"),
        "Leftover unused modes picker mount stays deleted. How-strict stays Soft or Locked. Mode save stays."
    )

    print("Focus hero icon repetition verified: leftover unused modes picker mount stays deleted. How-strict and mode save stay.")
} catch {
    let message = "Focus hero icon repetition verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
