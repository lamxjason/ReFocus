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

/// Refuses a Mac-and-iPhone claim unless a catalog identity resolved.
///
/// Tokens stay on-device. Notes and unread titles persist no hosts.
/// Instagram may mention the other device only because the catalog
/// already has instagram.com / instagr.am / com.burbn.instagram.
/// This planner does not invent hosts.
public enum BlockerIdentityHonestyPlanner {
    public static func mayClaimOtherDevice(tokenLabels: [String]) -> Bool {
        !BlockerIdentityExpansionPlanner.domains(matchingTokenLabels: tokenLabels).isEmpty
    }

    public static func mayClaimOtherDevice(macBundleIds: [String]) -> Bool {
        !BlockerIdentityExpansionPlanner.domains(matchingMacBundleIds: Set(macBundleIds)).isEmpty
    }

    public static func mayClaimOtherDevice(domains: [String]) -> Bool {
        domains.contains { !BlockerIdentityCatalog.identities(matchingDomain: $0).isEmpty }
    }

    /// Unread titles are not an empty pick. They persist nothing and
    /// must not claim the other device.
    public static func mayClaimOtherDevice(
        tokenLabels: [String],
        readableTokenCount: Int,
        expectedTokenCount: Int
    ) -> Bool {
        if expectedTokenCount > 0 && readableTokenCount == 0 {
            return false
        }
        return mayClaimOtherDevice(tokenLabels: tokenLabels)
    }

    /// Catalog hosts a Mac pick may persist. Empty for Notes.
    public static func hostsToPersist(macBundleId raw: String) -> [String] {
        BlockerIdentityExpansionPlanner.domains(matchingMacBundleIds: [raw]).sorted()
    }

    public static func macAppsHeaderDetail(bundleIds: [String]) -> String {
        if mayClaimOtherDevice(macBundleIds: bundleIds) {
            return "Matching sites can be saved on iPhone."
        }
        return "Apps stay on this Mac."
    }

    public static func iPhoneAppsDetail(tokenLabels: [String], hasSelection: Bool) -> String? {
        guard hasSelection else { return nil }
        if mayClaimOtherDevice(tokenLabels: tokenLabels) {
            return "Matching sites can be saved on Mac."
        }
        return nil
    }

    public static func leftoverReceiptStatusTitle(
        claimedTitle: String,
        domains: [String]
    ) -> String {
        if isLeftoverBothDeviceSavedClaim(claimedTitle),
           !mayClaimOtherDevice(domains: domains) {
            return "Saved sites"
        }
        return claimedTitle
    }

    public static func leftoverReceiptStatusDetail(
        claimedDetail: String,
        domains: [String]
    ) -> String {
        if isLeftoverBothDeviceSavedClaim(claimedDetail),
           !mayClaimOtherDevice(domains: domains) {
            return "Saved sites."
        }
        return claimedDetail
    }

    /// Saved / ready pair claims only. Repair verbs like
    /// "Update Mac and iPhone" stay.
    public static func isLeftoverBothDeviceSavedClaim(_ text: String) -> Bool {
        if text == "Mac and iPhone" || text == "Mac and iPhone." {
            return true
        }
        if text.hasPrefix("Saved on Mac and iPhone") { return true }
        if text.hasPrefix("Saved sites on Mac and iPhone") { return true }
        if text.hasPrefix("Sites are saved on Mac and iPhone") { return true }
        return false
    }

    /// Leftover mismatch share. Pair claims only after a catalog identity.
    public static func leftoverMismatchShareState(domains: [String]) -> String {
        if mayClaimOtherDevice(domains: domains) {
            return "State: Saved sites need updating on Mac and iPhone."
        }
        return "State: Saved sites need updating."
    }

    public static func leftoverMismatchUpdateAction(
        domains: [String],
        currentDevicePhrase: String
    ) -> String {
        if mayClaimOtherDevice(domains: domains) {
            return "Update action: save \(currentDevicePhrase) on Mac and iPhone."
        }
        return "Update action: save \(currentDevicePhrase)."
    }

