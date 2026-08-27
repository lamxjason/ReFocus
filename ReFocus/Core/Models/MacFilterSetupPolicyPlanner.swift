import Foundation

/// Paywall and Mac onboarding must not last-write globals with the
/// drop flag off over a live session or schedule.
public struct MacFilterSetupWrite: Equatable, Sendable {
    public let domains: Set<String>
    public let blockingIsActive: Bool
}

public enum MacFilterSetupPolicyPlanner {
    public static func persist(
        setupDomains: Set<String>,
        compiledLive: Set<String>,
        liveShouldBlock: Bool
    ) -> MacFilterSetupWrite {
        let domains = Set(
            setupDomains.union(compiledLive)
                .map(WebsiteDomainMatcher.normalize)
                .filter { !$0.isEmpty }
        )
        return MacFilterSetupWrite(
            domains: domains,
            blockingIsActive: liveShouldBlock
        )
    }
}
