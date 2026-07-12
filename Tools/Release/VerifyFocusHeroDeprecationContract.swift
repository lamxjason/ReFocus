import Foundation

enum FocusHeroDeprecationError: Error, CustomStringConvertible {
    case missingFile(String)
    case unexpectedFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .unexpectedFile(let path):
            return "Deprecated file still exists: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusHeroDeprecationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireMissing(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard !FileManager.default.fileExists(atPath: url.path) else {
        throw FocusHeroDeprecationError.unexpectedFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusHeroDeprecationError.missingContract(message)
    }
}

func run() throws {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    try requireMissing("ReFocus/Core/Managers/DeepWorkCompanionManager.swift")
    let reviewManager = try source("ReFocus/Core/Managers/SessionReviewManager.swift")
    let sessionReview = try source("ReFocus/Features/Timer/SessionReviewView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let stats = try source("ReFocus/Core/Managers/StatsManager.swift")
    let localPreferences = try source("ReFocus/Core/Managers/LocalPreferencesManager.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        !settings.contains("@StateObject private var heroManager") &&
            !settings.contains("showingHeroCreation") &&
            !settings.contains("showingHeroCustomization") &&
            !settings.contains("HeroCreationView()") &&
            !settings.contains("HeroCustomizationView()") &&
            !settings.contains("openCompanion()") &&
            settings.contains("Text(\"Experience\")") &&
            settings.contains("Calm by default") &&
            !settings.contains("Companion is deprecated") &&
            !settings.contains("companion, rewards, and celebration loops stay off"),
        "Settings must not expose Hero/Companion creation, customization, or internal deprecation copy."
    )

    try require(
        reviewManager.contains("final class SessionReviewManager") &&
            sessionReview.contains("SessionReviewManager.shared") &&
            sessionReview.contains("reviewManager.saveReview(") &&
            focus.contains("private func shouldOfferSessionReview(for session: FocusSession? = nil) -> Bool") &&
            !focus.contains("companionManager") &&
            !sessionReview.contains("DeepWorkCompanionManager"),
        "Session reviews must persist through SessionReviewManager without the retired Companion lifecycle boundary."
    )

    try require(
        !stats.contains("FocusHeroManager.shared.syncWithStats()") &&
            stats.contains("FocusHero progression is deprecated"),
        "StatsManager must not sync completed sessions into FocusHero progression."
    )

    try require(
        localPreferences.contains("Reward popups, level celebrations, and companion gameplay stay disabled in every mode") &&
            localPreferences.contains("restores optional progress details without companion gameplay"),
        "LocalPreferencesManager must describe progress details without claiming gamification is restored."
    )

    try require(
        productPrinciples.contains("FocusHero user-facing routes are deprecated") &&
            productPrinciples.contains("Companion lifecycle source is removed"),
        "PRODUCT_PRINCIPLES.md must record FocusHero deprecation as current behavior."
    )

    try require(
        developmentStatus.contains("FocusHero Deprecation") &&
            developmentStatus.contains("VerifyFocusHeroDeprecationContract.swift") &&
            developmentStatus.contains("companion lifecycle source removed"),
        "DEVELOPMENT_STATUS.md must record the FocusHero deprecation pass and verifier."
    )

    try require(
        mobbinReferences.contains("FocusHero Deprecation") &&
            mobbinReferences.contains("Forest") &&
            mobbinReferences.contains("Opal") &&
            mobbinReferences.contains("Todoist"),
        "MOBBIN_REFERENCES.md must record the calm settings/progress references for FocusHero deprecation."
    )

    try require(
        designQA.contains("FocusHero Deprecation") &&
            designQA.contains("companion lifecycle source removed") &&
            designQA.contains("VerifyFocusHeroDeprecationContract.swift"),
        "DESIGN_QA.md must record the FocusHero deprecation QA decision and verifier."
    )

    print("FocusHero deprecation verified: companion routes are hidden, lifecycle source is removed, and session stats no longer feed hero progression.")
}

do {
    try run()
} catch {
    let message = "FocusHero deprecation verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
