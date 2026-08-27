import XCTest
@testable import ReFocus

final class PremiumEntitlementContinuityTests: XCTestCase {
    private let productID = "com.refocus.premium.yearly"
    private let userA = UUID(uuidString: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa")!
    private let userB = UUID(uuidString: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb")!
    private let now = Date(timeIntervalSince1970: 1_787_000_000)
    private let later = Date(timeIntervalSince1970: 1_790_000_000)

    private func grantCache(userId: UUID, expiresAt: Date? = nil) -> PremiumEntitlementCacheRecord {
        PremiumEntitlementCacheRecord(
            userId: userId,
            kind: .active,
            productId: productID,
            expiresAt: expiresAt ?? later,
            confirmedAt: now
        )
    }

    func testUnavailableOfflineKeepsUnexpiredServerCache() {
        let output = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .unavailable(message: "The App Store is temporarily unavailable."),
                confirmedUserId: nil,
                currentUserId: userA,
                isAuthenticated: true,
                cache: grantCache(userId: userA),
                previousIsPremium: false,
                previousServerUserId: nil,
                previousStrictEnabled: true,
                now: now
            )
        )

        XCTAssertTrue(output.isPremium)
        XCTAssertTrue(output.hasServerConfirmedPremiumAccess)
        XCTAssertEqual(output.serverConfirmedUserId, userA)
        XCTAssertFalse(output.clearCache)
        XCTAssertFalse(output.clearStrictPreference)
    }

    func testGracePeriodCacheHonoredBeforeExpiry() {
        let expires = now.addingTimeInterval(3600)
        let cache = PremiumEntitlementCacheRecord(
            userId: userA,
            kind: .gracePeriod,
            productId: productID,
            expiresAt: expires,
            confirmedAt: now
        )

        XCTAssertTrue(
            PremiumEntitlementContinuityPolicy.shouldHonorCache(
                cache,
                currentUserId: userA,
                now: now.addingTimeInterval(60)
            )
        )
        XCTAssertFalse(
            PremiumEntitlementContinuityPolicy.shouldHonorCache(
                cache,
                currentUserId: userA,
                now: expires
            )
        )
    }

