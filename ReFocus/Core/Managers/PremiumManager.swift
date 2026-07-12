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

    // Legacy aliases
    @available(*, deprecated, message: "Use legacyStrictModeProductId for grandfathered entitlements only.")
    static let strictModeProductId = legacyStrictModeProductId
    static let overrideSingleProductId = emergencyExitProductId
    @available(*, deprecated, message: "Override packs are no longer sold; keep only for old code references.")
    static let overridePack5ProductId = "com.refocus.override.pack5"  // Deprecated

    // MARK: - Published State

    @Published private(set) var isPremium: Bool = false
    @Published private(set) var isStrictModeEnabled: Bool = false
    @Published private(set) var products: [Product] = []
    @Published private(set) var overrideProducts: [Product] = []
    @Published private(set) var purchaseError: String?
    @Published private(set) var purchaseSystemDetail: String?
    @Published private(set) var syncActivationError: String?
    @Published private(set) var isLoading: Bool = false

    // MARK: - Private

    private var transactionListener: Task<Void, Never>?
    private static let strictModeKey = "strictModeEnabled"
    private static let emergencyExitCreditKey = "emergencyExitCreditCount"
    private static let creditedTransactionIdsKey = "creditedConsumableTransactionIds"
    #if DEBUG
    nonisolated static let qaPreviewPremiumAccessKey = "refocus.qa.previewPremiumAccess"
    nonisolated static let qaForceUnpaidPremiumAccessKey = "refocus.qa.forceUnpaidPremiumAccess"
    #endif

    private init() {
        // Load local strict mode preference
        isStrictModeEnabled = UserDefaults.standard.bool(forKey: Self.strictModeKey)

        // Start listening for transactions
        transactionListener = listenForTransactions()

        // Load products and check entitlements
        Task {
            await loadProducts()
            await checkPremiumStatus()
        }
    }

    deinit {
        transactionListener?.cancel()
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

    /// Legacy alias
    var singleOverrideProduct: Product? { emergencyExitProduct }

    /// Unused emergency-exit purchases that completed outside the inline flow
    /// (Ask to Buy approvals, interrupted purchases, crash before finish).
    /// Banked by the transaction listener and consumed before charging again,
    /// so a paid exit is never lost.
    private var emergencyExitCredits: Int {
        get { UserDefaults.standard.integer(forKey: Self.emergencyExitCreditKey) }
        set { UserDefaults.standard.set(max(0, newValue), forKey: Self.emergencyExitCreditKey) }
    }

    /// Purchase emergency exit for strict mode session
    func purchaseEmergencyExit() async -> Bool {
        // Honor a banked credit from an out-of-band completion first —
        // never charge twice for an exit the user already paid for.
        if emergencyExitCredits > 0 {
            emergencyExitCredits -= 1
            return true
        }

        guard let product = emergencyExitProduct else {
            purchaseError = "Emergency exit is not available."
            return false
        }

        return await purchase(product)
    }

    /// Legacy alias
    func purchaseOverride() async -> Bool {
        await purchaseEmergencyExit()
    }

    // MARK: - Purchases

    func purchase(_ product: Product) async -> Bool {
        isLoading = true
        purchaseError = nil
        purchaseSystemDetail = nil

        do {
            let result = try await product.purchase()

            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await checkPremiumStatus()
                if Self.isSubscriptionProductId(transaction.productID), isPremium {
                    await activatePremiumSync()
                }
                isLoading = false
                return true

            case .userCancelled:
                isLoading = false
                return false

            case .pending:
                purchaseError = "Purchase pending. Check the App Store."
                isLoading = false
                return false

            @unknown default:
                isLoading = false
                return false
            }
        } catch {
            purchaseSystemDetail = error.localizedDescription
            purchaseError = "Purchase did not finish. Try again or restore."
            isLoading = false
            return false
        }
    }

    @discardableResult
    func restorePurchases() async -> Bool {
        isLoading = true
        purchaseError = nil
        purchaseSystemDetail = nil

        do {
            try await AppStore.sync()
            await checkPremiumStatus()
            if isPremium {
                await activatePremiumSync()
            } else {
                purchaseError = "No active subscription found for this Apple ID."
            }
        } catch {
            purchaseSystemDetail = error.localizedDescription
            purchaseError = "Could not check your purchase. Try again."
        }

        isLoading = false
        return isPremium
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

    func checkPremiumStatus() async {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: Self.qaForceUnpaidPremiumAccessKey) {
            isPremium = false
            syncActivationError = nil
            if isStrictModeEnabled {
                isStrictModeEnabled = false
                UserDefaults.standard.set(false, forKey: Self.strictModeKey)
            }
            return
        }

        if UserDefaults.standard.bool(forKey: Self.qaPreviewPremiumAccessKey) {
            isPremium = true
            return
        }
        #endif

        var hasPremium = false
        let premiumEntitlementIds = Set(Self.subscriptionProductIds + Self.legacyPremiumProductIds)

        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if premiumEntitlementIds.contains(transaction.productID) {
                    hasPremium = true
                    break
                }
            }
        }

        isPremium = hasPremium

        // If not premium, disable strict mode
        if !isPremium && isStrictModeEnabled {
            isStrictModeEnabled = false
            UserDefaults.standard.set(false, forKey: Self.strictModeKey)
        }
    }

    #if DEBUG
    func seedPreviewPremiumAccessForQA() {
        UserDefaults.standard.set(false, forKey: Self.qaForceUnpaidPremiumAccessKey)
        UserDefaults.standard.set(true, forKey: Self.qaPreviewPremiumAccessKey)
        isPremium = true
        purchaseError = nil
        purchaseSystemDetail = nil
        syncActivationError = nil
        isLoading = false
    }

    func seedForcedUnpaidAccessForQA() {
        UserDefaults.standard.set(false, forKey: Self.qaPreviewPremiumAccessKey)
        UserDefaults.standard.set(true, forKey: Self.qaForceUnpaidPremiumAccessKey)
        isPremium = false
        purchaseError = nil
        purchaseSystemDetail = nil
        syncActivationError = nil
        if isStrictModeEnabled {
            isStrictModeEnabled = false
            UserDefaults.standard.set(false, forKey: Self.strictModeKey)
        }
    }
    #endif

    // MARK: - Strict Mode

    func toggleStrictMode() {
        guard isPremium else { return }

        isStrictModeEnabled.toggle()
        UserDefaults.standard.set(isStrictModeEnabled, forKey: Self.strictModeKey)
    }

    func setStrictMode(_ enabled: Bool) {
        guard isPremium || !enabled else { return }

        isStrictModeEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.strictModeKey)
    }

    // MARK: - Transaction Listener

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached {
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self.handleVerifiedTransaction(
                        productId: transaction.productID,
                        transactionId: transaction.id
                    )
                }
            }
        }
    }

    private func handleVerifiedTransaction(productId: String, transactionId: UInt64) async {
        // Consumables arriving here completed outside the inline purchase flow
        // (Ask to Buy approval, interrupted purchase, crash before finish).
        // Bank the credit so the paid exit is honored instead of dropped.
        // Idempotent per transaction id: whatever Transaction.updates delivers
        // (or re-delivers), one paid exit can never mint two credits.
        if Self.consumableProductIds.contains(productId) {
            var credited = UserDefaults.standard.stringArray(forKey: Self.creditedTransactionIdsKey) ?? []
            let idString = String(transactionId)
            guard !credited.contains(idString) else { return }

            credited.append(idString)
            // Bounded history: consumable volume is tiny; 50 ids is plenty.
            UserDefaults.standard.set(Array(credited.suffix(50)), forKey: Self.creditedTransactionIdsKey)
            emergencyExitCredits += 1
            return
        }

        await checkPremiumStatus()

        if Self.isSubscriptionProductId(productId), isPremium {
            await activatePremiumSync()
        }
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

// MARK: - Errors

enum StoreError: LocalizedError {
    case verificationFailed
    case purchaseFailed

    var errorDescription: String? {
        switch self {
        case .verificationFailed:
            return "Transaction verification failed"
        case .purchaseFailed:
            return "Purchase failed"
        }
    }
}
