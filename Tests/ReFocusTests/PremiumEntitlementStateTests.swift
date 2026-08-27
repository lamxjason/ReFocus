import Foundation
import XCTest
@testable import ReFocus

final class PremiumEntitlementStateTests: XCTestCase {
    private let productID = "com.refocus.premium.yearly"
    private let expiration = Date(timeIntervalSince1970: 2_000_000_000)

    func testOnlyActiveAndGracePeriodGrantPremiumAccess() {
        XCTAssertTrue(
            PremiumEntitlementState.active(
                productId: productID,
                expiration: expiration
            ).grantsPremiumAccess
        )
        XCTAssertTrue(
            PremiumEntitlementState.gracePeriod(
                productId: productID,
                expiration: expiration
            ).grantsPremiumAccess
        )

        let deniedStates: [PremiumEntitlementState] = [
            .loading,
            .free,
            .purchasing(productId: productID),
            .pending,
            .billingRetry(productId: productID, expiration: expiration),
            .expired,
            .revoked,
            .unavailable(message: "The App Store is unavailable."),
            .verificationFailed(message: "The purchase could not be verified."),
        ]

        for state in deniedStates {
            XCTAssertFalse(state.grantsPremiumAccess, "\(state) unexpectedly granted Premium")
        }
    }

    func testStrictSessionCanOnlyStartWithPremiumAccess() {
        XCTAssertEqual(
            HowStrictPlanner.selecting(
                .locked,
                isPremium: PremiumEntitlementState.active(
                    productId: productID,
                    expiration: expiration
                ).grantsPremiumAccess
            ),
            .applied(.locked)
        )
        XCTAssertEqual(
            HowStrictPlanner.selecting(
                .locked,
                isPremium: PremiumEntitlementState.billingRetry(
                    productId: productID,
                    expiration: expiration
                ).grantsPremiumAccess
            ),
            .requiresPlan
        )
        XCTAssertEqual(
            HowStrictPlanner.selecting(
                .locked,
                isPremium: PremiumEntitlementState.revoked.grantsPremiumAccess
            ),
            .requiresPlan
        )
    }

    func testEntitlementLapseNeverStrandsAnActiveSession() {
        let deniedStates: [PremiumEntitlementState] = [
            .free,
            .billingRetry(productId: productID, expiration: expiration),
            .expired,
            .revoked,
            .verificationFailed(message: "The purchase could not be verified."),
        ]

        for state in deniedStates {
            XCTAssertEqual(
                HowStrictPlanner.selecting(.soft, isPremium: state.grantsPremiumAccess),
                .applied(.soft),
                "\(state) blocked Soft leave-early"
            )
        }
    }

    func testUserCancellationIsNotReportedAsPurchaseFailure() {
        XCTAssertTrue(PremiumPurchaseOutcome.cancelled.wasCancelled)
        XCTAssertFalse(
            PremiumPurchaseOutcome.failed(message: "The App Store is unavailable.").wasCancelled
        )
    }

    func testOnlyServerConfirmedSubscriptionCompletesPurchase() {
        XCTAssertTrue(PremiumPurchaseOutcome.purchased.completedPurchase)
        XCTAssertFalse(PremiumPurchaseOutcome.pending.completedPurchase)
        XCTAssertFalse(PremiumPurchaseOutcome.accountRequired.completedPurchase)
        XCTAssertFalse(
            PremiumPurchaseOutcome.failed(message: "Still confirming.").completedPurchase
        )
    }

    func testUnverifiedRenewalInfoNeverGrantsGracePeriodAccess() {
        XCTAssertFalse(
            PremiumRenewalProofPolicy.grantsGracePeriodAccess(
                renewalInfoVerified: false,
                graceExpiration: expiration,
                now: expiration.addingTimeInterval(-60)
            )
        )
    }

    func testExpiredGracePeriodNeverGrantsAccess() {
        XCTAssertFalse(
            PremiumRenewalProofPolicy.grantsGracePeriodAccess(
                renewalInfoVerified: true,
                graceExpiration: expiration,
                now: expiration
            )
        )
    }

