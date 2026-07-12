import Foundation

/// Describes how a website add should be persisted.
enum WebsiteSyncAddIntent: Equatable {
    case skipInvalid
    case skipExisting
    case addLocalOnly
    case addOptimisticallyAndSync
}

/// Scope required for deleting a website remotely.
struct WebsiteSyncDeleteTarget: Equatable {
    let userId: UUID
    let domain: String
}

/// Keeps website add behavior consistent across iOS and macOS entry points.
enum WebsiteSyncMutationPlanner {
    static func addIntent(
        for domain: String,
        existingWebsites: [BlockedWebsite],
        canUsePremiumSync: Bool
    ) -> WebsiteSyncAddIntent {
        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)

        guard !normalizedDomain.isEmpty else {
            return .skipInvalid
        }

        guard !existingWebsites.contains(where: { $0.domain == normalizedDomain }) else {
            return .skipExisting
        }

        return canUsePremiumSync ? .addOptimisticallyAndSync : .addLocalOnly
    }

    static func localOnlyWebsitesForPush(
        localWebsites: [BlockedWebsite],
        remoteWebsites: [BlockedWebsite],
        currentUserId: UUID
    ) -> [BlockedWebsite] {
        let remoteDomains = Set(remoteWebsites.map(\.domain))

        return uniqueByDomain(localWebsites)
            .filter { !remoteDomains.contains($0.domain) }
            .map {
                BlockedWebsite(
                    id: $0.id,
                    userId: currentUserId,
                    domain: $0.domain,
                    createdAt: $0.createdAt
                )
            }
    }

    static func mergedWebsites(
        localWebsites: [BlockedWebsite],
        remoteWebsites: [BlockedWebsite],
        currentUserId: UUID
    ) -> [BlockedWebsite] {
        let localOnly = localOnlyWebsitesForPush(
            localWebsites: localWebsites,
            remoteWebsites: remoteWebsites,
            currentUserId: currentUserId
        )

        return uniqueByDomain(remoteWebsites + localOnly)
            .sorted { $0.createdAt > $1.createdAt }
    }

    static func deleteTarget(
        for website: BlockedWebsite,
        currentUserId: UUID
    ) -> WebsiteSyncDeleteTarget {
        WebsiteSyncDeleteTarget(
            userId: currentUserId,
            domain: BlockedWebsite.normalizeDomain(website.domain)
        )
    }

    static func uniqueByDomain(_ websites: [BlockedWebsite]) -> [BlockedWebsite] {
        var seenDomains = Set<String>()

        return websites.filter { website in
            guard !website.domain.isEmpty else {
                return false
            }

            return seenDomains.insert(website.domain).inserted
        }
    }
}
