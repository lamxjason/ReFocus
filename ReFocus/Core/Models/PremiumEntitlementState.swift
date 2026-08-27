import Foundation

enum PremiumEntitlementState: Equatable, Sendable {
    case loading
    case free
    case purchasing(productId: String)
    case pending
    case active(productId: String, expiration: Date?)
    case gracePeriod(productId: String, expiration: Date?)
    case billingRetry(productId: String, expiration: Date?)
    case expired
    case revoked
    case unavailable(message: String)
    case verificationFailed(message: String)

    var grantsPremiumAccess: Bool {
        switch self {
        case .active, .gracePeriod:
            true
        case .loading,
             .free,
             .purchasing,
             .pending,
             .billingRetry,
             .expired,
             .revoked,
             .unavailable,
             .verificationFailed:
            false
        }
    }
}

enum PremiumRestoreClassification: Equatable, Sendable {
    case restored
    case noEntitlement
    case checkFailed
    case belongsToAnotherAccount
}

enum PremiumAccountMismatchCopy {
    static let entitlementMessage =
        "This App Store purchase belongs to another account."
    static let restoreError =
        "This App Store purchase belongs to another ReFocus account. Sign in with that account, or contact support."
}

enum PremiumRestoreOutcomePolicy {
    static func classify(
        entitlement: PremiumEntitlementState
    ) -> PremiumRestoreClassification {
        if case .verificationFailed(let message) = entitlement,
           message == PremiumAccountMismatchCopy.entitlementMessage {
            return .belongsToAnotherAccount
        }
        switch entitlement {
        case .active, .gracePeriod:
            return .restored
        case .free, .billingRetry, .expired, .revoked:
            return .noEntitlement
        case .loading, .purchasing, .pending, .unavailable, .verificationFailed:
            return .checkFailed
        }
    }
}

enum PremiumPurchaseOutcome: Equatable, Sendable {
    case purchased
    case cancelled
    case pending
    case accountRequired
    case failed(message: String)

    var completedPurchase: Bool {
        self == .purchased
    }

    var wasCancelled: Bool {
        self == .cancelled
    }
}

enum PremiumRenewalProofPolicy {
    static func grantsGracePeriodAccess(
        renewalInfoVerified: Bool,
        graceExpiration: Date?,
        now: Date = Date()
    ) -> Bool {
        guard renewalInfoVerified, let graceExpiration else { return false }
        return graceExpiration > now
    }
}

enum PremiumConsumableArrival: Equatable, Sendable {
    case inline
    case listener
}

enum PremiumConsumableFulfillmentDecision: Equatable, Sendable {
    case recordAndReserveInline
    case recordAndBank
    case reserveBankedForInline
    case noOp
}

enum PremiumConsumableFulfillmentPolicy {
    static func decision(
        arrival: PremiumConsumableArrival,
        wasHandled: Bool,
        wasBanked: Bool
    ) -> PremiumConsumableFulfillmentDecision {
        switch (arrival, wasHandled, wasBanked) {
        case (.inline, true, true):
            return .reserveBankedForInline
        case (.inline, true, false):
            return .noOp
        case (.inline, false, _):
            return .recordAndReserveInline
        case (.listener, false, _):
            return .recordAndBank
        case (.listener, true, _):
            return .noOp
        }
    }
}

struct PremiumEmergencyExitRedemption: Codable, Equatable, Sendable {
    let transactionId: String
    let sessionId: UUID
    let reservedAt: Date
}

enum PremiumEmergencyExitPendingDecision: Equatable, Sendable {
    case allowNewPurchase
    case honorSameSession
    case waitForOutstanding
    case expireIntoBank(transactionId: String)
}

enum PremiumEmergencyExitPendingPolicy {
    static let outstandingInterval: TimeInterval = 15 * 60

    static func decision(
        pending: PremiumEmergencyExitRedemption?,
        requestedSessionId: UUID,
        now: Date = Date()
    ) -> PremiumEmergencyExitPendingDecision {
        guard let pending else { return .allowNewPurchase }
        if pending.sessionId == requestedSessionId {
            return .honorSameSession
        }
        if now.timeIntervalSince(pending.reservedAt) >= outstandingInterval {
            return .expireIntoBank(transactionId: pending.transactionId)
        }
        return .waitForOutstanding
    }
}