    func testConfirmedExpiredDowngradesAndClearsStrict() {
        let output = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .expired,
                confirmedUserId: userA,
                currentUserId: userA,
                isAuthenticated: true,
                cache: grantCache(userId: userA),
                previousIsPremium: true,
                previousServerUserId: userA,
                previousStrictEnabled: true,
                now: now
            )
        )

        XCTAssertFalse(output.isPremium)
        XCTAssertFalse(output.hasServerConfirmedPremiumAccess)
        XCTAssertTrue(output.clearCache)
        XCTAssertTrue(output.clearStrictPreference)
    }

    func testTransientFailureNeverClearsStrictPreference() {
        XCTAssertFalse(
            PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(
                .unavailable(message: "offline")
            )
        )
        XCTAssertFalse(
            PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(
                .verificationFailed(message: "retry")
            )
        )
        XCTAssertFalse(
            PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(.loading)
        )
        XCTAssertTrue(
            PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(.revoked)
        )
        XCTAssertTrue(
            PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(.free)
        )
        XCTAssertTrue(
            PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(
                .billingRetry(productId: productID, expiration: later)
            )
        )
    }

    func testConfirmedBillingRetryDowngradesLikeExpiry() {
        XCTAssertEqual(
            PremiumEntitlementContinuityPolicy.classify(
                .billingRetry(productId: productID, expiration: later)
            ),
            .confirmedLoss
        )

        let output = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .billingRetry(productId: productID, expiration: later),
                confirmedUserId: userA,
                currentUserId: userA,
                isAuthenticated: true,
                cache: grantCache(userId: userA),
                previousIsPremium: true,
                previousServerUserId: userA,
                previousStrictEnabled: true,
                now: now
            )
        )

        XCTAssertFalse(output.isPremium)
        XCTAssertFalse(output.hasServerConfirmedPremiumAccess)
        XCTAssertTrue(output.clearCache)
        XCTAssertTrue(output.clearStrictPreference)
    }

    func testCacheForDifferentUserIsNotHonored() {
        XCTAssertFalse(
            PremiumEntitlementContinuityPolicy.shouldHonorCache(
                grantCache(userId: userA),
                currentUserId: userB,
                now: now
            )
        )

        let output = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .unavailable(message: "offline"),
                confirmedUserId: nil,
                currentUserId: userB,
                isAuthenticated: true,
                cache: grantCache(userId: userA),
                previousIsPremium: true,
                previousServerUserId: userA,
                previousStrictEnabled: true,
                now: now
            )
        )

        XCTAssertFalse(output.isPremium)
        XCTAssertFalse(output.hasServerConfirmedPremiumAccess)
        XCTAssertFalse(output.clearStrictPreference)
    }

    func testLaunchDecisionDisablesOnlyOnConfirmedLoss() {
        XCTAssertEqual(
            PremiumEntitlementContinuityPolicy.launchDecision(
                classification: .confirmedLoss,
                isPremium: false,
                isSyncEnabled: true
            ),
            .disableSync
        )
        XCTAssertEqual(
            PremiumEntitlementContinuityPolicy.launchDecision(
                classification: .transient,
                isPremium: true,
                isSyncEnabled: true
            ),
            .tryBootstrap
        )
        XCTAssertEqual(
            PremiumEntitlementContinuityPolicy.launchDecision(
                classification: .transient,
                isPremium: false,
                isSyncEnabled: true
            ),
            .keepExisting
        )
        XCTAssertEqual(
            PremiumEntitlementContinuityPolicy.launchDecision(
                classification: .confirmedGrant,
                isPremium: true,
                isSyncEnabled: true
            ),
            .tryBootstrap
        )
    }

    func testOfflineQueueRecordsPreviouslySyncedDeletes() {
        XCTAssertTrue(
            PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
                previouslySynced: true,
                canAttemptPremiumSync: false
            )
        )
        XCTAssertFalse(
            PremiumOfflineMutationPolicy.shouldAttemptNetwork(false)
        )
        XCTAssertFalse(
            PremiumOfflineMutationPolicy.shouldQueueRemoteMutation(
                previouslySynced: false,
                canAttemptPremiumSync: false
            )
        )
    }

    func testConfirmedGrantPersistsCacheForAuthenticatedUser() {
        let output = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .active(productId: productID, expiration: later),
                confirmedUserId: userA,
                currentUserId: userA,
                isAuthenticated: true,
                cache: nil,
                previousIsPremium: false,
                previousServerUserId: nil,
                previousStrictEnabled: false,
                now: now
            )
        )

        XCTAssertTrue(output.isPremium)
        XCTAssertTrue(output.hasServerConfirmedPremiumAccess)
        XCTAssertEqual(output.persistCache?.userId, userA)
        XCTAssertEqual(output.persistCache?.expiresAt, later)
        XCTAssertFalse(output.clearCache)
    }

    func testEmptyCandidatesBeforeSessionAreUnavailableNotFree() {
        let state = PremiumEntitlementResolutionPolicy.emptyCandidateState(
            authenticatedUserId: nil,
            serverReadCompleted: false,
            serverReadFailed: false,
            serverGrant: nil,
            sawUnverifiedPremiumTransaction: false,
            storeKitStatusCheckFailed: false,
            productsLoaded: false
        )
        XCTAssertEqual(
            PremiumEntitlementContinuityPolicy.classify(state),
            .transient
        )
        XCTAssertFalse(state.grantsPremiumAccess)
        if case .unavailable = state {
        } else {
            XCTFail("Pre-session empty candidates must be unavailable, not \(state)")
        }
    }

    func testEmptyCandidatesConfirmFreeOnlyAfterAuthenticatedServerRead() {
        let state = PremiumEntitlementResolutionPolicy.emptyCandidateState(
            authenticatedUserId: userA,
            serverReadCompleted: true,
            serverReadFailed: false,
            serverGrant: nil,
            sawUnverifiedPremiumTransaction: false,
            storeKitStatusCheckFailed: false,
            productsLoaded: true
        )
        XCTAssertEqual(state, .free)
    }

    func testConfirmedFreeDoesNotClearCacheUntilBoundToThatUser() {
        let cache = grantCache(userId: userA)
        let beforeSession = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .free,
                confirmedUserId: nil,
                currentUserId: nil,
                isAuthenticated: false,
                cache: cache,
                previousIsPremium: true,
                previousServerUserId: userA,
                previousStrictEnabled: true,
                now: now
            )
        )
        XCTAssertFalse(beforeSession.clearCache)

        let sameUser = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .free,
                confirmedUserId: userA,
                currentUserId: userA,
                isAuthenticated: true,
                cache: cache,
                previousIsPremium: true,
                previousServerUserId: userA,
                previousStrictEnabled: true,
                now: now
            )
        )
        XCTAssertTrue(sameUser.clearCache)
        XCTAssertFalse(sameUser.isPremium)
    }

    func testRestoredCacheDoesNotGrantADifferentSignedInAccount() {
        let restored = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .unavailable(message: "Restoring saved Premium status."),
                confirmedUserId: nil,
                currentUserId: nil,
                isAuthenticated: false,
                cache: grantCache(userId: userA),
                previousIsPremium: false,
                previousServerUserId: nil,
                previousStrictEnabled: false,
                now: now
            )
        )
        XCTAssertTrue(restored.isPremium)
        XCTAssertEqual(restored.serverConfirmedUserId, userA)

        let otherAccount = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: .unavailable(message: "offline"),
                confirmedUserId: nil,
                currentUserId: userB,
                isAuthenticated: true,
                cache: grantCache(userId: userA),
                previousIsPremium: restored.isPremium,
                previousServerUserId: restored.serverConfirmedUserId,
                previousStrictEnabled: false,
                now: now
            )
        )
        XCTAssertFalse(otherAccount.isPremium)
        XCTAssertFalse(otherAccount.hasServerConfirmedPremiumAccess)
        XCTAssertFalse(otherAccount.clearCache)
    }

    func testCacheStoreRoundTrip() {
        let suiteName = "PremiumEntitlementCacheStoreTests.\(UUID().uuidString)"
        let suite = UserDefaults(suiteName: suiteName)!
        defer {
            suite.removePersistentDomain(forName: suiteName)
        }

        let record = grantCache(userId: userA)
        PremiumEntitlementCacheStore.save(record, to: suite)
        let loaded = PremiumEntitlementCacheStore.load(from: suite)
        XCTAssertEqual(loaded?.userId, userA)
        XCTAssertEqual(loaded?.kind, .active)
        PremiumEntitlementCacheStore.clear(in: suite)
        XCTAssertNil(PremiumEntitlementCacheStore.load(from: suite))
    }
}
