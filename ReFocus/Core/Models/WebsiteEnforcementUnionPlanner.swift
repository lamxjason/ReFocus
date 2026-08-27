import Foundation

/// Compiles the website list every writer must use.
///
/// Safari and the Mac filter are single last-write pipes. A session start or
/// Settings Check that writes only global/session hosts would lift a live
/// schedule-only site. The union is the only honest compiled policy.
public enum WebsiteEnforcementUnionPlanner {
    public static func compiled(
        global: Set<String>,
        session: Set<String>,
        schedule: Set<String>,
        identity: Set<String> = []
    ) -> Set<String> {
        BlockerIdentityExpansionPlanner.expandedDomains(
            from: global.union(session).union(schedule).union(identity)
        )
    }

    /// The filter may drop hosts only when a live context actually needs sites.
    public static func shouldBlock(
        compiled: Set<String>,
        sessionActive: Bool,
        nonTimerContextActive: Bool
    ) -> Bool {
        !compiled.isEmpty && (sessionActive || nonTimerContextActive)
    }

    /// A successful empty write does not count when this context needed sites.
    public static func websiteWriteMayCount(
        needsWebsite: Bool,
        shouldBlock: Bool,
        wroteCompiledHosts: Bool,
        writeSucceeded: Bool
    ) -> Bool {
        guard writeSucceeded else { return false }
        if needsWebsite && shouldBlock {
            return wroteCompiledHosts
        }
        return true
    }

    public static func websitePipeReady(
        writeMayCount: Bool,
        needsWebsite: Bool,
        blockerEnabled: Bool
    ) -> Bool {
        if needsWebsite {
            return writeMayCount && blockerEnabled
        }
        return writeMayCount
    }
}