    func testRestoreKeepsOtherAccountDistinctFromRetry() {
        XCTAssertEqual(
            PremiumRestoreOutcomePolicy.classify(
                entitlement: .verificationFailed(
                    message: PremiumAccountMismatchCopy.entitlementMessage
                )
            ),
            .belongsToAnotherAccount
        )
        XCTAssertEqual(
            PremiumRestoreOutcomePolicy.classify(
                entitlement: .unavailable(message: "Premium status is temporarily unavailable.")
            ),
            .checkFailed
        )
        XCTAssertEqual(
            PremiumRestoreOutcomePolicy.classify(entitlement: .expired),
            .noEntitlement
        )
        XCTAssertEqual(
            PremiumRestoreOutcomePolicy.classify(
                entitlement: .billingRetry(productId: productID, expiration: expiration)
            ),
            .noEntitlement
        )
        XCTAssertEqual(
            PremiumRestoreOutcomePolicy.classify(
                entitlement: .active(productId: productID, expiration: expiration)
            ),
            .restored
        )
        XCTAssertEqual(
            PremiumRestoreOutcomePolicy.classify(
                entitlement: .unavailable(message: "The App Store is temporarily unavailable.")
            ),
            .checkFailed
        )
    }

    func testVerifiedUnexpiredGracePeriodGrantsAccess() {
        XCTAssertTrue(
            PremiumRenewalProofPolicy.grantsGracePeriodAccess(
                renewalInfoVerified: true,
                graceExpiration: expiration,
                now: expiration.addingTimeInterval(-60)
            )
        )
    }

    func testInlineFirstConsumableIsFulfilledWithoutBankingCredit() {
        XCTAssertEqual(
            PremiumConsumableFulfillmentPolicy.decision(
                arrival: .inline,
                wasHandled: false,
                wasBanked: false
            ),
            .recordAndReserveInline
        )
    }

    func testListenerFirstConsumableBanksThenInlineConsumesExactCredit() {
        XCTAssertEqual(
            PremiumConsumableFulfillmentPolicy.decision(
                arrival: .listener,
                wasHandled: false,
                wasBanked: false
            ),
            .recordAndBank
        )
        XCTAssertEqual(
            PremiumConsumableFulfillmentPolicy.decision(
                arrival: .inline,
                wasHandled: true,
                wasBanked: true
            ),
            .reserveBankedForInline
        )
    }

    func testRepeatedConsumableDeliveryIsNoOp() {
        XCTAssertEqual(
            PremiumConsumableFulfillmentPolicy.decision(
                arrival: .listener,
                wasHandled: true,
                wasBanked: false
            ),
            .noOp
        )
    }

    func testAuthenticatedLapsedAccountRetainsOnlySessionCleanupSync() {
        XCTAssertEqual(
            PremiumSyncAccessPolicy.scope(
                authenticated: true,
                hasAccountScopedPremium: false
            ),
            .activeSessionCleanup
        )
    }

    func testSignedOutAccountRetainsNoServerSync() {
        XCTAssertEqual(
            PremiumSyncAccessPolicy.scope(
                authenticated: false,
                hasAccountScopedPremium: false
            ),
            .none
        )
    }

    func testCleanupReceiptCanPersistOnlyForMatchingActiveSession() {
        XCTAssertTrue(
            PremiumSyncAccessPolicy.canPersistSessionCleanup(
                authenticated: true,
                hasAccountScopedPremium: false,
                matchesActiveSession: true
            )
        )
        XCTAssertFalse(
            PremiumSyncAccessPolicy.canPersistSessionCleanup(
                authenticated: true,
                hasAccountScopedPremium: false,
                matchesActiveSession: false
            )
        )
    }