enum PremiumEmergencyExitExpirePolicy {
    static func expireIntoBank(
        pending: [PremiumEmergencyExitRedemption],
        banked: [String],
        transactionId: String
    ) -> (pending: [PremiumEmergencyExitRedemption], banked: [String]) {
        let remaining = pending.filter { $0.transactionId != transactionId }
        var nextBanked = banked
        if !nextBanked.contains(transactionId) {
            nextBanked.append(transactionId)
        }
        return (remaining, nextBanked)
    }
}

enum PremiumConsumableRefundPolicy {
    static func apply(
        transactionId: String,
        pending: [PremiumEmergencyExitRedemption],
        banked: [String]
    ) -> (pending: [PremiumEmergencyExitRedemption], banked: [String], didClawBack: Bool) {
        let nextPending = pending.filter { $0.transactionId != transactionId }
        let nextBanked = banked.filter { $0 != transactionId }
        let didClawBack = nextPending.count != pending.count || nextBanked.count != banked.count
        return (nextPending, nextBanked, didClawBack)
    }
}

enum PremiumEmergencyExitRedemptionPolicy {
    static func canComplete(
        pendingSessionId: UUID,
        endedSessionId: UUID?,
        hasActiveSession: Bool,
        enforcementConfirmedInactive: Bool
    ) -> Bool {
        guard !hasActiveSession, enforcementConfirmedInactive else { return false }
        guard let endedSessionId else { return true }
        return endedSessionId == pendingSessionId
    }
}

enum PremiumSyncAccessScope: Equatable, Sendable {
    case paid
    case activeSessionCleanup
    case none
}

enum PremiumSyncAccessPolicy {
    static func scope(
        authenticated: Bool,
        hasAccountScopedPremium: Bool
    ) -> PremiumSyncAccessScope {
        guard authenticated else { return .none }
        return hasAccountScopedPremium ? .paid : .activeSessionCleanup
    }

    static func canPersistSessionCleanup(
        authenticated: Bool,
        hasAccountScopedPremium: Bool,
        matchesActiveSession: Bool
    ) -> Bool {
        authenticated && (hasAccountScopedPremium || matchesActiveSession)
    }
}

/// Last server-confirmed Premium grant persisted across relaunch.
struct PremiumEntitlementCacheRecord: Equatable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case active
        case gracePeriod
    }

    var userId: UUID
    var kind: Kind
    var productId: String?
    var expiresAt: Date?
    var confirmedAt: Date

    var state: PremiumEntitlementState {
        switch kind {
        case .active:
            return .active(productId: productId ?? "", expiration: expiresAt)
        case .gracePeriod:
            return .gracePeriod(productId: productId ?? "", expiration: expiresAt)
        }
    }

    static func fromGrant(
        _ state: PremiumEntitlementState,
        userId: UUID,
        confirmedAt: Date
    ) -> PremiumEntitlementCacheRecord? {
        switch state {
        case .active(let productId, let expiration):
            return PremiumEntitlementCacheRecord(
                userId: userId,
                kind: .active,
                productId: productId,
                expiresAt: expiration,
                confirmedAt: confirmedAt
            )
        case .gracePeriod(let productId, let expiration):
            return PremiumEntitlementCacheRecord(
                userId: userId,
                kind: .gracePeriod,
                productId: productId,
                expiresAt: expiration,
                confirmedAt: confirmedAt
            )
        default:
            return nil
        }
    }
}

enum PremiumEntitlementCacheStore {
    static let defaultsKey = "premium.serverConfirmedEntitlement"

    static func load(from defaults: UserDefaults = .standard) -> PremiumEntitlementCacheRecord? {
        guard let data = defaults.data(forKey: defaultsKey) else { return nil }
        return try? JSONDecoder().decode(PremiumEntitlementCacheRecord.self, from: data)
    }

    static func save(
        _ record: PremiumEntitlementCacheRecord,
        to defaults: UserDefaults = .standard
    ) {
        guard let data = try? JSONEncoder().encode(record) else { return }
        defaults.set(data, forKey: defaultsKey)
    }

