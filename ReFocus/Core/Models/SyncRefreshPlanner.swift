import Foundation

/// Ordered foreground refresh. Fetch/merge always precedes mutation replay
/// so a backgrounded device cannot overwrite another device's edit.
enum SyncRefreshStep: Equatable, Sendable {
    case refreshStats
    case registerDevice
    case fetchWebsites
    case retryWebsiteMutations
    case fetchModes
    case retryModeMutations
    case fetchSchedules
    case retryScheduleMutations
    case fetchTimer
    case fetchSettings
    case fetchSessions
}

enum SyncRefreshPlanner {
    static let foregroundSteps: [SyncRefreshStep] = [
        .refreshStats,
        .registerDevice,
        .fetchWebsites,
        .retryWebsiteMutations,
        .fetchModes,
        .retryModeMutations,
        .fetchSchedules,
        .retryScheduleMutations,
        .fetchTimer,
        .fetchSettings,
        .fetchSessions,
    ]
}
