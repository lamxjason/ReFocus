import Foundation

struct SessionReviewPromptDecision: Equatable, Sendable {
    let shouldPresent: Bool
    let promptedIds: [UUID]
}

enum SessionReviewPromptPlanner {
    static let historyLimit = 50
    static let promptedIdsKey = "sessionReviewPromptedIds"

    static func consume(
        sessionId: UUID,
        promptedIds: [UUID],
        alreadyReviewed: Bool
    ) -> SessionReviewPromptDecision {
        if promptedIds.contains(sessionId) || alreadyReviewed {
            return SessionReviewPromptDecision(
                shouldPresent: false,
                promptedIds: record(sessionId, onto: promptedIds)
            )
        }

        return SessionReviewPromptDecision(
            shouldPresent: true,
            promptedIds: record(sessionId, onto: promptedIds)
        )
    }

    static func decodePromptedIds(from data: Data?) -> [UUID] {
        guard let data else { return [] }
        if let ids = try? JSONDecoder().decode([UUID].self, from: data) {
            return Array(ids.prefix(historyLimit))
        }
        if let strings = try? JSONDecoder().decode([String].self, from: data) {
            return Array(strings.compactMap(UUID.init(uuidString:)).prefix(historyLimit))
        }
        return []
    }

    static func encodePromptedIds(_ ids: [UUID]) -> Data? {
        try? JSONEncoder().encode(Array(ids.prefix(historyLimit)))
    }

    private static func record(_ sessionId: UUID, onto promptedIds: [UUID]) -> [UUID] {
        var next = [sessionId] + promptedIds.filter { $0 != sessionId }
        if next.count > historyLimit {
            next = Array(next.prefix(historyLimit))
        }
        return next
    }
}
