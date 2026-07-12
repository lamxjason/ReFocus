import Foundation

enum MinimalModeHeroIsolationError: Error, CustomStringConvertible {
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
        throw MinimalModeHeroIsolationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireMissing(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard !FileManager.default.fileExists(atPath: url.path) else {
        throw MinimalModeHeroIsolationError.unexpectedFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MinimalModeHeroIsolationError.missingContract(message)
    }
}

func run() throws {
    try requireMissing("ReFocus/Core/Managers/DeepWorkCompanionManager.swift")
    let review = try source("ReFocus/Features/Timer/SessionReviewView.swift")
    let reviewManager = try source("ReFocus/Core/Managers/SessionReviewManager.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let stats = try source("ReFocus/Core/Managers/StatsManager.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        review.contains("@StateObject private var reviewManager = SessionReviewManager.shared") &&
            review.contains("reviewManager.saveReview(") &&
            reviewManager.contains("final class SessionReviewManager") &&
            !review.contains("DeepWorkCompanionManager"),
        "Session reviews must persist through the calm review manager after Companion source removal."
    )

    try require(
        focus.contains("private func shouldOfferSessionReview(for session: FocusSession? = nil) -> Bool") &&
            focus.contains("guard !localPreferences.isMinimalModeEnabled else { return false }") &&
            focus.contains("guard !sessionIsRuntimeProofTest else { return false }") &&
            focus.contains("guard shouldOfferSessionReview(for: session) else { return }") &&
            focus.contains("showingSessionReview = true") &&
            !focus.contains("companionManager"),
        "FocusSessionView must not present session reviews for Minimal Mode users or runtime proof sessions, and must not call Companion state."
    )

    try require(
        stats.contains("FocusHero progression is deprecated") &&
            !stats.contains("FocusHeroManager.shared.syncWithStats()"),
        "StatsManager must skip FocusHero sync entirely after deprecation."
    )

    try require(
        settings.contains("Text(\"Experience\")") &&
            settings.contains("Calm by default") &&
            !settings.contains("Companion is deprecated") &&
            !settings.contains("companion, rewards, and celebration loops stay off") &&
            !settings.contains("openCompanion()"),
        "Settings must keep the Companion route removed without showing internal deprecation copy."
    )

    try require(
        productPrinciples.contains("FocusHero user-facing routes are deprecated") &&
            productPrinciples.contains("Disable hero sync entirely"),
        "PRODUCT_PRINCIPLES.md must record that Minimal Mode disables companion prompts and hero sync."
    )

    try require(
        developmentStatus.contains("Minimal Mode Hero Isolation") &&
            developmentStatus.contains("VerifyMinimalModeHeroIsolationContract.swift") &&
            developmentStatus.contains("companion lifecycle source removed"),
        "DEVELOPMENT_STATUS.md must record the Minimal Mode Hero Isolation pass and verifier."
    )

    try require(
        mobbinReferences.contains("Minimal Mode Hero Isolation") &&
            mobbinReferences.contains("Superlist") &&
            mobbinReferences.contains("Todoist") &&
            mobbinReferences.contains("Opal"),
        "MOBBIN_REFERENCES.md must record the Mobbin settings/progress references for Minimal Mode Hero Isolation."
    )

    try require(
        designQA.contains("Minimal Mode Hero Isolation") &&
            designQA.contains("companion lifecycle source removed") &&
            designQA.contains("VerifyMinimalModeHeroIsolationContract.swift"),
        "DESIGN_QA.md must record the Minimal Mode Hero Isolation QA decision and verifier."
    )

    print("Minimal Mode Hero Isolation verified: companion source is removed, session review prompts are gated, and hero sync stays silent after FocusHero deprecation.")
}

do {
    try run()
} catch {
    let message = "Minimal Mode Hero Isolation verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
