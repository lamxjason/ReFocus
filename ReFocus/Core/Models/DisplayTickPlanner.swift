import Foundation

enum DisplayTickPlanner {
    static let logicTickNanoseconds: UInt64 = 1_000_000_000

    static func remainingSeconds(
        now: Date,
        endTime: Date?,
        isActive: Bool,
        idleSeconds: Int
    ) -> Int {
        guard isActive, let endTime else {
            return max(0, idleSeconds)
        }
        return max(0, Int(endTime.timeIntervalSince(now)))
    }

    static func clockString(remainingSeconds: Int) -> String {
        let total = max(0, remainingSeconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    static func shouldPublishDisplayRemaining(
        previousPublishedSeconds: Int?,
        remaining: TimeInterval
    ) -> Bool {
        if remaining <= 0 {
            return true
        }
        return previousPublishedSeconds != max(0, Int(remaining))
    }
}
