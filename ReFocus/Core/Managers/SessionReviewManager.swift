import Foundation

@MainActor
final class SessionReviewManager: ObservableObject {
    static let shared = SessionReviewManager()

    @Published private(set) var sessionReviews: [SessionReview] = []
    @Published private(set) var lastSavedReview: SessionReview?

    private static let reviewsKey = "sessionReviews"
    private static let reviewHistoryLimit = 100

    private init() {
        sessionReviews = Self.loadReviews()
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
        lastSavedReview = review
        saveReviews()
        return review
    }

    func clearReviews() {
        sessionReviews = []
        lastSavedReview = nil
        saveReviews()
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

    var topTags: [(tag: String, count: Int)] {
        var tagCounts: [String: Int] = [:]
        for review in sessionReviews {
            for tag in review.tags {
                tagCounts[tag, default: 0] += 1
            }
        }
        return tagCounts
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { (tag: $0.key, count: $0.value) }
    }

    var recentReviews: [SessionReview] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessionReviews.filter { $0.reviewedAt >= weekAgo }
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
}
