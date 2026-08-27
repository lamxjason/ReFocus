import Foundation

/// One preferred duration for iPhone Focus, Mac Focus, and the Mac menu bar.
enum PreferredFocusDurationPlanner {
    static let storageKey = "focus.preferredDurationSeconds"
    static let defaultSeconds: TimeInterval = 25 * 60
    static let minimumSeconds: TimeInterval = 5 * 60
    static let maximumSeconds: TimeInterval = 24 * 60 * 60

    static func durationChoiceTitle(seconds: TimeInterval) -> String {
        let minutes = max(1, Int((max(minimumSeconds, seconds) / 60).rounded(.down)))
        return "\(minutes) min"
    }

    static func resolved(savedSeconds: Double?) -> TimeInterval {
        guard let savedSeconds, savedSeconds.isFinite else {
            return defaultSeconds
        }
        guard savedSeconds >= minimumSeconds, savedSeconds <= maximumSeconds else {
            return defaultSeconds
        }
        return savedSeconds
    }

    static func shouldPersistPreferredDuration(
        isRuntimeProofTest: Bool,
        pendingRuntimeProofTestStart: Bool
    ) -> Bool {
        !isRuntimeProofTest && !pendingRuntimeProofTestStart
    }
}
