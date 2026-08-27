import Foundation

/// Cached Network Filter policy: reload on start and Darwin notify, never per flow.
enum MacNetworkFilterPolicyCachePlanner {
    static let darwinNotificationName = "com.refocus.domainsUpdated"

    enum ReloadTrigger: Equatable, Sendable {
        case start
        case darwin
        case newFlow
    }

    static func shouldReloadCache(trigger: ReloadTrigger) -> Bool {
        switch trigger {
        case .start, .darwin:
            return true
        case .newFlow:
            return false
        }
    }

    static func fingerprint(domains: [String], blockingIsActive: Bool) -> String {
        let normalized = Set(
            domains
                .map(WebsiteDomainMatcher.normalize)
                .filter { !$0.isEmpty }
        )
        return (blockingIsActive ? "1|" : "0|") + normalized.sorted().joined(separator: ",")
    }

    static func countsMatch(savedNormalizedCount: Int, requestedNormalizedCount: Int) -> Bool {
        savedNormalizedCount == requestedNormalizedCount
    }
}