    public static func leftoverMismatchUpdateAccessibility(domains: [String]) -> String {
        if mayClaimOtherDevice(domains: domains) {
            return "Update Mac and iPhone with these sites"
        }
        return "Update saved sites"
    }

    public static func leftoverMismatchBlockingCheck(domains: [String]) -> String {
        if mayClaimOtherDevice(domains: domains) {
            return "Blocking check: still needs a signed Mac and iPhone before claiming Safari or Network Filter blocking."
        }
        return "Blocking check: still needs a signed device before claiming Safari or Network Filter blocking."
    }

    /// Live Blocks / Settings / Mac menu bar pair copy. Names both
    /// devices only after a catalog identity resolved. Unknown / Notes
    /// refuse. Repair verbs like "Update Mac and iPhone" stay.
    /// Capacity / sign-in copy like "Sign in once for Mac and iPhone"
    /// is not a saved/ready claim.
    public static func isLivePairBothDeviceClaim(_ text: String) -> Bool {
        if isLeftoverBothDeviceSavedClaim(text) { return true }
        if text == "Mac · iPhone" || text == "Mac · iPhone." { return true }
        if text.hasPrefix("Ready on Mac and iPhone") { return true }
        if text == "Saved on both" { return true }
        if text.hasPrefix("Saved sites ready on Mac and iPhone") { return true }
        if text.hasPrefix("Save these sites for Mac and iPhone") { return true }
        if text.hasPrefix("Saving these sites for Mac and iPhone") { return true }
        if text.hasPrefix("Saving to Mac and iPhone") { return true }
        if text.hasPrefix("Save sites for Mac and iPhone") { return true }
        if text.hasPrefix("Sites can be saved for Mac and iPhone") { return true }
        if text.hasPrefix("Saving sites for Mac and iPhone") { return true }
        if text.hasPrefix("Saved sites work on Mac and iPhone") { return true }
        if text.hasPrefix("Saved sites are on Mac and iPhone") { return true }
        if text.hasPrefix("Sign in once. Saved sites on Mac and iPhone") { return true }
        if text.hasPrefix("Use the same account on Mac and iPhone") { return true }
        if text.hasPrefix("Check saved sites on Mac and iPhone") { return true }
        if text.hasPrefix("Saving on both") { return true }
        if text.hasPrefix("Sign in to save on both") { return true }
        if text.hasPrefix("Not saved on both") { return true }
        if text.hasPrefix("Saved on both") { return true }
        if text.hasPrefix("Mac and iPhone are synced") { return true }
        if text.hasSuffix("saved on Mac and iPhone.") { return true }
        if text.hasSuffix("saved on Mac and iPhone") { return true }
        return false
    }

    public static func livePairTitle(
        claimedTitle: String,
        domains: [String]
    ) -> String {
        if isLivePairBothDeviceClaim(claimedTitle),
           !mayClaimOtherDevice(domains: domains) {
            return "Saved sites"
        }
        return claimedTitle
    }

    public static func livePairDetail(
        claimedDetail: String,
        domains: [String]
    ) -> String {
        if isLivePairBothDeviceClaim(claimedDetail),
           !mayClaimOtherDevice(domains: domains) {
            if claimedDetail.hasPrefix("Saving") {
                return "Saving these sites."
            }
            if claimedDetail.hasPrefix("Save these sites")
                || claimedDetail.hasPrefix("Save sites") {
                return "Save these sites."
            }
            if claimedDetail.hasPrefix("Sites can be saved") {
                return "Sites stay on this device."
            }
            if claimedDetail.hasPrefix("Use the same account") {
                return "Use the same account."
            }
            if claimedDetail.hasPrefix("Sign in once") {
                return "Sign in once."
            }
            if claimedDetail.hasPrefix("Check saved sites") {
                return "Check saved sites."
            }
            if claimedDetail.hasPrefix("Sign in to save") {
                return "Sign in to save."
            }
            if claimedDetail.hasPrefix("Not saved on both") {
                return "Not saved yet."
            }
            if claimedDetail.hasPrefix("Saved sites work") {
                return "Saved sites. Apps stay on each device."
            }
            return "Saved sites."
        }
        return claimedDetail
    }

