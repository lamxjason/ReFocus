import Combine
import Foundation
import StoreKit

/// Manages premium subscriptions and paid escape-hatch purchases.
@MainActor
final class PremiumManager: ObservableObject {
    static let shared = PremiumManager()

    // MARK: - Product IDs

    static let legacyStrictModeProductId = "com.refocus.premium.strictmode"
    static let monthlyProductId = "com.refocus.premium.monthly"
    static let yearlyProductId = "com.refocus.premium.yearly"
    static let subscriptionProductIds = [
        yearlyProductId,
        monthlyProductId
    ]
    static let legacyPremiumProductIds = [
        legacyStrictModeProductId
    ]

    // Consumable product for emergency exit (strict mode escape hatch)
    static let emergencyExitProductId = "com.refocus.emergency.exit"  // $1.99
    static let consumableProductIds = [
        emergencyExitProductId
    ]

    // MARK: - Published State

    @Published private(set) var isPremium: Bool = false
    @Published private(set) var entitlementState: PremiumEntitlementState = .loading
    @Published private(set) var lastPurchaseOutcome: PremiumPurchaseOutcome?
    @Published private(set) var hasServerConfirmedPremiumAccess: Bool = false
    @Published private(set) var isStrictModeEnabled: Bool = false
    @Published private(set) var products: [Product] = []
    @Published private(set) var overrideProducts: [Product] = []
    @Published private(set) var purchaseError: String?
    @Published private(set) var purchaseSystemDetail: String?
    @Published private(set) var syncActivationError: String?
    @Published private(set) var isLoading: Bool = false

    var canUsePremiumSync: Bool {
        isPremium &&
            hasServerConfirmedPremiumAccess &&
            serverConfirmedUserId == SupabaseManager.shared.currentUserId &&
            SupabaseManager.shared.isAuthenticated
    }

    // MARK: - Private

    private var transactionListener: Task<Void, Never>?
    private var subscriptionStatusListener: Task<Void, Never>?
    private var authStateCancellable: AnyCancellable?
    private var authReconciliationTask: Task<Void, Never>?
    private let serverEntitlementClient = PremiumServerEntitlementClient.shared
    private var entitlementRefreshGeneration = 0
    private var serverConfirmedUserId: UUID?
    private static let strictModeKey = "strictModeEnabled"
    private static let emergencyExitCreditKey = "emergencyExitCreditCount"
    private static let creditedTransactionIdsKey = "creditedConsumableTransactionIds"
    private static let bankedTransactionIdsKey = "bankedConsumableTransactionIds"
    private static let consumableLedgerKey = "premiumConsumableFulfillmentLedger"
    #if DEBUG
    nonisolated static let qaPreviewPremiumAccessKey = "refocus.qa.previewPremiumAccess"
    nonisolated static let qaForceUnpaidPremiumAccessKey = "refocus.qa.forceUnpaidPremiumAccess"
    #endif

    private init() {
        // Load local strict mode preference
        isStrictModeEnabled = UserDefaults.standard.bool(forKey: Self.strictModeKey)
        restoreCachedEntitlementIfHonorable()

        // Start listening for transactions
        transactionListener = listenForTransactions()
        subscriptionStatusListener = listenForSubscriptionStatusChanges()
        authStateCancellable = SupabaseManager.shared.$currentUserId
            .removeDuplicates()
            .sink { [weak self] userId in
                Task { @MainActor in
                    self?.authenticatedUserDidChange(to: userId)
                }
            }

        // Load products and check entitlements
        Task {
            await loadProducts()
            await checkPremiumStatus()
        }
    }

    deinit {
        transactionListener?.cancel()
        subscriptionStatusListener?.cancel()
        authReconciliationTask?.cancel()
        // AnyCancellable releases its subscription automatically. Accessing
        // it from Swift 6's nonisolated deinit would cross the MainActor.
    }

    // MARK: - Products

    func loadProducts() async {
        isLoading = true
        purchaseError = nil
        purchaseSystemDetail = nil

        do {
            let fetchedProducts = try await Product.products(for: Self.subscriptionProductIds)
            products = Self.sortedSubscriptionProducts(fetchedProducts)

            let fetchedProductIds = Set(fetchedProducts.map(\.id))
            let missingProductIds = Set(Self.subscriptionProductIds).subtracting(fetchedProductIds)
            if !missingProductIds.isEmpty {
                print("Missing subscription products: \(missingProductIds.sorted().joined(separator: ", "))")
            }

            // Load active consumable products only. Deprecated override packs are not sold.
            overrideProducts = try await Product.products(for: Self.consumableProductIds)
            overrideProducts.sort { $0.price < $1.price }
        } catch {
            print("Failed to load products: \(error)")
            purchaseSystemDetail = error.localizedDescription
            purchaseError = "Yearly plan did not load. Try again."
        }

        isLoading = false
    }