    static func clear(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: defaultsKey)
    }
}

enum PremiumEntitlementClassification: Equatable, Sendable {
    case confirmedGrant
    case confirmedLoss
    case transient
}

enum PremiumSyncLaunchDecision: Equatable, Sendable {
    case tryBootstrap
    case keepExisting
    case disableSync
    case idle
}

enum PremiumEntitlementCacheGrant: Equatable, Sendable {
    case serverConfirmed
    case localPremiumOnly
    case none
}

/// Keeps a confirmed paying user paying when StoreKit/server cannot be reached.
enum PremiumEntitlementContinuityPolicy {
    static let unboundedGrantHonorInterval: TimeInterval = 48 * 60 * 60

    struct ApplyInput: Equatable, Sendable {
        var resolved: PremiumEntitlementState
        var confirmedUserId: UUID?
        var currentUserId: UUID?
        var isAuthenticated: Bool
        var cache: PremiumEntitlementCacheRecord?
        var previousIsPremium: Bool
        var previousServerUserId: UUID?
        var previousStrictEnabled: Bool
        var now: Date
    }

    struct ApplyOutput: Equatable, Sendable {
        var entitlementState: PremiumEntitlementState
        var isPremium: Bool
        var hasServerConfirmedPremiumAccess: Bool
        var serverConfirmedUserId: UUID?
        var persistCache: PremiumEntitlementCacheRecord?
        var clearCache: Bool
        var clearStrictPreference: Bool
    }

    static func classify(_ state: PremiumEntitlementState) -> PremiumEntitlementClassification {
        switch state {
        case .active, .gracePeriod:
            return .confirmedGrant
        case .free, .expired, .revoked, .billingRetry:
            return .confirmedLoss
        case .loading, .purchasing, .pending, .unavailable, .verificationFailed:
            return .transient
        }
    }

    static func isUnexpired(_ record: PremiumEntitlementCacheRecord, now: Date) -> Bool {
        if let expiresAt = record.expiresAt {
            return expiresAt > now
        }
        return now < record.confirmedAt.addingTimeInterval(unboundedGrantHonorInterval)
    }

    static func cacheGrant(
        _ record: PremiumEntitlementCacheRecord,
        currentUserId: UUID?,
        now: Date
    ) -> PremiumEntitlementCacheGrant {
        guard isUnexpired(record, now: now) else { return .none }
        if let currentUserId {
            return record.userId == currentUserId ? .serverConfirmed : .none
        }
        return .localPremiumOnly
    }

    static func shouldHonorCache(
        _ record: PremiumEntitlementCacheRecord,
        currentUserId: UUID?,
        now: Date
    ) -> Bool {
        cacheGrant(record, currentUserId: currentUserId, now: now) == .serverConfirmed
    }

    static func shouldClearStrictPreference(_ state: PremiumEntitlementState) -> Bool {
        classify(state) == .confirmedLoss
    }

    static func launchDecision(
        classification: PremiumEntitlementClassification,
        isPremium: Bool,
        isSyncEnabled: Bool
    ) -> PremiumSyncLaunchDecision {
        switch classification {
        case .confirmedLoss:
            return isSyncEnabled ? .disableSync : .idle
        case .confirmedGrant:
            return isSyncEnabled ? .tryBootstrap : .idle
        case .transient:
            if isPremium && isSyncEnabled {
                return .tryBootstrap
            }
            return .keepExisting
        }
    }

