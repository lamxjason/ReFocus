import Foundation

enum CalmDefaultExperienceContractError: Error, CustomStringConvertible {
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
        throw CalmDefaultExperienceContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CalmDefaultExperienceContractError.missingContract(message)
    }
}

func run() throws {
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let localPreferences = try source("ReFocus/Core/Managers/LocalPreferencesManager.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        !focusSession.contains("RewardManager.shared") &&
            !focusSession.contains("checkForReward(") &&
            !focusSession.contains("RewardPopupView(") &&
            !focusSession.contains("showingRewardPopup"),
        "FocusSessionView must not run or present the variable reward loop after a completed focus session."
    )

    try require(
        !macFocus.contains("RewardManager") &&
            !macFocus.contains("RewardPopupView") &&
            !macFocus.contains("showingRewardPopup"),
        "MacFocusView must not run or present the variable reward loop after a completed focus session."
    )

    try require(
        !localPreferences.contains("shouldShowRewardPopups") &&
            localPreferences.contains("@Published var isMinimalModeEnabled: Bool"),
        "Leftover unused shouldShowRewardPopups stays deleted. Live isMinimalModeEnabled stays."
    )

    try require(
        localPreferences.contains("@Published var isMinimalModeEnabled: Bool") &&
            !localPreferences.contains("showStreakWarnings") &&
            !localPreferences.contains("enableMinimalMode") &&
            !localPreferences.contains("disableMinimalMode"),
        "LocalPreferencesManager leftover unused showStreakWarnings stays deleted. Live isMinimalModeEnabled stays."
    )

    try require(
        settings.contains("Calm by default") &&
            settings.contains("Text(\"Experience\")") &&
            !settings.contains("Companion is deprecated") &&
            !settings.contains("companion, rewards, and celebration loops stay off") &&
            !settings.contains("deprecated so protection") &&
            !settings.contains("openCompanion()"),
        "Settings must keep Companion out of the Experience surface without exposing internal deprecation copy."
    )

    try require(
        productPrinciples.contains("Variable rewards are removed from focus completion on iOS and macOS") &&
            productPrinciples.contains("Companion lifecycle source is removed"),
        "PRODUCT_PRINCIPLES.md must reflect the calm-default implementation, not only a future intention."
    )

    try require(
        developmentStatus.contains("Calm Default Experience") &&
            developmentStatus.contains("VerifyCalmDefaultExperienceContract.swift") &&
            developmentStatus.contains("variable rewards removed from the focus-completion path"),
        "DEVELOPMENT_STATUS.md must record the calm-default alignment work and verifier."
    )

    try require(
        mobbinReferences.contains("Calm Default Experience") &&
            mobbinReferences.contains("Opal") &&
            mobbinReferences.contains("Todoist"),
        "MOBBIN_REFERENCES.md must record the calm progress and productivity references for this pass."
    )

    try require(
        designQA.contains("Calm Default Experience") &&
            designQA.contains("FocusHero Deprecation") &&
            designQA.contains("VerifyCalmDefaultExperienceContract.swift"),
        "DESIGN_QA.md must record the calm-default interaction decision and verifier."
    )

    print("Calm default experience verified: variable reward loops are out of focus completion and Companion gameplay is deprecated.")
}

do {
    try run()
} catch {
    let message = "Calm default experience verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