    /// Get the emergency exit product ($1.99)
    var emergencyExitProduct: Product? {
        overrideProducts.first { $0.id == Self.emergencyExitProductId }
    }

    /// Unused emergency-exit purchases that completed outside the inline flow
    /// (Ask to Buy approvals, interrupted purchases, crash before finish).
    /// Banked by the transaction listener and consumed before charging again,
    /// so a paid exit is never lost.
    private var legacyEmergencyExitCredits: Int {
        get { UserDefaults.standard.integer(forKey: Self.emergencyExitCreditKey) }
        set { UserDefaults.standard.set(max(0, newValue), forKey: Self.emergencyExitCreditKey) }
    }

    /// Purchase emergency exit for strict mode session
    func purchaseEmergencyExit() async -> Bool {
        guard let state = TimerSyncManager.shared.timerState, state.isActive else {
            purchaseError = "There is no active focus session to exit."
            return false
        }
        let sessionId = state.activeSessionId ?? state.id

        var ledger = consumableLedger()
        switch PremiumEmergencyExitPendingPolicy.decision(
            pending: ledger.pendingRedemptions.first,
            requestedSessionId: sessionId
        ) {
        case .honorSameSession:
            return true
        case .waitForOutstanding:
            purchaseError = "Your previous emergency exit is still being completed."
            return false
        case .expireIntoBank(let transactionId):
            let expired = PremiumEmergencyExitExpirePolicy.expireIntoBank(
                pending: ledger.pendingRedemptions,
                banked: ledger.bankedTransactionIds,
                transactionId: transactionId
            )
            ledger.pendingRedemptions = expired.pending
            ledger.bankedTransactionIds = expired.banked
            persistConsumableLedger(ledger)
        case .allowNewPurchase:
            break
        }

        // Honor a banked credit from an out-of-band completion first —
        // never charge twice for an exit the user already paid for.
        if reserveAnyBankedEmergencyExitCredit(
            for: sessionId,
            ledger: &ledger
        ) {
            return true
        }

        guard let product = emergencyExitProduct else {
            purchaseError = "Emergency exit is not available."
            return false
        }

        return await purchaseWithOutcome(
            product,
            emergencyExitSessionId: sessionId
        ).completedPurchase
    }

    // MARK: - Purchases

    func purchase(_ product: Product) async -> Bool {
        await purchaseWithOutcome(product).completedPurchase
    }

    func purchaseWithOutcome(_ product: Product) async -> PremiumPurchaseOutcome {
        await purchaseWithOutcome(product, emergencyExitSessionId: nil)
    }

