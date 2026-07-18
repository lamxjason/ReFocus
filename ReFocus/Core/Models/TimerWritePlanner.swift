import Foundation

/// Compare-and-swap helpers for the one-row-per-user timer_states table.
/// Stop/extend must target the exact active session; a lost race adopts cloud truth.
enum TimerWritePlanner {
    /// Session id that must still be active on the server for a stop/extend to apply.
    static func expectedSessionId(forActiveState state: SharedTimerState) -> UUID? {
        guard state.isActive else { return nil }
        return state.activeSessionId ?? state.id
    }

    /// Whether a CAS write succeeded (server returned the updated row).
    static func didWinCompareAndSwap(updatedRows: [SharedTimerState]) -> Bool {
        !updatedRows.isEmpty
    }

    /// After a lost stop/extend race: keep the remote row, drop stale local intent.
    static func shouldAdoptRemoteAfterLostCAS(
        remote: SharedTimerState?,
        expectedSessionId: UUID
    ) -> Bool {
        guard let remote else { return false }
        let remoteSession = remote.activeSessionId ?? remote.id
        // Remote moved on (new session or already inactive) — adopt it.
        return remoteSession != expectedSessionId || !remote.isActive
    }
}