    public static func iPadBlocksPairDetail(domains: [String]) -> String {
        if mayClaimOtherDevice(domains: domains) {
            return "Apps stay on this iPad. Sites can be saved for Mac and iPhone."
        }
        return "Apps stay on this iPad. Sites stay on this iPad."
    }

    /// Live notification copy. May say blocked only after the
    /// platform enforced. Names Mac and iPhone only after a
    /// catalog identity resolved. Unknown / Notes refuse.
    /// Repair verbs like "Update Mac and iPhone" stay.
    public static func liveNotificationMayPost(didEnforce: Bool) -> Bool {
        didEnforce
    }

    public static func isLiveNotificationBlockClaim(_ text: String) -> Bool {
        let folded = text.lowercased()
        return folded.contains("blocked")
            || folded.contains("blocking")
            || folded.contains("protected")
    }

    public static func isLiveNotificationBothDeviceClaim(_ text: String) -> Bool {
        if isLivePairBothDeviceClaim(text) { return true }
        if text.hasPrefix("Update") { return false }
        if text.contains("Mac and iPhone") || text.contains("Mac · iPhone") {
            return isLiveNotificationBlockClaim(text)
        }
        return false
    }

    public static func liveNotificationTitle(
        claimedTitle: String,
        didEnforce: Bool,
        domains: [String] = [],
        tokenLabels: [String] = [],
        macBundleIds: [String] = []
    ) -> String {
        if isLiveNotificationBlockClaim(claimedTitle) && !didEnforce {
            return "ReFocus"
        }
        return rewriteLiveNotificationPairClaim(
            claimedTitle,
            domains: domains,
            tokenLabels: tokenLabels,
            macBundleIds: macBundleIds,
            fallback: "ReFocus"
        )
    }

    public static func liveNotificationBody(
        claimedBody: String,
        didEnforce: Bool,
        domains: [String] = [],
        tokenLabels: [String] = [],
        macBundleIds: [String] = []
    ) -> String {
        if isLiveNotificationBlockClaim(claimedBody) && !didEnforce {
            return "ReFocus did not block this."
        }
        return rewriteLiveNotificationPairClaim(
            claimedBody,
            domains: domains,
            tokenLabels: tokenLabels,
            macBundleIds: macBundleIds,
            fallback: claimedBody
        )
    }

    private static func liveNotificationMayClaimOtherDevice(
        domains: [String],
        tokenLabels: [String],
        macBundleIds: [String]
    ) -> Bool {
        mayClaimOtherDevice(domains: domains)
            || mayClaimOtherDevice(tokenLabels: tokenLabels)
            || mayClaimOtherDevice(macBundleIds: macBundleIds)
    }

    private static func rewriteLiveNotificationPairClaim(
        _ text: String,
        domains: [String],
        tokenLabels: [String],
        macBundleIds: [String],
        fallback: String
    ) -> String {
        guard isLiveNotificationBothDeviceClaim(text) else { return text }
        if liveNotificationMayClaimOtherDevice(
            domains: domains,
            tokenLabels: tokenLabels,
            macBundleIds: macBundleIds
        ) {
            return text
        }
        var next = text
        for needle in [
            " on Mac and iPhone",
            " across Mac and iPhone",
            " for Mac and iPhone",
            " on Mac · iPhone"
        ] {
            next = next.replacingOccurrences(of: needle, with: "")
        }
        next = next
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if next.isEmpty || next == "." {
            return fallback
        }
        return next
    }
}

