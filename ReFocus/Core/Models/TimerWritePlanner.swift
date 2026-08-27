import Foundation

/// Session identity for the authoritative focus-session RPC boundary.
enum TimerWritePlanner {
    static func expectedSessionId(forActiveState state: SharedTimerState) -> UUID? {
        guard state.isActive else { return nil }
        return state.sessionId
    }
}
