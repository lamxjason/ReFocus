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
        currentUserId: UUID,
        previouslySyncedDomains: Set<String> = [],
        pendingRemoteDeleteDomains: Set<String> = [],
        pendingWebsiteSyncDomains: Set<String> = []
    ) -> [BlockedWebsite] {
        let remoteDomains = Set(remoteWebsites.map(\.domain))

        return uniqueByDomain(localWebsites)
            .filter { website in
                guard !remoteDomains.contains(website.domain) else { return false }
                guard !pendingRemoteDeleteDomains.contains(website.domain) else { return false }
                // Never resurrect a cloud delete — unless the user re-added it
                // (pendingWebsiteSyncDomains) after the remote remove.
                if previouslySyncedDomains.contains(website.domain)
                    && !pendingWebsiteSyncDomains.contains(website.domain) {
                    return false
                }
                return true
            }
            .map {
                BlockedWebsite(
                    id: $0.id,
                    userId: currentUserId,
                    domain: $0.domain,
                    createdAt: $0.createdAt,
                    revision: $0.revision,
                    modifiedAt: $0.modifiedAt,
                    modifiedByDeviceID: $0.modifiedByDeviceID,
                    lastMutationID: $0.lastMutationID,
                    deletedAt: $0.deletedAt
                )
            }
    }

    static func mergedWebsites(
        localWebsites: [BlockedWebsite],
        remoteWebsites: [BlockedWebsite],
        currentUserId: UUID,
        previouslySyncedDomains: Set<String> = [],
        pendingRemoteDeleteDomains: Set<String> = [],
        pendingWebsiteSyncDomains: Set<String> = []
    ) -> [BlockedWebsite] {
        let remoteDomains = Set(remoteWebsites.map(\.domain))
        // Remote delete wins for domains we already synced before,
        // unless the user explicitly re-added them while offline.
        let survivingLocal = localWebsites.filter { website in
            if pendingRemoteDeleteDomains.contains(website.domain) {
                return false
            }
            if previouslySyncedDomains.contains(website.domain)
                && !remoteDomains.contains(website.domain)
                && !pendingWebsiteSyncDomains.contains(website.domain) {
                return false
            }
            return true
        }

        let localOnly = localOnlyWebsitesForPush(
            localWebsites: survivingLocal,
            remoteWebsites: remoteWebsites,
            currentUserId: currentUserId,
            previouslySyncedDomains: previouslySyncedDomains,
            pendingRemoteDeleteDomains: pendingRemoteDeleteDomains,
            pendingWebsiteSyncDomains: pendingWebsiteSyncDomains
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

    static func mergeDecision(
        localBaseRevision: Int64,
        pendingMutationID: UUID?,
        remoteWebsite: BlockedWebsite
    ) -> SyncMergeDecision {
        guard let version = remoteWebsite.syncVersion else {
            return pendingMutationID == nil ? .acceptRemote : .retainLocalAndRetry
        }
        return SyncMergeResolver.decision(
            localBaseRevision: localBaseRevision,
            pendingMutationID: pendingMutationID,
            acknowledgedMutationID: remoteWebsite.lastMutationID,
            remote: version
        )
    }
}
