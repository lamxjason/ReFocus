import Foundation

/// One portable blocker: the app and its sites are the same decision.
///
/// iOS Screen Time tokens cannot leave the device. Domains and Mac bundle IDs
/// can. This catalog is the honest bridge — never a claim that Screen Time
/// applied a token it does not have.
public struct BlockerIdentity: Equatable, Identifiable, Sendable, Hashable {
    public let id: String
    public let displayName: String
    public let domains: [String]
    public let macBundleIds: [String]
    /// Exact Screen Time `Label(token)` titles this identity may resolve from.
    /// Never fuzzy — "Social Networking" must not become Instagram.
    public let tokenLabels: [String]

    public init(
        id: String,
        displayName: String,
        domains: [String],
        macBundleIds: [String],
        tokenLabels: [String] = []
    ) {
        self.id = id
        self.displayName = displayName
        self.domains = domains
        self.macBundleIds = macBundleIds
        self.tokenLabels = tokenLabels.isEmpty ? [displayName] : tokenLabels
    }
}

/// App ↔ site identity. One catalog, not a second block list.

public enum BlockerIdentityCatalog {
    public static let featuredIDs: Set<String> = [
        "instagram", "tiktok", "youtube", "x", "reddit", "facebook", "snapchat", "discord"
    ]

    public static let all: [BlockerIdentity] = [
        BlockerIdentity(
            id: "instagram",
            displayName: "Instagram",
            domains: ["instagram.com", "instagr.am"],
            macBundleIds: ["com.burbn.instagram"]
        ),
        BlockerIdentity(
            id: "tiktok",
            displayName: "TikTok",
            domains: ["tiktok.com"],
            macBundleIds: [
                "com.zhiliaoapp.musically",
                "com.ss.iphone.ugc.Ame",
                "com.tiktok.macos.TikTok"
            ]
        ),
        BlockerIdentity(
            id: "youtube",
            displayName: "YouTube",
            domains: ["youtube.com", "youtu.be"],
            macBundleIds: ["com.google.ios.youtube", "com.google.youtube"]
        ),
        BlockerIdentity(
            id: "x",
            displayName: "X",
            domains: ["x.com", "twitter.com"],
            macBundleIds: ["com.twitter.twitter-mac", "com.atebits.Tweetie2", "maccatalyst.com.atebits.Tweetie2"],
            tokenLabels: ["X", "Twitter"]
        ),
        BlockerIdentity(
            id: "reddit",
            displayName: "Reddit",
            domains: ["reddit.com"],
            macBundleIds: ["com.reddit.Reddit"]
        ),
        BlockerIdentity(
            id: "facebook",
            displayName: "Facebook",
            domains: ["facebook.com", "fb.com"],
            macBundleIds: ["com.facebook.Facebook", "com.facebook.archon"]
        ),
        BlockerIdentity(
            id: "snapchat",
            displayName: "Snapchat",
            domains: ["snapchat.com"],
            macBundleIds: ["com.toyopagroup.picaboo"]
        ),
        BlockerIdentity(
            id: "discord",
            displayName: "Discord",
            domains: ["discord.com"],
            macBundleIds: ["com.hnc.Discord", "com.hammerandchisel.discord"]
        ),
        BlockerIdentity(
            id: "netflix",
            displayName: "Netflix",
            domains: ["netflix.com"],
            macBundleIds: ["com.netflix.Netflix"]
        ),
        BlockerIdentity(
            id: "twitch",
            displayName: "Twitch",
            domains: ["twitch.tv"],
            macBundleIds: ["tv.twitch"]
        ),
        BlockerIdentity(
            id: "linkedin",
            displayName: "LinkedIn",
            domains: ["linkedin.com"],
            macBundleIds: ["com.linkedin.LinkedIn"]
        ),
        BlockerIdentity(
            id: "pinterest",
            displayName: "Pinterest",
            domains: ["pinterest.com"],
            macBundleIds: ["com.pinterest"]
        )
    ]

    public static var featured: [BlockerIdentity] {
        all.filter { featuredIDs.contains($0.id) }
    }

    /// Identities whose catalog host matches this domain or a subdomain of it.
    /// Never the reverse — adding "com" must not match instagram.com.
    public static func identities(matchingDomain raw: String) -> [BlockerIdentity] {
        let domain = WebsiteDomainMatcher.normalize(raw)
        guard !domain.isEmpty else { return [] }
        return all.filter { identity in
            identity.domains.contains { catalog in
                WebsiteDomainMatcher.matches(host: domain, blockedDomain: catalog)
            }
        }
    }

