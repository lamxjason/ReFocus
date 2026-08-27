import Foundation

@MainActor
final class SessionReviewManager: ObservableObject {
    static let shared = SessionReviewManager()

    @Published private(set) var sessionReviews: [SessionReview] = []

    private static let reviewsKey = "sessionReviews"
    private static let reviewHistoryLimit = 100

    private var promptedSessionIds: [UUID]

    private init() {
        sessionReviews = Self.loadReviews()
        promptedSessionIds = Self.loadPromptedIds()
    }

    @discardableResult
    func saveReview(
        sessionId: UUID,
        whatWorkedOn: String,
        worthItRating: Int,
        tags: [String],
        notes: String? = nil
    ) -> SessionReview {
        let trimmedWork = whatWorkedOn.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedRating = min(max(worthItRating, 1), 5)
        let normalizedTags = Array(Set(tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })).sorted()

        let review = SessionReview(
            sessionId: sessionId,
            whatWorkedOn: trimmedWork,
            worthItRating: normalizedRating,
            tags: normalizedTags,
            notes: trimmedNotes?.isEmpty == true ? nil : trimmedNotes
        )

        sessionReviews.removeAll { $0.sessionId == sessionId }
        sessionReviews.insert(review, at: 0)
        sessionReviews = Array(sessionReviews.prefix(Self.reviewHistoryLimit))
        saveReviews()
        return review
    }

    /// Returns true once per session. Survives Focus tab teardown and process death.
    func consumeReviewPrompt(for sessionId: UUID) -> Bool {
        let decision = SessionReviewPromptPlanner.consume(
            sessionId: sessionId,
            promptedIds: promptedSessionIds,
            alreadyReviewed: review(forSessionId: sessionId) != nil
        )
        if decision.promptedIds != promptedSessionIds {
            promptedSessionIds = decision.promptedIds
            savePromptedIds()
        }
        return decision.shouldPresent
    }

    var averageWorthItRating: Double? {
        guard !sessionReviews.isEmpty else { return nil }
        let sum = sessionReviews.reduce(0) { $0 + $1.worthItRating }
        return Double(sum) / Double(sessionReviews.count)
    }

    var productiveSessionPercentage: Double? {
        guard !sessionReviews.isEmpty else { return nil }
        let productive = sessionReviews.filter(\.wasProductive).count
        return Double(productive) / Double(sessionReviews.count) * 100
    }

    func review(forSessionId sessionId: UUID) -> SessionReview? {
        sessionReviews.first { $0.sessionId == sessionId }
    }

    private static func loadReviews() -> [SessionReview] {
        guard let data = UserDefaults.standard.data(forKey: reviewsKey),
              let reviews = try? JSONDecoder().decode([SessionReview].self, from: data) else {
            return []
        }
        return Array(reviews.prefix(reviewHistoryLimit))
    }

    private func saveReviews() {
        guard let data = try? JSONEncoder().encode(sessionReviews) else { return }
        UserDefaults.standard.set(data, forKey: Self.reviewsKey)
    }

    private static func loadPromptedIds() -> [UUID] {
        SessionReviewPromptPlanner.decodePromptedIds(
            from: UserDefaults.standard.data(forKey: SessionReviewPromptPlanner.promptedIdsKey)
        )
    }

    private func savePromptedIds() {
        guard let data = SessionReviewPromptPlanner.encodePromptedIds(promptedSessionIds) else { return }
        UserDefaults.standard.set(data, forKey: SessionReviewPromptPlanner.promptedIdsKey)
    }
}
