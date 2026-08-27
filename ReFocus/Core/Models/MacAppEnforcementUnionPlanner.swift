import Foundation

/// Compiles which Mac apps a live context may terminate.
///
/// The saved Mac Apps list is the session list. A schedule has its own
/// bundle IDs. They stack; a schedule must not require or overwrite the
/// global list.
public enum MacAppEnforcementUnionPlanner {
    public static func normalized(_ ids: [String]) -> [String] {
        MacAppCatalogPlanner.uniqueBundleIdsKeepingFirst(
            ids.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        )
    }

    public static func compiled(
        session: Set<String>,
        schedule: Set<String>,
        nonTimer: Set<String> = [],
        identity: Set<String> = []
    ) -> Set<String> {
        Set(normalized(Array(session.union(schedule).union(nonTimer).union(identity))))
    }

    public static func shouldTerminate(
        compiled: Set<String>,
        sessionActive: Bool,
        scheduleActive: Bool,
        nonTimerActive: Bool = false
    ) -> Bool {
        !compiled.isEmpty && (sessionActive || scheduleActive || nonTimerActive)
    }

    public static func sessionTargets(
        saved: Set<String>,
        sessionActive: Bool
    ) -> Set<String> {
        sessionActive ? Set(normalized(Array(saved))) : []
    }

    public static func nonTimerTargets(
        saved: Set<String>,
        nonTimerActive: Bool
    ) -> Set<String> {
        nonTimerActive ? Set(normalized(Array(saved))) : []
    }

    public static func savedAppsAreEnforcing(
        saved: Set<String>,
        enforcing: Set<String>
    ) -> Bool {
        saved.isEmpty || saved.isSubset(of: enforcing)
    }

    /// Session-only apps that are still in the terminator after Focus ended.
    public static func leftoverSessionApps(
        previousSession: Set<String>,
        schedule: Set<String>,
        remaining: Set<String>,
        nonTimer: Set<String> = []
    ) -> Set<String> {
        previousSession.subtracting(schedule).subtracting(nonTimer).intersection(remaining)
    }

    public static func sessionContributionRemoved(
        previousSession: Set<String>,
        schedule: Set<String>,
        remaining: Set<String>,
        nonTimer: Set<String> = []
    ) -> Bool {
        leftoverSessionApps(
            previousSession: previousSession,
            schedule: schedule,
            remaining: remaining,
            nonTimer: nonTimer
        ).isEmpty
    }
}