    public static func identities(matchingMacBundleId raw: String) -> [BlockerIdentity] {
        let bundleId = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !bundleId.isEmpty else { return [] }
        return all.filter { $0.macBundleIds.contains(bundleId) }
    }

    /// Display name or Screen Time title. Same exact-match rules as token labels.
    public static func identities(matchingDisplayName raw: String) -> [BlockerIdentity] {
        identities(matchingTokenLabel: raw)
    }

    /// Resolves a Screen Time token title or a typed host. Exact label or
    /// catalog domain only — categories and lookalikes stay unmatched.
    public static func identities(matchingTokenLabel raw: String) -> [BlockerIdentity] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let domainHits = identities(matchingDomain: trimmed)
        if !domainHits.isEmpty {
            return domainHits
        }

        let folded = foldTokenLabel(trimmed)
        guard !folded.isEmpty else { return [] }
        return all.filter { identity in
            identity.tokenLabels.contains { foldTokenLabel($0) == folded }
                || foldTokenLabel(identity.displayName) == folded
        }
    }

    public static func foldTokenLabel(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .lowercased()
    }
}

/// Expands a local pick into the portable pieces other devices can enforce.
public enum BlockerIdentityExpansionPlanner {
    public static func expandedDomains(from domains: Set<String>) -> Set<String> {
        var result = Set(
            domains.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty }
        )
        for domain in Array(result) {
            for identity in BlockerIdentityCatalog.identities(matchingDomain: domain) {
                result.formUnion(identity.domains.map(WebsiteDomainMatcher.normalize))
            }
        }
        result.remove("")
        return result
    }

    public static func macBundleIds(matchingDomains domains: Set<String>) -> Set<String> {
        Set(
            domains.flatMap { domain in
                BlockerIdentityCatalog.identities(matchingDomain: domain).flatMap(\.macBundleIds)
            }
        )
    }

    public static func domains(matchingMacBundleIds ids: Set<String>) -> Set<String> {
        Set(
            ids.flatMap { id in
                BlockerIdentityCatalog.identities(matchingMacBundleId: id)
                    .flatMap(\.domains)
                    .map(WebsiteDomainMatcher.normalize)
            }.filter { !$0.isEmpty }
        )
    }

    public static func domains(matchingTokenLabels labels: [String]) -> Set<String> {
        Set(
            labels.flatMap { label in
                BlockerIdentityCatalog.identities(matchingTokenLabel: label)
                    .flatMap(\.domains)
                    .map(WebsiteDomainMatcher.normalize)
            }.filter { !$0.isEmpty }
        )
    }

    public static func domains(matchingDisplayNames names: [String]) -> Set<String> {
        domains(matchingTokenLabels: names)
    }

    public static func domains(matchingDisplayNames names: Set<String>) -> Set<String> {
        domains(matchingTokenLabels: Array(names))
    }

    /// New hosts to persist when the user adds one domain, including missing siblings.
    public static func domainsToPersist(adding raw: String, existing: Set<String>) -> [String] {
        let added = WebsiteDomainMatcher.normalize(raw)
        guard !added.isEmpty else { return [] }
        let existingNormalized = Set(existing.map(WebsiteDomainMatcher.normalize))
        return expandedDomains(from: [added])
            .subtracting(existingNormalized)
            .sorted()
    }

    /// Other saved hosts on the same identity. Empty when the domain matches
    /// more than one identity so a shared host cannot wipe the wrong set.
    public static func siblingDomains(matching raw: String, existing: Set<String>) -> [String] {
        let domain = WebsiteDomainMatcher.normalize(raw)
        let identities = BlockerIdentityCatalog.identities(matchingDomain: domain)
        guard identities.count == 1, let identity = identities.first else {
            return []
        }
        let existingNormalized = Set(existing.map(WebsiteDomainMatcher.normalize))
        return identity.domains
            .map(WebsiteDomainMatcher.normalize)
            .filter { !$0.isEmpty && $0 != domain && existingNormalized.contains($0) }
            .sorted()
    }

    /// Drop a typed host and that identity's persisted siblings. Compile-at-use
    /// expands leftovers, so a single-row delete would keep the identity on.
    public static func domainsAfterRemoving(_ raw: String, from existing: [String]) -> [String] {
        let removed = WebsiteDomainMatcher.normalize(raw)
        guard !removed.isEmpty else { return existing }
        let siblings = Set(siblingDomains(matching: raw, existing: Set(existing)))
        return existing.filter { domain in
            let normalized = WebsiteDomainMatcher.normalize(domain)
            return normalized != removed && !siblings.contains(normalized)
        }
    }
}

