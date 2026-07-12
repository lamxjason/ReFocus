import Foundation

enum SessionReviewHistoryContractError: Error, CustomStringConvertible {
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
        throw SessionReviewHistoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SessionReviewHistoryContractError.missingContract(message)
    }
}

do {
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let reviewManager = try source("ReFocus/Core/Managers/SessionReviewManager.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")

    try require(
        reviewManager.contains("final class SessionReviewManager") &&
            reviewManager.contains("@Published private(set) var sessionReviews: [SessionReview] = []") &&
            reviewManager.contains("private static let reviewHistoryLimit = 100") &&
            reviewManager.contains("UserDefaults.standard.set(data, forKey: Self.reviewsKey)"),
        "SessionReviewManager must persist a bounded local session-review history."
    )

    try require(
        stats.contains("@StateObject private var sessionReviewManager = SessionReviewManager.shared") &&
            stats.contains("sessionReviewHistorySection") &&
            stats.contains("History") &&
            stats.contains("Array(sessionReviewManager.sessionReviews.prefix(3))") &&
            stats.contains("sessionReviewManager.averageWorthItRating") &&
            stats.contains("sessionReviewManager.productiveSessionPercentage"),
        "StatsView must surface recent saved session reviews in Activity as a compact history lane."
    )

    try require(
        stats.contains("struct SessionReviewHistoryRow") &&
            stats.contains("review.whatWorkedOn") &&
            stats.contains("review.ratingDescription") &&
            stats.contains("review.worthItRating") &&
            stats.contains("review.wasProductive") &&
            stats.contains("ForEach(Array(review.tags.prefix(3))") &&
            stats.contains("review.notes"),
        "SessionReviewHistoryRow must show outcome, worth-it rating, tags, date, and optional notes."
    )

    try require(
        !stats.contains("XP") &&
            !stats.contains("Level") &&
            !stats.contains("Achievement"),
        "Activity session review history must not reintroduce XP, Level, or Achievement UI language."
    )

    try require(
        references.contains("Session Review History") &&
            references.contains("saved worth-it records should remain recoverable after the review sheet closes") &&
            references.contains("972485bd-d3f3-42f9-9ca1-30407c6866e9") &&
            references.contains("2b311081-57f7-4ed0-b702-76a43e8f7d35") &&
            references.contains("10564553-bf6f-471b-a13c-074b5e5c4ee2"),
        "Mobbin reference ledger must record the Activity session-review history pattern and source references."
    )

    try require(
        developmentStatus.contains("Session Review History") &&
            developmentStatus.contains("recent saved worth-it records") &&
            developmentStatus.contains("VerifySessionReviewHistoryContract.swift"),
        "DEVELOPMENT_STATUS.md must record the session review history feature and verifier."
    )

    try require(
        designQA.contains("Session review history") &&
            designQA.contains("History") &&
            designQA.contains("VerifySessionReviewHistoryContract.swift"),
        "DESIGN_QA.md must record the Activity session review history decision and verifier."
    )

    try require(
        productPrinciples.contains("Activity now surfaces recent session review records") &&
            productPrinciples.contains("Session reviews persist through `SessionReviewManager` as calm work records"),
        "PRODUCT_PRINCIPLES.md must reflect that post-session reviews are visible in Activity history."
    )

    print("Session review history verified: Activity surfaces recent saved worth-it records without reviving game mechanics.")
} catch {
    let message = "Session review history verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
