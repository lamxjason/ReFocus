import XCTest
@testable import ReFocus

final class WebsiteSyncMutationPlannerTests: XCTestCase {
    func testEmptyNormalizedWebsiteSkipsAdd() {
        for input in ["", "   ", "https://", "http://www.", "*."] {
            let intent = WebsiteSyncMutationPlanner.addIntent(
                for: input,
                existingWebsites: [],
                canUsePremiumSync: true
            )

            XCTAssertEqual(intent, .skipInvalid, "Expected empty normalized input to skip: \(input)")
        }
    }

    func testPremiumSyncEligibleNewWebsitePlansOptimisticAddAndRemoteSync() {
        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: "https://www.youtube.com/watch?v=abc",
            existingWebsites: [],
            canUsePremiumSync: true
        )

        XCTAssertEqual(intent, .addOptimisticallyAndSync)
    }

    func testUnauthenticatedNewWebsitePlansLocalOnlyAdd() {
        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: "news.ycombinator.com",
            existingWebsites: [],
            canUsePremiumSync: false
        )

        XCTAssertEqual(intent, .addLocalOnly)
    }

    func testAuthenticatedButNotPremiumNewWebsitePlansLocalOnlyAdd() {
        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: "reddit.com",
            existingWebsites: [],
            canUsePremiumSync: false
        )

        XCTAssertEqual(intent, .addLocalOnly)
    }

    func testExistingWebsiteSkipsEvenWhenInputNeedsNormalization() {
        let userId = UUID()
        let existing = BlockedWebsite(userId: userId, domain: "x.com")

        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: "https://www.x.com/home",
            existingWebsites: [existing],
            canUsePremiumSync: true
        )

        XCTAssertEqual(intent, .skipExisting)
    }

    func testExistingWebsiteSkipsMessyDuplicateWithPortQueryAndWildcard() {
        let userId = UUID()
        let existing = BlockedWebsite(userId: userId, domain: "*.tinder.com.")

        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: "https://www.tinder.com:443/explore?utm_source=share#top",
            existingWebsites: [existing],
            canUsePremiumSync: true
        )

        XCTAssertEqual(intent, .skipExisting)
    }

    func testLocalOnlyWebsitesForPushReassignsAuthenticatedUserAndSkipsRemoteDomains() {
        let localUserId = UUID()
        let authenticatedUserId = UUID()
        let youtube = BlockedWebsite(userId: localUserId, domain: "youtube.com")
        let reddit = BlockedWebsite(userId: localUserId, domain: "reddit.com")
        let remoteYoutube = BlockedWebsite(userId: authenticatedUserId, domain: "youtube.com")

        let localOnly = WebsiteSyncMutationPlanner.localOnlyWebsitesForPush(
            localWebsites: [youtube, reddit],
            remoteWebsites: [remoteYoutube],
            currentUserId: authenticatedUserId
        )

        XCTAssertEqual(localOnly.map(\.domain), ["reddit.com"])
        XCTAssertEqual(localOnly.first?.userId, authenticatedUserId)
        XCTAssertEqual(localOnly.first?.id, reddit.id)
    }

    func testLocalOnlyWebsitesForPushDoesNotUploadEmptyDomains() {
        let authenticatedUserId = UUID()
        let blank = BlockedWebsite(userId: UUID(), domain: "   ")
        let valid = BlockedWebsite(userId: UUID(), domain: "youtube.com")

        let localOnly = WebsiteSyncMutationPlanner.localOnlyWebsitesForPush(
            localWebsites: [blank, valid],
            remoteWebsites: [],
            currentUserId: authenticatedUserId
        )

        XCTAssertEqual(localOnly.map(\.domain), ["youtube.com"])
    }

    func testMergedWebsitesPreservesRemoteAndLocalOnlySortedNewestFirst() {
        let userId = UUID()
        let older = Date(timeIntervalSince1970: 100)
        let middle = Date(timeIntervalSince1970: 200)
        let newer = Date(timeIntervalSince1970: 300)

        let localOnly = BlockedWebsite(userId: UUID(), domain: "reddit.com", createdAt: newer)
        let localDuplicate = BlockedWebsite(userId: UUID(), domain: "youtube.com", createdAt: older)
        let remote = BlockedWebsite(userId: userId, domain: "youtube.com", createdAt: middle)

        let merged = WebsiteSyncMutationPlanner.mergedWebsites(
            localWebsites: [localDuplicate, localOnly],
            remoteWebsites: [remote],
            currentUserId: userId
        )

        XCTAssertEqual(merged.map(\.domain), ["reddit.com", "youtube.com"])
        XCTAssertEqual(merged.first?.userId, userId)
    }

    func testMergedWebsitesDeduplicatesLocalDomains() {
        let userId = UUID()
        let newestLocal = BlockedWebsite(
            userId: userId,
            domain: "reddit.com",
            createdAt: Date(timeIntervalSince1970: 300)
        )
        let olderLocal = BlockedWebsite(
            userId: userId,
            domain: "reddit.com",
            createdAt: Date(timeIntervalSince1970: 200)
        )

        let merged = WebsiteSyncMutationPlanner.mergedWebsites(
            localWebsites: [newestLocal, olderLocal],
            remoteWebsites: [],
            currentUserId: userId
        )

        XCTAssertEqual(merged.map(\.domain), ["reddit.com"])
        XCTAssertEqual(merged.first?.id, newestLocal.id)
    }

    func testUniqueByDomainKeepsFirstWebsiteForDomain() {
        let userId = UUID()
        let first = BlockedWebsite(userId: userId, domain: "youtube.com")
        let second = BlockedWebsite(userId: userId, domain: "youtube.com")

        let unique = WebsiteSyncMutationPlanner.uniqueByDomain([first, second])

        XCTAssertEqual(unique.count, 1)
        XCTAssertEqual(unique.first?.id, first.id)
    }

    func testUniqueByDomainDropsEmptyDomains() {
        let userId = UUID()
        let blank = BlockedWebsite(userId: userId, domain: " ")
        let valid = BlockedWebsite(userId: userId, domain: "youtube.com")

        let unique = WebsiteSyncMutationPlanner.uniqueByDomain([blank, valid])

        XCTAssertEqual(unique.map(\.domain), ["youtube.com"])
    }

    func testDeleteTargetScopesRemoteDeleteToAuthenticatedUserAndNormalizedDomain() {
        let localOnlyUserId = UUID()
        let authenticatedUserId = UUID()
        let website = BlockedWebsite(
            userId: localOnlyUserId,
            domain: "https://www.youtube.com/watch?v=abc"
        )

        let target = WebsiteSyncMutationPlanner.deleteTarget(
            for: website,
            currentUserId: authenticatedUserId
        )

        XCTAssertEqual(target.userId, authenticatedUserId)
        XCTAssertEqual(target.domain, "youtube.com")
    }
}