    static func apply(_ input: ApplyInput) -> ApplyOutput {
        switch classify(input.resolved) {
        case .confirmedGrant:
            let serverOK = input.confirmedUserId != nil
                && input.confirmedUserId == input.currentUserId
                && input.isAuthenticated
            let persist: PremiumEntitlementCacheRecord?
            if serverOK, let userId = input.confirmedUserId {
                persist = PremiumEntitlementCacheRecord.fromGrant(
                    input.resolved,
                    userId: userId,
                    confirmedAt: input.now
                )
            } else {
                persist = nil
            }
            return ApplyOutput(
                entitlementState: input.resolved,
                isPremium: true,
                hasServerConfirmedPremiumAccess: serverOK,
                serverConfirmedUserId: serverOK ? input.confirmedUserId : nil,
                persistCache: persist,
                clearCache: false,
                clearStrictPreference: false
            )

        case .confirmedLoss:
            let cacheUserId = input.cache?.userId
            let lossBoundToCachedUser = input.currentUserId != nil
                && input.currentUserId == cacheUserId
            return ApplyOutput(
                entitlementState: input.resolved,
                isPremium: false,
                hasServerConfirmedPremiumAccess: false,
                serverConfirmedUserId: nil,
                persistCache: nil,
                clearCache: lossBoundToCachedUser,
                clearStrictPreference: input.previousStrictEnabled
            )

        case .transient:
            if let cache = input.cache {
                switch cacheGrant(cache, currentUserId: input.currentUserId, now: input.now) {
                case .serverConfirmed:
                    return ApplyOutput(
                        entitlementState: input.resolved,
                        isPremium: true,
                        hasServerConfirmedPremiumAccess: true,
                        serverConfirmedUserId: cache.userId,
                        persistCache: nil,
                        clearCache: false,
                        clearStrictPreference: false
                    )
                case .localPremiumOnly:
                    return ApplyOutput(
                        entitlementState: input.resolved,
                        isPremium: true,
                        hasServerConfirmedPremiumAccess: false,
                        serverConfirmedUserId: cache.userId,
                        persistCache: nil,
                        clearCache: false,
                        clearStrictPreference: false
                    )
                case .none:
                    break
                }
            }

            let accountChanged = input.currentUserId != nil
                && input.previousServerUserId != nil
                && input.currentUserId != input.previousServerUserId
            if input.previousIsPremium && !accountChanged {
                let keepServer = input.previousServerUserId != nil
                    && input.previousServerUserId == input.currentUserId
                return ApplyOutput(
                    entitlementState: input.resolved,
                    isPremium: true,
                    hasServerConfirmedPremiumAccess: keepServer,
                    serverConfirmedUserId: keepServer ? input.previousServerUserId : nil,
                    persistCache: nil,
                    clearCache: false,
                    clearStrictPreference: false
                )
            }

            return ApplyOutput(
                entitlementState: input.resolved,
                isPremium: false,
                hasServerConfirmedPremiumAccess: false,
                serverConfirmedUserId: nil,
                persistCache: nil,
                clearCache: false,
                clearStrictPreference: false
            )
        }
    }
}

/// Queue a remote mutation for previously-synced rows even when Premium
/// cannot be confirmed this instant. Network still requires a live grant.
enum PremiumOfflineMutationPolicy {
    static func shouldQueueRemoteMutation(
        previouslySynced: Bool,
        canAttemptPremiumSync: Bool
    ) -> Bool {
        previouslySynced || canAttemptPremiumSync
    }

    static func shouldAttemptNetwork(_ canAttemptPremiumSync: Bool) -> Bool {
        canAttemptPremiumSync
    }
}

/// Empty StoreKit-candidate path. Never confirm `.free` until this account's
/// server projection has been read. A pre-session or failed read is transient.
enum PremiumEntitlementResolutionPolicy {
    static func emptyCandidateState(
        authenticatedUserId: UUID?,
        serverReadCompleted: Bool,
        serverReadFailed: Bool,
        serverGrant: PremiumEntitlementState?,
        sawUnverifiedPremiumTransaction: Bool,
        storeKitStatusCheckFailed: Bool,
        productsLoaded: Bool
    ) -> PremiumEntitlementState {
        if let serverGrant, authenticatedUserId != nil {
            return serverGrant
        }
        if sawUnverifiedPremiumTransaction {
            return .verificationFailed(
                message: "The App Store purchase could not be verified."
            )
        }
        if storeKitStatusCheckFailed && productsLoaded {
            return .unavailable(message: "The App Store is temporarily unavailable.")
        }
        if serverReadFailed {
            return .unavailable(message: "Premium status is temporarily unavailable.")
        }
        if authenticatedUserId == nil || !serverReadCompleted {
            return .unavailable(message: "Premium status is still being restored.")
        }
        return .free
    }
}