/// Turns readable Screen Time titles into website-sync mutations.
///
/// Tokens are opaque. If titles cannot be read, this planner must not delete
/// previously linked hosts. Linked hosts are only those this path added.
public struct BlockerIdentityTokenSyncPlan: Equatable, Sendable {
    public let domainsToAdd: [String]
    public let domainsToRemove: [String]
    public let nextLinkedDomains: Set<String>

    public init(
        domainsToAdd: [String],
        domainsToRemove: [String],
        nextLinkedDomains: Set<String>
    ) {
        self.domainsToAdd = domainsToAdd
        self.domainsToRemove = domainsToRemove
        self.nextLinkedDomains = nextLinkedDomains
    }
}

public enum BlockerIdentityTokenSyncPlanner {
    public static let linkedDomainsKey = "blockerIdentity.tokenLinkedDomains"

    public static func loadLinkedDomains(from defaults: UserDefaults = .standard) -> Set<String> {
        Set((defaults.stringArray(forKey: linkedDomainsKey) ?? []).map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })
    }

    public static func saveLinkedDomains(_ domains: Set<String>, to defaults: UserDefaults = .standard) {
        defaults.set(
            domains.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty }.sorted(),
            forKey: linkedDomainsKey
        )
    }

    public static func plan(
        tokenLabels: [String],
        readableTokenCount: Int,
        expectedTokenCount: Int,
        selectionIsEmpty: Bool,
        existingDomains: Set<String>,
        linkedDomains: Set<String>,
        contextIsComplete: Bool = true
    ) -> BlockerIdentityTokenSyncPlan {
        let existing = Set(existingDomains.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })
        let linked = Set(linkedDomains.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })

        // A mode or schedule is only one token set. Instagram still on Apps
        // (or another routine) must not be unlinked from this incomplete view.
        if !contextIsComplete {
            if selectionIsEmpty || expectedTokenCount == 0 {
                return BlockerIdentityTokenSyncPlan(
                    domainsToAdd: [],
                    domainsToRemove: [],
                    nextLinkedDomains: linked
                )
            }
            let resolved = BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: tokenLabels)
            let toAdd = resolved.subtracting(existing).sorted()
            return BlockerIdentityTokenSyncPlan(
                domainsToAdd: toAdd,
                domainsToRemove: [],
                nextLinkedDomains: linked.union(Set(toAdd))
            )
        }

        if selectionIsEmpty || expectedTokenCount == 0 {
            return BlockerIdentityTokenSyncPlan(
                domainsToAdd: [],
                domainsToRemove: linked.intersection(existing).sorted(),
                nextLinkedDomains: []
            )
        }

        let resolved = BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: tokenLabels)
        let toAdd = resolved.subtracting(existing).sorted()
        let added = Set(toAdd)
        let fullRead = expectedTokenCount > 0 && readableTokenCount == expectedTokenCount

        if fullRead {
            let attributed = linked.union(added)
            return BlockerIdentityTokenSyncPlan(
                domainsToAdd: toAdd,
                domainsToRemove: linked.subtracting(resolved).intersection(existing).sorted(),
                nextLinkedDomains: attributed.intersection(resolved)
            )
        }

        return BlockerIdentityTokenSyncPlan(
            domainsToAdd: toAdd,
            domainsToRemove: [],
            nextLinkedDomains: linked.union(added)
        )
    }
}

/// Portable hosts a mode or schedule should carry so the other device can
/// activate that routine. Same catalog as token sync — not a second list.
/// Never strips user-typed siblings.
public enum BlockerIdentityRoutineSitePlanner {
    public static func websiteDomainsByAttachingIdentities(
        existing: [String],
        tokenLabels: [String],
        macBundleIds: [String] = []
    ) -> [String] {
        let resolved = BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: tokenLabels)
            .union(BlockerIdentityExpansionPlanner.domains(matchingMacBundleIds: Set(macBundleIds)))
        var seen = Set(existing.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })
        var next = existing
        for domain in resolved.sorted() {
            guard seen.insert(domain).inserted else { continue }
            next.append(domain)
        }
        return next
    }
}
