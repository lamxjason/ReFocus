import Foundation

enum PlainFocusBrandContractError: Error, CustomStringConvertible {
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
        throw PlainFocusBrandContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PlainFocusBrandContractError.missingContract(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PlainFocusBrandContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PlainFocusBrandContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func run() throws {
    let focusMode = try source("ReFocus/Core/Models/FocusMode.swift")
    let focusModeManager = try source("ReFocus/Core/Managers/FocusModeManager.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let focusModesView = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let richGradients = try source("ReFocus/DesignSystem/RichGradients.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let focusIntents = try source("ReFocus/Core/AppIntents/FocusIntents.swift")
    let smartScheduling = try source("ReFocus/Core/Managers/SmartSchedulingManager.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let macActionButton = try section(macFocus, from: "private var actionButton: some View", to: "// MARK: - Helper Functions")

    try require(
        focusMode.contains("var displayName: String") &&
            focusMode.contains("case \"Quick Focus\":\n            return \"Focus\"") &&
            focusMode.contains("case \"Deep Work\":\n            return \"Deep work\"") &&
            focusMode.contains("case \"Dream Session\":\n            return \"Quiet hour\"") &&
            focusMode.contains("name: \"Focus\", icon: \"timer\"") &&
            focusMode.contains("name: \"Deep work\", icon: \"lock.fill\"") &&
            focusMode.contains("name: \"Quiet hour\", icon: \"moon.fill\""),
        "FocusMode must expose plain display names and seed new installs without Quick Focus, Deep Work, or Dream Session as first-scan labels."
    )

    try require(
        focusModeManager.contains("case \"Focus\", \"Quick Focus\":") &&
            focusModeManager.contains("case \"Deep work\", \"Deep Work\":") &&
            focusModeManager.contains("case \"Quiet hour\", \"Dream Session\":"),
        "FocusModeManager must keep old synced/local routine names compatible with the neutral mode palette."
    )

    try require(
        focusSession.contains("modeManager.selectedMode?.displayName ?? \"Focus\"") &&
            focusSession.contains("Text(mode.displayName)") &&
            focusSession.contains("if isTimerActive, let mode = modeManager.selectedMode") &&
            !focusSession.contains("modeManager.selectedMode?.name ?? \"Quick Focus\""),
        "iOS Focus must render the plain display name in the hero, picker, and active mode summary."
    )

    try require(
        macFocus.contains("modeManager.selectedMode?.displayName ?? \"Focus\"") &&
            macFocus.contains("Text(mode.displayName)") &&
            macActionButton.contains(".foregroundStyle(DesignSystem.Colors.background)") &&
            !macActionButton.contains(".foregroundStyle(.black)") &&
            macActionButton.contains(".foregroundStyle(sessionIsStrict ? DesignSystem.Colors.background : DesignSystem.Colors.textPrimary)"),
        "Mac Focus must render plain display names and keep primary/active action labels readable on ink and paper buttons."
    )

    try require(
        focusModesView.contains("Text(mode.displayName)") &&
            richGradients.contains("Text(mode.displayName)") &&
            !focusModesView.contains("Text(mode.name)") &&
            !richGradients.contains("Text(mode.name)"),
        "Routine rows and reusable mode chips must not leak raw legacy routine names."
    )

    try require(
        focusIntents.contains("static let title: LocalizedStringResource = \"Focus\"") &&
            focusIntents.contains("Start Focus with a preset duration") &&
            focusIntents.contains("shortTitle: \"Focus\"") &&
            focusIntents.contains("Start preset focus with \\(.applicationName)") &&
            !focusIntents.contains("shortTitle: \"Quick Focus\""),
        "App Shortcuts must use the same plain Focus vocabulary as the app."
    )

    try require(
        smartScheduling.contains("title: \"Afternoon focus\"") &&
            smartScheduling.contains("name: \"Deep work\"") &&
            !smartScheduling.contains("Afternoon Deep Work"),
        "Suggested schedules must use quiet sentence-case focus language."
    )

    try require(
        mobbinReferences.contains("Plain Focus Brand Language") &&
            mobbinReferences.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
            mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2") &&
            mobbinReferences.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
            designQA.contains("Plain Focus Brand Language") &&
            designQA.contains("VerifyPlainFocusBrandContract.swift") &&
            developmentStatus.contains("Plain Focus Brand Language") &&
            developmentStatus.contains("VerifyPlainFocusBrandContract.swift"),
        "Ledgers must record the Mobbin-backed plain-language brand reset and verifier."
    )

    print("Plain Focus brand verified: old routine names render as simple labels, Mac Start Focus contrast is guarded, and App Shortcuts follow the same vocabulary.")
}

do {
    try run()
} catch {
    let message = "Plain Focus brand verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