    private func purchaseWithOutcome(
        _ product: Product,
        emergencyExitSessionId: UUID?
    ) async -> PremiumPurchaseOutcome {
        let isSubscription = Self.isSubscriptionProductId(product.id)
        let previousEntitlementState = entitlementState
        let appAccountToken: UUID?

        if Self.consumableProductIds.contains(product.id),
           emergencyExitSessionId == nil {
            purchaseError = "An active focus session is required for emergency exit."
            let outcome = PremiumPurchaseOutcome.failed(
                message: "No active focus session."
            )
            lastPurchaseOutcome = outcome
            return outcome
        }

        if isSubscription {
            guard SupabaseManager.shared.isAuthenticated,
                  let userId = SupabaseManager.shared.currentUserId else {
                purchaseError = "Sign in with Apple before starting a subscription."
                purchaseSystemDetail = nil
                lastPurchaseOutcome = .accountRequired
                return .accountRequired
            }
            appAccountToken = userId
            entitlementRefreshGeneration += 1
            entitlementState = .purchasing(productId: product.id)
        } else {
            appAccountToken = nil
        }

        isLoading = true
        purchaseError = nil
        purchaseSystemDetail = nil
        lastPurchaseOutcome = nil

        do {
            let result: Product.PurchaseResult
            if let appAccountToken {
                result = try await product.purchase(
                    options: [.appAccountToken(appAccountToken)]
                )
            } else {
                result = try await product.purchase()
            }

            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                guard transaction.productID == product.id else {
                    throw StoreError.verificationFailed
                }

                if Self.consumableProductIds.contains(transaction.productID) {
                    guard let emergencyExitSessionId,
                          reserveConsumableInline(
                            transaction.id,
                            for: emergencyExitSessionId
                          ) else {
                        await transaction.finish()
                        let outcome = PremiumPurchaseOutcome.failed(
                            message: "This emergency exit was already used."
                        )
                        lastPurchaseOutcome = outcome
                        isLoading = false
                        return outcome
                    }
                    // The session-bound pending redemption is durable before
                    // StoreKit is finished. A crash now causes launch-time
                    // reconciliation instead of losing the paid exit.
                    await transaction.finish()
                    lastPurchaseOutcome = .purchased
                    isLoading = false
                    return .purchased
                }

                let confirmedState: PremiumEntitlementState
                do {
                    guard let purchaseUserId = appAccountToken,
                          purchaseUserId == SupabaseManager.shared.currentUserId else {
                        throw StoreError.accountChanged
                    }
                    confirmedState = try await serverEntitlementClient.verify(
                        signedTransactionInfo: verification.jwsRepresentation
                    )
                    guard purchaseUserId == SupabaseManager.shared.currentUserId else {
                        throw StoreError.accountChanged
                    }
                } catch {
                    await transaction.finish()
                    applyEntitlementState(
                        .verificationFailed(
                            message: "Your purchase is still being confirmed."
                        )
                    )
                    purchaseSystemDetail = error.localizedDescription
                    purchaseError = "Purchase received. We are still confirming Premium."
                    let outcome = PremiumPurchaseOutcome.failed(
                        message: "Premium confirmation is still in progress."
                    )
                    lastPurchaseOutcome = outcome
                    isLoading = false
                    return outcome
                }

                await transaction.finish()
                applyEntitlementState(
                    confirmedState,
                    serverConfirmedFor: appAccountToken
                )

                guard confirmedState.grantsPremiumAccess else {
                    purchaseError = "Purchase finished, but Premium is not active yet."
                    let outcome = PremiumPurchaseOutcome.failed(
                        message: "Premium is not active yet."
                    )
                    lastPurchaseOutcome = outcome
                    isLoading = false
                    return outcome
                }

                if Self.isSubscriptionProductId(transaction.productID) {
                    await activatePremiumSync()
                }
                lastPurchaseOutcome = .purchased
                isLoading = false
                return .purchased

            case .userCancelled:
                entitlementState = previousEntitlementState
                lastPurchaseOutcome = .cancelled
                isLoading = false
                return .cancelled

            case .pending:
                if !previousEntitlementState.grantsPremiumAccess {
                    applyEntitlementState(.pending)
                } else {
                    entitlementState = previousEntitlementState
                }
                purchaseError = "Purchase pending. Check the App Store."
                lastPurchaseOutcome = .pending
                isLoading = false
                return .pending

            @unknown default:
                entitlementState = previousEntitlementState
                let outcome = PremiumPurchaseOutcome.failed(
                    message: "The App Store did not return a purchase result."
                )
                lastPurchaseOutcome = outcome
                isLoading = false
                return outcome
            }
        } catch {
            entitlementState = previousEntitlementState
            purchaseSystemDetail = error.localizedDescription
            purchaseError = "Purchase did not finish. Try again or restore."
            let outcome = PremiumPurchaseOutcome.failed(
                message: "Purchase did not finish."
            )
            lastPurchaseOutcome = outcome
            isLoading = false
            return outcome
        }
    }

    /// Distinguishes a CONFIRMED missing entitlement from a check that never
    /// completed — conflating them told paying subscribers who were merely
    /// offline "No active subscription found … subscribe here."
    enum RestoreOutcome: Equatable {
        case restored
        case noEntitlement
        case checkFailed
        case belongsToAnotherAccount
    }

    @discardableResult
    func restorePurchases() async -> RestoreOutcome {
        isLoading = true
        purchaseError = nil
        purchaseSystemDetail = nil

        defer { isLoading = false }

        do {
            try await AppStore.sync()
            await checkPremiumStatus()
            switch PremiumRestoreOutcomePolicy.classify(
                entitlement: entitlementState
            ) {
            case .restored:
                await activatePremiumSync()
                return .restored
            case .belongsToAnotherAccount:
                purchaseError = PremiumAccountMismatchCopy.restoreError
                return .belongsToAnotherAccount
            case .checkFailed:
                purchaseError = "Could not check your purchase. Try again."
                return .checkFailed
            case .noEntitlement:
                purchaseError = "No active subscription found for this Apple ID."
                return .noEntitlement
            }
        } catch {
            purchaseSystemDetail = error.localizedDescription
            purchaseError = "Could not check your purchase. Try again."
            return .checkFailed
        }
    }

    /// Activate the cross-device sync users pay for after a premium entitlement is confirmed.
    @discardableResult
    func activatePremiumSync() async -> Bool {
        guard isPremium else {
            syncActivationError = "Subscription required for Mac and iPhone saved sites."
            return false
        }

        syncActivationError = nil

        do {
            try await SupabaseManager.shared.enableSync()

            if serverConfirmedUserId != SupabaseManager.shared.currentUserId {
                await checkPremiumStatus()
            }

            guard isPremium else {
                syncActivationError = "Subscription required for Mac and iPhone saved sites."
                return false
            }
            guard canUsePremiumSync else {
                syncActivationError = "Premium is active on this Apple ID, but it is not linked to this ReFocus account."
                return false
            }

            try await SyncCoordinator.shared.bootstrapDeviceSync()
            syncActivationError = nil
            return true
        } catch {
            let message = SupabaseManager.shared.isAuthenticated
                ? "Could not save this device. Try again."
                : "Subscription active. Sign in with Apple for Mac and iPhone."
            syncActivationError = message
            Log.Auth.error(message, error: error)
            return false
        }
    }

    func markPremiumSyncNeedsRetryAfterSignIn() {
        syncActivationError = "Could not save this device. Try again."
    }

    func clearSyncActivationError() {
        syncActivationError = nil
    }

    // MARK: - Entitlements

    private func authenticatedUserDidChange(to userId: UUID?) {
        entitlementRefreshGeneration += 1
        if userId == nil {
            hasServerConfirmedPremiumAccess = false
            authReconciliationTask?.cancel()
            return
        }
        if let previous = serverConfirmedUserId, previous != userId {
            hasServerConfirmedPremiumAccess = false
            serverConfirmedUserId = nil
        }

        authReconciliationTask?.cancel()
        authReconciliationTask = Task { @MainActor [weak self] in
            guard let self, !Task.isCancelled else { return }
            await self.checkPremiumStatus()
        }

        if userId == nil {
            syncActivationError = nil
        }
    }

    func checkPremiumStatus() async {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: Self.qaForceUnpaidPremiumAccessKey) {
            applyEntitlementState(.free)
            PremiumEntitlementCacheStore.clear()
            setStrictMode(false)
            syncActivationError = nil
            return
        }

        if UserDefaults.standard.bool(forKey: Self.qaPreviewPremiumAccessKey) {
            applyEntitlementState(
                .active(productId: Self.yearlyProductId, expiration: nil),
                serverConfirmedFor: SupabaseManager.shared.isAuthenticated
                    ? SupabaseManager.shared.currentUserId
                    : nil
            )
            return
        }
        #endif

        entitlementRefreshGeneration += 1
        let generation = entitlementRefreshGeneration
        if !isPremium {
            entitlementState = .loading
        }

        let resolution = await resolvePremiumEntitlement()
        guard generation == entitlementRefreshGeneration else { return }
        applyEntitlementState(
            resolution.state,
            serverConfirmedFor: resolution.confirmedUserId
        )
    }

    private func resolvePremiumEntitlement() async -> PremiumEntitlementResolution {
        let premiumEntitlementIds = Set(
            Self.subscriptionProductIds + Self.legacyPremiumProductIds
        )
        let authenticatedUserId = SupabaseManager.shared.isAuthenticated
            ? SupabaseManager.shared.currentUserId
            : nil
        var currentServerState: PremiumEntitlementState?
        var serverReadFailed = false
        var serverReadCompleted = false
        var candidatesByTransactionId: [UInt64: PremiumEntitlementCandidate] = [:]
        var sawUnverifiedPremiumTransaction = false
        var subscriptionStatusCheckFailed = false

        if let authenticatedUserId {
            do {
                currentServerState = try await serverEntitlementClient
                    .fetchCurrentEntitlement()
                serverReadCompleted = true
                guard authenticatedUserId == SupabaseManager.shared.currentUserId,
                      SupabaseManager.shared.isAuthenticated else {
                    return .local(
                        .verificationFailed(
                            message: "The signed-in account changed during verification."
                        )
                    )
                }
            } catch {
                serverReadFailed = true
                Log.error(
                    "Could not read the current account Premium entitlement",
                    error: error
                )
            }
        }

        for product in products where Self.isSubscriptionProductId(product.id) {
            guard let subscription = product.subscription else { continue }

            do {
                let statuses = try await subscription.status
                for status in statuses {
                    switch status.transaction {
                    case .verified(let transaction):
                        guard Self.isSubscriptionProductId(transaction.productID),
                              !transaction.isUpgraded else {
                            continue
                        }
                        let graceExpiration: Date?
                        let renewalInfoVerified: Bool
                        let signedRenewalInfo: String?
                        if case .verified(let renewalInfo) = status.renewalInfo {
                            graceExpiration = renewalInfo.gracePeriodExpirationDate
                            renewalInfoVerified = true
                            signedRenewalInfo = status.renewalInfo.jwsRepresentation
                        } else {
                            graceExpiration = nil
                            renewalInfoVerified = false
                            signedRenewalInfo = nil
                        }
                        candidatesByTransactionId[transaction.id] = PremiumEntitlementCandidate(
                            transaction: transaction,
                            signedTransactionInfo: status.transaction.jwsRepresentation,
                            signedRenewalInfo: signedRenewalInfo,
                            state: Self.localState(
                                transaction: transaction,
                                renewalState: status.state,
                                graceExpiration: graceExpiration,
                                renewalInfoVerified: renewalInfoVerified
                            )
                        )
                    case .unverified(let transaction, _):
                        if Self.isSubscriptionProductId(transaction.productID) {
                            sawUnverifiedPremiumTransaction = true
                        }
                    }
                }
            } catch {
                subscriptionStatusCheckFailed = true
                Log.error(
                    "Could not read subscription renewal status",
                    error: error
                )
            }
        }

        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                guard premiumEntitlementIds.contains(transaction.productID),
                      !transaction.isUpgraded else {
                    continue
                }

                if Self.legacyPremiumProductIds.contains(transaction.productID) {
                    candidatesByTransactionId[transaction.id] = PremiumEntitlementCandidate(
                        transaction: transaction,
                        signedTransactionInfo: result.jwsRepresentation,
                        signedRenewalInfo: nil,
                        state: Self.localState(
                            transaction: transaction,
                            renewalState: nil,
                            graceExpiration: nil,
                            renewalInfoVerified: false
                        )
                    )
                    continue
                }

                if candidatesByTransactionId[transaction.id] == nil {
                    candidatesByTransactionId[transaction.id] = PremiumEntitlementCandidate(
                        transaction: transaction,
                        signedTransactionInfo: result.jwsRepresentation,
                        signedRenewalInfo: nil,
                        state: Self.localState(
                            transaction: transaction,
                            renewalState: nil,
                            graceExpiration: nil,
                            renewalInfoVerified: false
                        )
                    )
                }
            case .unverified(let transaction, _):
                if premiumEntitlementIds.contains(transaction.productID) {
                    sawUnverifiedPremiumTransaction = true
                }
            }
        }

        guard let bestCandidate = candidatesByTransactionId.values.max(
            by: { Self.entitlementPriority($0.state) < Self.entitlementPriority($1.state) }
        ) else {
            let emptyState = PremiumEntitlementResolutionPolicy.emptyCandidateState(
                authenticatedUserId: authenticatedUserId,
                serverReadCompleted: serverReadCompleted,
                serverReadFailed: serverReadFailed,
                serverGrant: currentServerState,
                sawUnverifiedPremiumTransaction: sawUnverifiedPremiumTransaction,
                storeKitStatusCheckFailed: subscriptionStatusCheckFailed,
                productsLoaded: !products.isEmpty
            )
            if emptyState.grantsPremiumAccess, let authenticatedUserId {
                return .server(emptyState, userId: authenticatedUserId)
            }
            return .local(emptyState)
        }

        guard let currentUserId = authenticatedUserId else {
            return .local(bestCandidate.state)
        }
        guard currentUserId == SupabaseManager.shared.currentUserId,
              SupabaseManager.shared.isAuthenticated else {
            return .local(
                .verificationFailed(
                    message: "The signed-in account changed during verification."
                )
            )
        }

        guard let appAccountToken = bestCandidate.transaction.appAccountToken else {
            if let currentServerState, currentServerState.grantsPremiumAccess {
                return .server(currentServerState, userId: currentUserId)
            }
            // Tokenless legacy purchases remain device-local. They cannot be
            // safely linked to whichever ReFocus account happens to be signed
            // in; account migration requires a separate verified claim flow.
            return .local(bestCandidate.state)
        }

        guard appAccountToken == currentUserId else {
            if let currentServerState, currentServerState.grantsPremiumAccess {
                return .server(currentServerState, userId: currentUserId)
            }
            return .local(
                .verificationFailed(
                    message: PremiumAccountMismatchCopy.entitlementMessage
                )
            )
        }

        do {
            let state = try await serverEntitlementClient.verify(
                signedTransactionInfo: bestCandidate.signedTransactionInfo,
                signedRenewalInfo: bestCandidate.signedRenewalInfo
            )
            guard currentUserId == SupabaseManager.shared.currentUserId,
                  SupabaseManager.shared.isAuthenticated else {
                return .local(
                    .verificationFailed(
                        message: "The signed-in account changed during verification."
                    )
                )
            }
            return .server(state, userId: currentUserId)
        } catch {
            Log.error(
                "Server Premium reconciliation failed",
                error: error
            )
            if let currentServerState {
                return .server(currentServerState, userId: currentUserId)
            }
            return .local(
                .unavailable(
                    message: "Premium status is temporarily unavailable."
                )
            )
        }
    }

    private func restoreCachedEntitlementIfHonorable() {
        guard PremiumEntitlementCacheStore.load() != nil else { return }
        applyEntitlementState(
            .unavailable(message: "Restoring saved Premium status."),
            serverConfirmedFor: nil
        )
    }

    private func applyEntitlementState(
        _ state: PremiumEntitlementState,
        serverConfirmedFor confirmedUserId: UUID? = nil
    ) {
        let output = PremiumEntitlementContinuityPolicy.apply(
            .init(
                resolved: state,
                confirmedUserId: confirmedUserId,
                currentUserId: SupabaseManager.shared.currentUserId,
                isAuthenticated: SupabaseManager.shared.isAuthenticated,
                cache: PremiumEntitlementCacheStore.load(),
                previousIsPremium: isPremium,
                previousServerUserId: serverConfirmedUserId,
                previousStrictEnabled: isStrictModeEnabled,
                now: Date()
            )
        )
        applyEntitlementOutput(output)
    }

    private func applyEntitlementOutput(_ output: PremiumEntitlementContinuityPolicy.ApplyOutput) {
        entitlementState = output.entitlementState
        isPremium = output.isPremium
        hasServerConfirmedPremiumAccess = output.hasServerConfirmedPremiumAccess
        serverConfirmedUserId = output.serverConfirmedUserId

        if output.clearCache {
            PremiumEntitlementCacheStore.clear()
        } else if let record = output.persistCache {
            PremiumEntitlementCacheStore.save(record)
        }

        // This preference only affects future starts. An active session keeps
        // its own strict snapshot and always retains its stop/exit controls.
        if output.clearStrictPreference
            && PremiumEntitlementContinuityPolicy.shouldClearStrictPreference(output.entitlementState)
            && isStrictModeEnabled {
            isStrictModeEnabled = false
            UserDefaults.standard.set(false, forKey: Self.strictModeKey)
        }
    }

    private static func localState(
        transaction: Transaction,
        renewalState: Product.SubscriptionInfo.RenewalState?,
        graceExpiration: Date?,
        renewalInfoVerified: Bool
    ) -> PremiumEntitlementState {
        if transaction.revocationDate != nil || renewalState == .revoked {
            return .revoked
        }

        if let renewalState {
            switch renewalState {
            case .subscribed:
                if let expiration = transaction.expirationDate, expiration <= Date() {
                    return .expired
                }
                return .active(
                    productId: transaction.productID,
                    expiration: transaction.expirationDate
                )
            case .inGracePeriod:
                guard PremiumRenewalProofPolicy.grantsGracePeriodAccess(
                    renewalInfoVerified: renewalInfoVerified,
                    graceExpiration: graceExpiration
                ) else {
                    if renewalInfoVerified, graceExpiration != nil {
                        return .expired
                    }
                    return .verificationFailed(
                        message: "The grace-period renewal could not be verified."
                    )
                }
                return .gracePeriod(
                    productId: transaction.productID,
                    expiration: graceExpiration
                )
            case .inBillingRetryPeriod:
                return .billingRetry(
                    productId: transaction.productID,
                    expiration: transaction.expirationDate
                )
            case .expired:
                return .expired
            case .revoked:
                return .revoked
            default:
                return .verificationFailed(
                    message: "The subscription status could not be verified."
                )
            }
        }

        if let expiration = transaction.expirationDate, expiration <= Date() {
            return .expired
        }
        return .active(
            productId: transaction.productID,
            expiration: transaction.expirationDate
        )
    }

    private static func entitlementPriority(_ state: PremiumEntitlementState) -> Int {
        switch state {
        case .active: return 10
        case .gracePeriod: return 9
        case .billingRetry: return 8
        case .expired: return 7
        case .revoked: return 6
        case .verificationFailed: return 5
        case .unavailable: return 4
        case .pending: return 3
        case .purchasing: return 2
        case .loading: return 1
        case .free: return 0
        }
    }

    #if DEBUG
    func seedPreviewPremiumAccessForQA() {
        UserDefaults.standard.set(false, forKey: Self.qaForceUnpaidPremiumAccessKey)
        UserDefaults.standard.set(true, forKey: Self.qaPreviewPremiumAccessKey)
        applyEntitlementState(
            .active(productId: Self.yearlyProductId, expiration: nil),
            serverConfirmedFor: SupabaseManager.shared.isAuthenticated
                ? SupabaseManager.shared.currentUserId
                : nil
        )
        purchaseError = nil
        purchaseSystemDetail = nil
        syncActivationError = nil
        isLoading = false
    }

    func seedForcedUnpaidAccessForQA() {
        UserDefaults.standard.set(false, forKey: Self.qaPreviewPremiumAccessKey)
        UserDefaults.standard.set(true, forKey: Self.qaForceUnpaidPremiumAccessKey)
        applyEntitlementState(.free)
        PremiumEntitlementCacheStore.clear()
        setStrictMode(false)
        purchaseError = nil
        purchaseSystemDetail = nil
        syncActivationError = nil
    }
    #endif

    // MARK: - Strict Mode

    func setStrictMode(_ enabled: Bool) {
        guard isPremium || !enabled else { return }

        isStrictModeEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.strictModeKey)
    }

    // MARK: - Transaction Listener

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached {
            for await result in Transaction.updates {
                switch result {
                case .verified(let transaction):
                    await self.handleVerifiedTransaction(transaction)
                    await transaction.finish()
                case .unverified(let transaction, _):
                    await self.handleUnverifiedTransaction(
                        productId: transaction.productID
                    )
                }
            }
        }
    }

    private func listenForSubscriptionStatusChanges() -> Task<Void, Never> {
        Task.detached {
            for await _ in Product.SubscriptionInfo.Status.all {
                await self.checkPremiumStatus()
            }
        }
    }

    private func handleVerifiedTransaction(_ transaction: Transaction) async {
        // Consumables arriving here completed outside the inline purchase flow
        // (Ask to Buy approval, interrupted purchase, crash before finish).
        // Bank the credit so the paid exit is honored instead of dropped.
        // Idempotent per transaction id: whatever Transaction.updates delivers
        // (or re-delivers), one paid exit can never mint two credits.
        if Self.consumableProductIds.contains(transaction.productID) {
            if transaction.revocationDate != nil {
                applyConsumableRefund(transactionId: String(transaction.id))
                return
            }
            bankConsumableFromListener(transaction.id)
            return
        }

        await checkPremiumStatus()

        if Self.isSubscriptionProductId(transaction.productID), isPremium {
            await activatePremiumSync()
        }
    }

    private func handleUnverifiedTransaction(productId: String) async {
        guard Self.isSubscriptionProductId(productId) ||
                Self.legacyPremiumProductIds.contains(productId) else {
            return
        }
        // Never let one bad update erase a still-valid current entitlement.
        // Reconcile every verified StoreKit candidate plus server truth first.
        await checkPremiumStatus()
    }

    func hasPendingEmergencyExitRedemption(for sessionId: UUID) -> Bool {
        consumableLedger().pendingRedemptions.contains {
            $0.sessionId == sessionId
        }
    }

    var hasPendingEmergencyExitRedemption: Bool {
        !consumableLedger().pendingRedemptions.isEmpty
    }

    var pendingEmergencyExitSessionId: UUID? {
        consumableLedger().pendingRedemptions.first?.sessionId
    }

    /// Consume a paid redemption only after the timer owner has awaited local
    /// blocker deactivation. If the app relaunches to an already-inactive
    /// timer, `endedSessionId` is nil and the single outstanding redemption
    /// is safely completed.
    func completeEmergencyExitRedemption(
        endedSessionId: UUID?,
        hasActiveSession: Bool,
        enforcementConfirmedInactive: Bool
    ) {
        var ledger = consumableLedger()
        guard let pending = ledger.pendingRedemptions.first,
              PremiumEmergencyExitRedemptionPolicy.canComplete(
                pendingSessionId: pending.sessionId,
                endedSessionId: endedSessionId,
                hasActiveSession: hasActiveSession,
                enforcementConfirmedInactive: enforcementConfirmedInactive
              ) else {
            return
        }
        ledger.pendingRedemptions.removeAll {
            $0.transactionId == pending.transactionId
        }
        persistConsumableLedger(ledger)
    }

    private func reserveConsumableInline(
        _ transactionId: UInt64,
        for sessionId: UUID
    ) -> Bool {
        let id = String(transactionId)
        var ledger = consumableLedger()
        if ledger.pendingRedemptions.contains(where: {
            $0.transactionId == id && $0.sessionId == sessionId
        }) {
            return true
        }
        let decision = PremiumConsumableFulfillmentPolicy.decision(
            arrival: .inline,
            wasHandled: ledger.handledTransactionIds.contains(id),
            wasBanked: ledger.bankedTransactionIds.contains(id)
        )

        switch decision {
        case .recordAndReserveInline:
            ledger.handledTransactionIds.append(id)
        case .reserveBankedForInline:
            ledger.bankedTransactionIds.removeAll { $0 == id }
        case .recordAndBank, .noOp:
            return false
        }

        ledger.pendingRedemptions.append(
            PremiumEmergencyExitRedemption(
                transactionId: id,
                sessionId: sessionId,
                reservedAt: Date()
            )
        )
        persistConsumableLedger(ledger)
        return true
    }

    private func applyConsumableRefund(transactionId: String) {
        var ledger = consumableLedger()
        let refunded = PremiumConsumableRefundPolicy.apply(
            transactionId: transactionId,
            pending: ledger.pendingRedemptions,
            banked: ledger.bankedTransactionIds
        )
        guard refunded.didClawBack else { return }
        ledger.pendingRedemptions = refunded.pending
        ledger.bankedTransactionIds = refunded.banked
        persistConsumableLedger(ledger)
    }

    private func bankConsumableFromListener(_ transactionId: UInt64) {
        let id = String(transactionId)
        var ledger = consumableLedger()
        guard !ledger.pendingRedemptions.contains(where: {
            $0.transactionId == id
        }) else {
            return
        }
        let decision = PremiumConsumableFulfillmentPolicy.decision(
            arrival: .listener,
            wasHandled: ledger.handledTransactionIds.contains(id),
            wasBanked: ledger.bankedTransactionIds.contains(id)
        )

        guard decision == .recordAndBank else { return }
        ledger.handledTransactionIds.append(id)
        ledger.bankedTransactionIds.append(id)
        persistConsumableLedger(ledger)
    }

    private func reserveAnyBankedEmergencyExitCredit(
        for sessionId: UUID,
        ledger: inout PremiumConsumableLedger
    ) -> Bool {
        guard let transactionId = ledger.bankedTransactionIds.first else {
            return false
        }
        ledger.bankedTransactionIds.removeFirst()
        ledger.pendingRedemptions.append(
            PremiumEmergencyExitRedemption(
                transactionId: transactionId,
                sessionId: sessionId,
                reservedAt: Date()
            )
        )
        persistConsumableLedger(ledger)
        return true
    }

    private func consumableLedger() -> PremiumConsumableLedger {
        if let data = UserDefaults.standard.data(forKey: Self.consumableLedgerKey),
           let ledger = try? JSONDecoder().decode(
                PremiumConsumableLedger.self,
                from: data
           ) {
            return ledger
        }

        var banked = UserDefaults.standard.stringArray(
            forKey: Self.bankedTransactionIdsKey
        ) ?? []
        let missingLegacyCredits = max(
            0,
            legacyEmergencyExitCredits - banked.count
        )
        banked.append(
            contentsOf: (0..<missingLegacyCredits).map {
                "legacy-credit-\($0)-\(UUID().uuidString)"
            }
        )
        return PremiumConsumableLedger(
            handledTransactionIds: UserDefaults.standard.stringArray(
                forKey: Self.creditedTransactionIdsKey
            ) ?? [],
            bankedTransactionIds: banked,
            pendingRedemptions: []
        )
    }

    private func persistConsumableLedger(_ ledger: PremiumConsumableLedger) {
        let bounded = PremiumConsumableLedger(
            handledTransactionIds: Array(
                ledger.handledTransactionIds.suffix(50)
            ),
            bankedTransactionIds: Array(
                ledger.bankedTransactionIds.suffix(50)
            ),
            pendingRedemptions: Array(
                ledger.pendingRedemptions.suffix(5)
            )
        )
        guard let data = try? JSONEncoder().encode(bounded) else { return }
        UserDefaults.standard.set(data, forKey: Self.consumableLedgerKey)
        // Mirror the pre-ledger keys for backward-compatible upgrades.
        UserDefaults.standard.set(
            bounded.handledTransactionIds,
            forKey: Self.creditedTransactionIdsKey
        )
        UserDefaults.standard.set(
            bounded.bankedTransactionIds,
            forKey: Self.bankedTransactionIdsKey
        )
        legacyEmergencyExitCredits = bounded.bankedTransactionIds.count
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.verificationFailed
        case .verified(let safe):
            return safe
        }
    }

    private static func sortedSubscriptionProducts(_ products: [Product]) -> [Product] {
        products.sorted { lhs, rhs in
            productPriority(lhs.id) < productPriority(rhs.id)
        }
    }

    private static func productPriority(_ productId: String) -> Int {
        switch productId {
        case yearlyProductId: return 0
        case monthlyProductId: return 1
        default: return 2
        }
    }

    private static func isSubscriptionProductId(_ productId: String) -> Bool {
        subscriptionProductIds.contains(productId)
    }
}

private struct PremiumEntitlementCandidate {
    let transaction: Transaction
    let signedTransactionInfo: String
    let signedRenewalInfo: String?
    let state: PremiumEntitlementState
}

private struct PremiumConsumableLedger: Codable {
    var handledTransactionIds: [String]
    var bankedTransactionIds: [String]
    var pendingRedemptions: [PremiumEmergencyExitRedemption]
}

private struct PremiumEntitlementResolution {
    let state: PremiumEntitlementState
    let confirmedUserId: UUID?

    static func local(_ state: PremiumEntitlementState) -> Self {
        Self(state: state, confirmedUserId: nil)
    }

    static func server(_ state: PremiumEntitlementState, userId: UUID) -> Self {
        Self(state: state, confirmedUserId: userId)
    }
}

// MARK: - Errors

enum StoreError: LocalizedError {
    case verificationFailed
    case purchaseFailed
    case accountChanged

    var errorDescription: String? {
        switch self {
        case .verificationFailed:
            return "Transaction verification failed"
        case .purchaseFailed:
            return "Purchase failed"
        case .accountChanged:
            return "The signed-in account changed during purchase"
        }
    }
}