    func testStalePendingEmergencyExitExpiresIntoABankedCredit() {
        let currentSession = UUID()
        let otherSession = UUID()
        let reservedAt = expiration.addingTimeInterval(-16 * 60)
        let pending = PremiumEmergencyExitRedemption(
            transactionId: "tx-stuck",
            sessionId: otherSession,
            reservedAt: reservedAt
        )

        XCTAssertEqual(
            PremiumEmergencyExitPendingPolicy.decision(
                pending: pending,
                requestedSessionId: currentSession,
                now: expiration
            ),
            .expireIntoBank(transactionId: "tx-stuck")
        )

        let expired = PremiumEmergencyExitExpirePolicy.expireIntoBank(
            pending: [pending],
            banked: [],
            transactionId: "tx-stuck"
        )
        XCTAssertTrue(expired.pending.isEmpty)
        XCTAssertEqual(expired.banked, ["tx-stuck"])
    }

    func testSameSessionPendingEmergencyExitIsHonored() {
        let session = UUID()
        XCTAssertEqual(
            PremiumEmergencyExitPendingPolicy.decision(
                pending: PremiumEmergencyExitRedemption(
                    transactionId: "tx-live",
                    sessionId: session,
                    reservedAt: expiration
                ),
                requestedSessionId: session,
                now: expiration.addingTimeInterval(60)
            ),
            .honorSameSession
        )
    }

    func testFreshOtherSessionPendingEmergencyExitStillWaits() {
        XCTAssertEqual(
            PremiumEmergencyExitPendingPolicy.decision(
                pending: PremiumEmergencyExitRedemption(
                    transactionId: "tx-live",
                    sessionId: UUID(),
                    reservedAt: expiration
                ),
                requestedSessionId: UUID(),
                now: expiration.addingTimeInterval(60)
            ),
            .waitForOutstanding
        )
    }

    func testRefundClawsBackUnusedBankedOrPendingCredit() {
        let pending = PremiumEmergencyExitRedemption(
            transactionId: "tx-refund",
            sessionId: UUID(),
            reservedAt: expiration
        )
        let fromPending = PremiumConsumableRefundPolicy.apply(
            transactionId: "tx-refund",
            pending: [pending],
            banked: ["other"]
        )
        XCTAssertTrue(fromPending.didClawBack)
        XCTAssertTrue(fromPending.pending.isEmpty)
        XCTAssertEqual(fromPending.banked, ["other"])

        let fromBanked = PremiumConsumableRefundPolicy.apply(
            transactionId: "tx-refund",
            pending: [],
            banked: ["tx-refund", "keep"]
        )
        XCTAssertTrue(fromBanked.didClawBack)
        XCTAssertEqual(fromBanked.banked, ["keep"])

        let alreadyUsed = PremiumConsumableRefundPolicy.apply(
            transactionId: "tx-refund",
            pending: [],
            banked: ["keep"]
        )
        XCTAssertFalse(alreadyUsed.didClawBack)
        XCTAssertEqual(alreadyUsed.banked, ["keep"])
    }

    func testPendingEmergencyExitIsNotConsumedWhileSessionRemainsActive() {
        let sessionID = UUID()
        XCTAssertFalse(
            PremiumEmergencyExitRedemptionPolicy.canComplete(
                pendingSessionId: sessionID,
                endedSessionId: sessionID,
                hasActiveSession: true,
                enforcementConfirmedInactive: true
            )
        )
    }

    func testPendingEmergencyExitCompletesAfterMatchingDeactivation() {
        let sessionID = UUID()
        XCTAssertTrue(
            PremiumEmergencyExitRedemptionPolicy.canComplete(
                pendingSessionId: sessionID,
                endedSessionId: sessionID,
                hasActiveSession: false,
                enforcementConfirmedInactive: true
            )
        )
    }

    func testPendingEmergencyExitRemainsRetryableWhenBlockerRemovalFails() {
        let sessionID = UUID()
        XCTAssertFalse(
            PremiumEmergencyExitRedemptionPolicy.canComplete(
                pendingSessionId: sessionID,
                endedSessionId: sessionID,
                hasActiveSession: false,
                enforcementConfirmedInactive: false
            )
        )
    }

    func testRelaunchCanCompletePendingExitWhenNoSessionRemainsActive() {
        XCTAssertTrue(
            PremiumEmergencyExitRedemptionPolicy.canComplete(
                pendingSessionId: UUID(),
                endedSessionId: nil,
                hasActiveSession: false,
                enforcementConfirmedInactive: true
            )
        )
    }
}
