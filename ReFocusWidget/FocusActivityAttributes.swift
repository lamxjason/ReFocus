import Foundation
import ActivityKit

/// Must match the app's `FocusActivityAttributes` so ActivityKit can render
/// the session the host requested.
@available(iOS 16.1, *)
struct FocusActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var remainingSeconds: Int
        var isPaused: Bool
        var modeName: String
        var endTime: Date
        var isStrict: Bool
    }

    let sessionId: UUID
    let totalDurationMinutes: Int
    let focusModeIcon: String
}
