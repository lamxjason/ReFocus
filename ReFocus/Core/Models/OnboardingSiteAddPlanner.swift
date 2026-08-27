import Foundation

/// First-run site add. Writes through the real website manager.
/// Never claims a site is blocked just because it was saved here.
public enum OnboardingSiteAddPlanner {
    public static let sitesTitle = WebsiteInteriorHonestyPlanner.title
    public static let emptyLine = WebsiteInteriorHonestyPlanner.subtitle(.empty)
    public static let subtitle = "Start small. Change later."
    public static let fieldPrompt = "website.com"
    public static let addAction = "Add"
    public static let savedDetail = WebsiteInteriorHonestyPlanner.subtitle(.saved)

    public static func rowStatus(sessionReceiptActive: Bool) -> String {
        WebsiteInteriorHonestyPlanner.rowStatus(
            sessionReceiptActive ? .blockedNow : .saved
        )
    }

    public static func draftToAdd(_ raw: String) -> String? {
        let domain = WebsiteDomainMatcher.normalize(raw)
        return domain.isEmpty ? nil : domain
    }

    /// Quiet identity catalog — not a starter pack. Writes one primary host;
    /// `addWebsite` expands siblings.
    public static var featuredIdentities: [BlockerIdentity] {
        BlockerIdentityCatalog.featured
    }

    public static func isIdentitySaved(
        _ identity: BlockerIdentity,
        existingDomains: [String]
    ) -> Bool {
        let existing = Set(existingDomains.map(WebsiteDomainMatcher.normalize))
        return identity.domains.contains { catalog in
            existing.contains(WebsiteDomainMatcher.normalize(catalog))
        }
    }

    public static func domainToAdd(_ identity: BlockerIdentity) -> String? {
        identity.domains.first.flatMap(draftToAdd)
    }
}
