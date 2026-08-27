import SwiftUI
import StoreKit
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Ink-on-paper Premium primary CTA fill — light decision on the dark calm shell.
private enum PremiumPaywallCTAChrome {
    static let primaryFill = LinearGradient(
        colors: [
            DesignSystem.Colors.textPrimary,
            DesignSystem.Colors.brand.opacity(0.92)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// Global App Store price voice for the yearly plan.
/// USD keeps the calm `$99/year` brand line; other storefronts keep StoreKit's localized display.
enum PremiumPriceVoice {
    static func formattedYearlyPrice(for product: Product) -> String {
        let display = product.displayPrice
        let normalized = display.replacingOccurrences(of: " ", with: "")
        if normalized.hasPrefix("$") {
            if normalized == "$99" || normalized.hasPrefix("$99.00") || normalized.hasPrefix("$99.99") {
                return "$99/year"
            }
        }
        if display.localizedCaseInsensitiveContains("year") {
            return display
        }
        return "\(display)/year"
    }

    static func subscribeYearlyTitle(for product: Product) -> String {
        "Subscribe for \(formattedYearlyPrice(for: product))"
    }
}

private enum PurchaseTrustEvent {
    case purchaseVerified(Date)
    case purchaseMissing(Date)
    case restoreVerified(Date)
    case restoreMissing(Date)
    case restoreCheckFailed(Date)
    case restoreAccountMismatch(Date)
}

struct PremiumPaywallView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var supabaseManager = SupabaseManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    #if os(iOS)
    @StateObject private var blockEnforcementManager = BlockEnforcementManager.shared
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    #elseif os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    #endif
    @State private var isRetryingPremiumSetupSync = false
    @State private var purchasingProductID: String?
    @State private var isRestoringPurchases = false
    @State private var purchaseCompletedAt: Date?
    @State private var purchaseMissingAt: Date?
    @State private var restoreCompletedAt: Date?
    @State private var restoreCheckedAt: Date?
    @State private var restoreMissingAt: Date?
    @State private var restoreCheckFailedAt: Date?
    @State private var latestPurchaseTrustEvent: PurchaseTrustEvent?
    @State private var productCatalogReportCopiedAt: Date?
    @State private var premiumSetupHandoffCopiedAt: Date?
    @State private var premiumMacBlockingFixCopiedAt: Date?
    @State private var isShowingProductCatalogHelp = false
    @State private var lastProductRetryFailed = false
    @State private var isTurningOnMacWebsiteBlocking = false
    @State private var showingPurchaseAccountSetup = false
    @State private var pendingPurchaseProductID: String?
    private let supportEmailAddress = "support@refocus.app"
    private let onVerifiedPurchase: (() -> Void)?
    private let rendersInlineForQASnapshot: Bool

    init(
        onVerifiedPurchase: (() -> Void)? = nil,
        rendersInlineForQASnapshot: Bool = false
    ) {
        self.onVerifiedPurchase = onVerifiedPurchase
        self.rendersInlineForQASnapshot = rendersInlineForQASnapshot
    }

    private var currentDeviceName: String {
        #if os(macOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var otherPremiumDeviceName: String {
        #if os(macOS)
        return "iPhone"
        #else
        return "Mac"
        #endif
    }

    var body: some View {
        Group {
            #if os(macOS) && DEBUG
            if rendersInlineForQASnapshot {
                paywallSurface
            } else {
                paywallNavigationContainer
            }
            #else
            paywallNavigationContainer
            #endif
        }
        .preferredColorScheme(.dark)
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
        #endif
        .sheet(isPresented: $showingPurchaseAccountSetup) {
            SyncSignInSheet(
                allowsAccountSetupBeforePremium: true,
                onSetupComplete: continuePendingPurchaseAfterSignIn
            )
        }
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
    }

    private var paywallNavigationContainer: some View {
        NavigationStack {
            paywallSurface
                .navigationTitle(premiumManager.isPremium ? "Plan" : "")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: ReFocusIconography.Premium.dismiss)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        }
                    }
                }
        }
    }

    private var paywallSurface: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.md) {
                    headerSection
                        .padding(.top, DesignSystem.Spacing.sm)

                    if !premiumManager.isPremium {
                        premiumTrustTimeline
                    }

                    if premiumManager.isPremium {
                        premiumSetupSection
                    } else if !premiumManager.products.isEmpty {
                        productsSection
                    } else if premiumManager.isLoading {
                        productsLoadingSection
                    } else {
                        productsUnavailableSection
                    }

                    if let error = premiumManager.purchaseError {
                        purchaseErrorSection(error)
                    }

                    if let syncError = premiumManager.syncActivationError, !premiumManager.isPremium {
                        syncActivationErrorSection(syncError)
                    }

                    restoreButton

                    termsSection
                }
                .padding(DesignSystem.Spacing.lg)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: premiumManager.isPremium ? DesignSystem.Spacing.sm : DesignSystem.Spacing.md) {
            if premiumManager.isPremium {
                premiumHeaderIdentityMark
                    .padding(.bottom, DesignSystem.Spacing.xs)
            }

            VStack(spacing: DesignSystem.Spacing.sm) {
                Text(premiumHeaderTitle)
                    .font(.system(size: premiumManager.isPremium ? 25 : 30, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.86)

                Text(premiumHeaderSubtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .fixedSize(horizontal: false, vertical: true)
            }

        }
    }

    @ViewBuilder
    private var premiumHeaderIdentityMark: some View {
        if premiumManager.isPremium {
            ReFocusSharedListObject(size: 84, tone: .synced)
        }
    }

    private var premiumHeaderTitle: String {
        if premiumManager.isPremium { return "Plan is on" }
        return "Block sites on Mac and iPhone"
    }

    private var premiumHeaderSubtitle: String {
        if premiumManager.isPremium {
            return "Add sites once. Start Focus on Mac or iPhone."
        }

        return "Add sites once. Start Focus on Mac or iPhone."
    }

    /// Opal-style trust framing without inventing a free trial — what unlocks
    /// today, what sync does, and when renewal happens.
    private var premiumTrustTimeline: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            trustTimelineRow(
                icon: ReFocusIconography.Premium.cloudBoundary,
                title: "Today: unlock sync",
                detail: "Save sites once and use them on Mac and iPhone."
            )
            trustTimelineRow(
                icon: ReFocusIconography.Premium.deviceSync,
                title: "During Focus: same blocks",
                detail: "Start a session on either device. Blocking stays local and private."
            )
            trustTimelineRow(
                icon: ReFocusIconography.Premium.purchasePending,
                title: "Renewal: billed by Apple",
                detail: "Cancel anytime in Settings. No surprise trial charge — you subscribe now."
            )
        }
        .padding(DesignSystem.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 14)
    }

    private func trustTimelineRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.brand)
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(DesignSystem.Colors.backgroundElevated)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var savedWebsiteCount: Int {
        websiteSyncManager.blockedWebsites.count
    }

    private var savedWebsiteDomains: [String] {
        websiteSyncManager.blockedWebsites.map(\.domain)
    }

    // MARK: - Products

    private var productsSection: some View {
        // Calm paywall density: annual leads; Monthly option sits as a quieter secondary card.
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            if let primarySubscriptionProduct {
                ProductRow(
                    product: primarySubscriptionProduct,
                    savedWebsiteCount: savedWebsiteCount,
                    onPurchase: {
                        Task {
                            await purchasePremiumProduct(primarySubscriptionProduct)
                        }
                    },
                    isRecommended: primarySubscriptionProduct.id == PremiumManager.yearlyProductId,
                    isPurchasing: purchasingProductID == primarySubscriptionProduct.id
                )
            }

            ForEach(secondarySubscriptionProducts, id: \.id) { product in
                SecondaryProductRow(
                    product: product,
                    savedWebsiteCount: savedWebsiteCount,
                    onPurchase: {
                        Task {
                            await purchasePremiumProduct(product)
                        }
                    },
                    isPurchasing: purchasingProductID == product.id
                )
            }

            premiumPurchaseNextStepPreview

            if purchasingProductID != nil || isRestoringPurchases || latestPurchaseTrustEvent != nil {
                purchaseTrustStatusStrip
            }
        }
    }

    private var primarySubscriptionProduct: Product? {
        premiumManager.products.first { $0.id == PremiumManager.yearlyProductId } ??
            premiumManager.products.first
    }

    private var secondarySubscriptionProducts: [Product] {
        guard let primarySubscriptionProduct else { return [] }
        return premiumManager.products.filter { $0.id != primarySubscriptionProduct.id }
    }

    private var purchaseTrustStatusStrip: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: purchaseTrustStatusIcon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(purchaseTrustStatusColor)
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(purchaseTrustStatusColor.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 3) {
                Text("App Store")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(purchaseTrustStatusText)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private var premiumPurchaseNextStepPreview: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("App Store")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(premiumPurchaseNextStepPreviewText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("App Store")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(premiumPurchaseNextStepPreviewText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 2)
    }

    private var productsLoadingSection: some View {
        productsFallbackSection(isLoading: true)
    }

    private var productsUnavailableSection: some View {
        productsFallbackSection(isLoading: false)
    }

    private func productsFallbackSection(isLoading: Bool) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            planHeaderRow

            PaywallValueStepList()

            Button {
                Task {
                    lastProductRetryFailed = false
                    await premiumManager.loadProducts()
                    lastProductRetryFailed = premiumManager.products.isEmpty
                }
            } label: {
                HStack(spacing: 7) {
                    if isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(DesignSystem.Colors.background)
                    }

                    Text(isLoading ? "Loading yearly plan" : "See yearly plan")
                }
            }
            .buttonStyle(PremiumPrimaryCTAButtonStyle(fill: premiumPrimaryActionFill))
            .disabled(isLoading)
            .accessibilityValue(isLoading ? "Loading Apple subscription" : "Available")

            if let retryCaption = PaywallProductRetryCopyPolicy.caption(
                didRetryFail: lastProductRetryFailed,
                isLoading: isLoading
            ) {
                Text(retryCaption)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(retryCaption)
            }

            premiumPurchaseNextStepPreview

            Button {
                withAnimation(DesignSystem.Animation.springSubtle) {
                    isShowingProductCatalogHelp.toggle()
                }
            } label: {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(isShowingProductCatalogHelp ? "Hide help" : "Help")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                    Spacer(minLength: 0)

                    Image(systemName: ReFocusIconography.Premium.helpDisclosure)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .rotationEffect(.degrees(isShowingProductCatalogHelp ? 180 : 0))
                }
                .padding(.vertical, 2)
            }
            .buttonStyle(.plain)

            if isShowingProductCatalogHelp {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Yearly plan did not load")
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Try again to see the yearly plan.")
                            .font(.system(size: 11))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(DesignSystem.Spacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("App Store")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textMuted)

                        Text(productCatalogStatusText)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(DesignSystem.Spacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("After purchase")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textMuted)

                        Text("Saved sites work on Mac and iPhone. Apps stay on each device.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(DesignSystem.Spacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }

                    Text(productCatalogReportCopiedText)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(productCatalogReportCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.positive)

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Button {
                            copyProductCatalogReport()
                        } label: {
                            productCatalogActionLabel("Copy summary", icon: ReFocusIconography.Premium.receiptCopy)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        ShareLink(item: productCatalogReport) {
                            productCatalogActionLabel("Share", icon: ReFocusIconography.Premium.receiptShare)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Link(destination: productCatalogSupportMailURL) {
                        productCatalogActionLabel("Contact Support", icon: ReFocusIconography.Premium.billingSupport)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.md,
            elevated: true,
            shadowRadius: 16
        )
    }

    /// Ink-on-paper Premium action fill — light decision on the dark calm shell.
    private var premiumPrimaryActionFill: LinearGradient {
        PremiumPaywallCTAChrome.primaryFill
    }

    private func productCatalogActionLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(DesignSystem.Typography.buttonSmall)
            .frame(maxWidth: .infinity)
    }

    private var planHeaderRow: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Annual")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(annualPlanSummaryText)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text("$99/year")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
    }

    private var annualPlanSummaryText: String {
        return "Add sites once. Use them on Mac and iPhone."
    }

    // MARK: - Restore

    private var restoreButton: some View {
        Button {
            Task {
                await restoreOrRefreshPurchases()
            }
        } label: {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Group {
                    if isRestoringPurchases {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: ReFocusIconography.Website.restorePolicy)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.brand)
                    }
                }
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(DesignSystem.Colors.backgroundElevated)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(isRestoringPurchases ? "Checking purchase" : (premiumManager.isPremium ? "Check purchase" : "Restore purchase"))
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(restorePurchaseDetailText)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(DesignSystem.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
        }
        .buttonStyle(.plain)
        .disabled(premiumManager.isLoading || isRestoringPurchases || purchasingProductID != nil)
        .accessibilityLabel(
            isRestoringPurchases
                ? "Checking purchase"
                : (premiumManager.isPremium ? "Check purchase" : "Restore purchase")
        )
    }

    private var restorePurchaseDetailText: String {
        if isRestoringPurchases {
            return "Talking to the App Store."
        }
        if premiumManager.isPremium {
            return "Refresh Premium for this Apple ID."
        }
        return "Already on Premium? Refresh with this Apple ID."
    }

    // MARK: - Premium Setup

    private var premiumSetupSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                premiumSetupLeadingMark

                VStack(alignment: .leading, spacing: 4) {
                    Text(premiumSetupTitle)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(premiumSetupSummary)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()
            }

            premiumSetupAction

            premiumSetupDetailsDisclosure

            if let premiumSetupProblemText {
                Text(premiumSetupProblemText)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 14)
    }

    @ViewBuilder
    private var premiumSetupLeadingMark: some View {
        premiumSetupMark
            .frame(width: 36, height: 36)
            .background {
                Circle().fill(premiumSetupColor.opacity(0.12))
            }
    }

    private var premiumSetupDetailsDisclosure: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                VStack(spacing: 1) {
                    premiumSetupStepRow(
                        icon: ReFocusIconography.Premium.purchaseVerified,
                        title: "Plan",
                        detail: "Unlocked.",
                        status: "On",
                        color: DesignSystem.Colors.positive
                    )

                    premiumSetupStepRow(
                        icon: supabaseManager.isAuthenticated ? ReFocusIconography.Premium.accountConnected : ReFocusIconography.Premium.accountNeeded,
                        title: "Account",
                        detail: supabaseManager.isAuthenticated
                            ? "Signed in on \(currentDeviceName)."
                            : "Use the same account on Mac and iPhone.",
                        status: supabaseManager.isAuthenticated ? "Signed in" : "Needed",
                        color: supabaseManager.isAuthenticated ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
                    )

                    premiumSetupStepRow(
                        icon: premiumDeviceSyncIcon,
                        title: currentDeviceName,
                        detail: premiumDeviceSyncDetail,
                        status: premiumDeviceSyncStatus,
                        color: premiumDeviceSyncColor
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))

                premiumProtectionSetupSection
                premiumSetupHandoffSection
            }
            .padding(.top, DesignSystem.Spacing.sm)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("What's included")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(premiumSetupDetailsSummary)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                Spacer(minLength: 0)
            }
        }
        .tint(DesignSystem.Colors.textSecondary)
    }

    private func premiumSetupStepRow(
        icon: String,
        title: String,
        detail: String,
        status: String,
        color: Color
    ) -> some View {
        premiumSetupStepRow(
            title: title,
            detail: detail,
            status: status,
            color: color
        ) {
            premiumSetupSymbolIcon(icon, color: color)
        }
    }

    private func premiumSetupStepRow<Icon: View>(
        title: String,
        detail: String,
        status: String,
        color: Color,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            icon()
                .frame(width: 32, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Spacer()

                    Text(status)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background {
                            Capsule().fill(color.opacity(0.12))
                        }
                }

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.backgroundSubtle)
    }

    private func premiumSetupSymbolIcon(_ icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 24, height: 24)
    }

    @ViewBuilder
    private var premiumSavedWebsiteSetupIcon: some View {
        if savedWebsiteDomains.isEmpty {
            premiumSetupSymbolIcon(ReFocusIconography.Premium.websitePolicyEmpty, color: DesignSystem.Colors.warning)
        } else {
            WebsiteFaviconStack(
                domains: savedWebsiteDomains,
                maxVisible: 2,
                size: 26,
                spacing: -8,
                style: .bare
            )
        }
    }

    #if os(iOS)
    @ViewBuilder
    private var premiumLocalAppSetupIcon: some View {
        if blockEnforcementManager.localAppSelection.hasSelections {
            ReFocusScreenTimeTargetIcon(
                selection: blockEnforcementManager.localAppSelection.selection,
                size: 26,
                tint: DesignSystem.Colors.positive
            )
        } else {
            premiumSetupSymbolIcon(ReFocusIconography.Premium.localApps, color: DesignSystem.Colors.warning)
        }
    }
    #elseif os(macOS)
    @ViewBuilder
    private var premiumLocalAppSetupIcon: some View {
        if let app = macAppBlocker.blockedApps.first {
            MacAppIcon(app: app, size: 26, cornerRadius: 7)
        } else {
            premiumSetupSymbolIcon(
                macAppBlocker.blockedApps.isEmpty ? ReFocusIconography.Premium.localApps : ReFocusIconography.Premium.localAppsSelected,
                color: macAppBlocker.blockedApps.isEmpty ? DesignSystem.Colors.warning : DesignSystem.Colors.positive
            )
        }
    }
    #endif

    private var premiumProtectionSetupSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text(currentDeviceName)
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                Spacer()

                Text(premiumProtectionStatusLabel)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(premiumProtectionColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background {
                        Capsule().fill(premiumProtectionColor.opacity(0.12))
                    }
            }

            VStack(spacing: 1) {
                #if os(iOS)
                premiumSetupStepRow(
                    icon: blockEnforcementManager.isScreenTimeAuthorized ? ReFocusIconography.Premium.setupProof : ReFocusIconography.Premium.nativeBlocking,
                    title: "iPhone apps",
                    detail: blockEnforcementManager.isScreenTimeAuthorized
                        ? "iPhone app blocking is allowed."
                        : "Turn on Screen Time before apps can block here.",
                    status: blockEnforcementManager.isScreenTimeAuthorized ? "Allowed" : "Needed",
                    color: blockEnforcementManager.isScreenTimeAuthorized ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
                )

                premiumSetupStepRow(
                    title: "App choices",
                    detail: blockEnforcementManager.localAppSelection.hasSelections
                        ? "Apps selected."
                        : "Pick at least one app or category for the first focus.",
                    status: blockEnforcementManager.localAppSelection.hasSelections ? "Selected" : "Add",
                    color: blockEnforcementManager.localAppSelection.hasSelections ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
                ) {
                    premiumLocalAppSetupIcon
                }

                    premiumSetupStepRow(
                        title: "Sites",
                        detail: websiteSyncManager.blockedWebsites.isEmpty
                        ? "Add sites once."
                        : "Sites saved.",
                        status: websiteSyncManager.blockedWebsites.isEmpty ? "Add" : "Saved",
                        color: websiteSyncManager.blockedWebsites.isEmpty ? DesignSystem.Colors.warning : DesignSystem.Colors.positive
                    ) {
                    premiumSavedWebsiteSetupIcon
                }

                premiumSetupStepRow(
                    icon: contentBlocker.isEnabled ? ReFocusIconography.Premium.safariPrepared : ReFocusIconography.Premium.safari,
                    title: "Safari",
                    detail: contentBlocker.isEnabled
                        ? FocusHeroHonestyPlanner.safariRulesSurfaceDetail(
                            premiumSafariDiagnosticsStatus
                        )
                        : "Turn on Safari before saved sites can block here.",
                    status: contentBlocker.isEnabled
                        ? FocusHeroHonestyPlanner.safariRulesSurfaceStatus(
                            premiumSafariDiagnosticsStatus
                        )
                        : "Settings",
                    color: FocusHeroHonestyPlanner.safariLaunchReadinessMayCount(
                        safariEnabled: contentBlocker.isEnabled,
                        diagnosticsStatus: premiumSafariDiagnosticsStatus
                    ) ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
                )
                #elseif os(macOS)
                premiumSetupStepRow(
                    icon: macAppBlocker.hasAccessibilityPermission ? ReFocusIconography.Premium.setupProof : ReFocusIconography.Premium.accessibility,
                    title: "Mac apps",
                    detail: macAppBlocker.hasAccessibilityPermission
                        ? "Mac app blocking is allowed."
                        : "Turn on Accessibility before Mac apps can close here.",
                    status: macAppBlocker.hasAccessibilityPermission ? "Allowed" : "Needed",
                    color: macAppBlocker.hasAccessibilityPermission ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
                )

                premiumSetupStepRow(
                    title: "App choices",
                    detail: macAppBlocker.blockedApps.isEmpty
                        ? "Pick at least one Mac app for the first focus."
                        : "Mac apps selected.",
                    status: macAppBlocker.blockedApps.isEmpty ? "Add" : "Selected",
                    color: macAppBlocker.blockedApps.isEmpty ? DesignSystem.Colors.warning : DesignSystem.Colors.positive
                ) {
                    premiumLocalAppSetupIcon
                }

                premiumSetupStepRow(
                    title: "Sites",
                    detail: websiteSyncManager.blockedWebsites.isEmpty
                        ? "Add sites once."
                        : "Sites saved.",
                    status: websiteSyncManager.blockedWebsites.isEmpty ? "Add" : "Saved",
                    color: websiteSyncManager.blockedWebsites.isEmpty ? DesignSystem.Colors.warning : DesignSystem.Colors.positive
                ) {
                    premiumSavedWebsiteSetupIcon
                }

                premiumSetupStepRow(
                    icon: premiumMacWebsiteBlockerIcon,
                    title: "Site blocking",
                    detail: premiumMacWebsiteBlockerDetail,
                    status: premiumMacWebsiteBlockerStatus,
                    color: premiumMacWebsiteBlockerColor
                )
                #endif
            }
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
    }

    private var premiumSetupHandoffSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: ReFocusIconography.Premium.setupHandoff)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .frame(width: 28, height: 28)
                    .background {
                        Circle().fill(DesignSystem.Colors.accent.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Help & Support")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(premiumSetupHandoffSummary)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    copyPremiumSetupHandoffReport()
                } label: {
                    premiumSetupHandoffActionLabel("Copy", icon: ReFocusIconography.Premium.receiptCopy)
                }
                .buttonStyle(.plain)

                ShareLink(item: premiumSetupHandoffReport) {
                    premiumSetupHandoffActionLabel("Share", icon: ReFocusIconography.Premium.receiptShare)
                }
            }

            Text(premiumSetupHandoffCopiedText)
                .font(.system(size: 11))
                .foregroundStyle(premiumSetupHandoffCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.positive)
        }
    }

    private func premiumSetupHandoffActionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .foregroundStyle(DesignSystem.Colors.accent)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, 8)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .fill(DesignSystem.Colors.accent.opacity(0.1))
        }
    }

    @ViewBuilder
    private var premiumSetupAction: some View {
        if !supabaseManager.isAuthenticated {
            SyncAppleSignInButton(
                onSignedIn: {
                    premiumManager.clearSyncActivationError()
                },
                onSyncNeedsRetry: {
                    premiumManager.markPremiumSyncNeedsRetryAfterSignIn()
                }
            )
        } else if !isPremiumSetupComplete {
            Button {
                Task {
                    await retryPremiumSetupSync()
                }
            } label: {
                HStack(spacing: 8) {
                    if isRetryingPremiumSetupSync {
                        ProgressView()
                            .controlSize(.small)
                    }

                    Text(isRetryingPremiumSetupSync ? "Saving" : "Save on \(currentDeviceName)")
                        .font(DesignSystem.Typography.buttonSmall)
                }
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.accent)
                }
            }
            .buttonStyle(.plain)
            .disabled(isRetryingPremiumSetupSync)
        } else {
            Button {
                openFirstProtectedSetup()
            } label: {
                HStack(spacing: 8) {
                    if isTurningOnMacWebsiteBlocking {
                        ProgressView()
                            .controlSize(.small)
                    }

                    Text(premiumSetupNextActionTitle)
                        .font(DesignSystem.Typography.buttonSmall)
                }
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.accent)
                }
            }
            .buttonStyle(.plain)
            .disabled(isTurningOnMacWebsiteBlocking)
        }
    }

    private var isPremiumSetupComplete: Bool {
        premiumManager.isPremium &&
            supabaseManager.isAuthenticated &&
            syncCoordinator.syncStatus == .synced &&
            deviceRegistry.currentDeviceIsRegistered
    }

    @ViewBuilder
    private var premiumSetupMark: some View {
        if isPremiumSetupComplete {
            ReFocusLinkMark(size: 24, tone: .synced)
        } else if premiumSetupProblemText != nil {
            ReFocusLinkMark(size: 24, tone: .warning)
        } else {
            ReFocusLinkMark(size: 24, tone: .idle)
        }
    }

    private var premiumSetupColor: Color {
        if isPremiumSetupComplete { return DesignSystem.Colors.positive }
        if premiumSetupProblemText != nil { return DesignSystem.Colors.warning }
        return DesignSystem.Colors.accent
    }

    private var premiumSetupSummary: String {
        if isPremiumSetupComplete {
            if shouldAddPremiumWebsites {
                return "Add sites once."
            }

            #if os(iOS)
            if shouldTurnOnPremiumSafari {
                return "Turn on Safari before saved sites block here."
            }
            #elseif os(macOS)
            if shouldFixPremiumMacBlocking {
                if premiumMacBlockingFixCopiedAt != nil {
                    return "Steps copied. Chrome will keep opening sites until Mac setup is fixed."
                }

                return "Chrome still opens."
            }

            if shouldTurnOnPremiumMacBlocking {
                return "Turn on Mac to block sites."
            }
            #endif

            if savedWebsiteCount > 0 {
                return "Sites saved. Apps stay on \(currentDeviceName)."
            }

            return "Add sites once."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once. Add sites once."
        }

        return "Add sites once."
    }

    private var premiumSetupDetailsSummary: String {
        if isPremiumSetupComplete {
            if shouldAddPremiumWebsites { return "Add sites" }

            #if os(iOS)
            if shouldTurnOnPremiumSafari { return "Turn on Safari" }
            #elseif os(macOS)
            if shouldFixPremiumMacBlocking { return "Set up Mac" }
            if shouldTurnOnPremiumMacBlocking { return "Turn on Mac" }
            #endif

            return premiumProtectionReadyCount == premiumProtectionTotal ? "Done" : "Choose apps"
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once"
        }

        return "Saved"
    }

    private var premiumSetupTitle: String {
        if !supabaseManager.isAuthenticated { return "Sign in once" }
        if !isPremiumSetupComplete { return "Save on \(currentDeviceName)" }
        if shouldAddPremiumWebsites { return "Add sites" }

        #if os(iOS)
        if shouldTurnOnPremiumSafari { return "Turn on Safari" }
        #elseif os(macOS)
        if shouldFixPremiumMacBlocking { return "Set up Mac" }
        if shouldTurnOnPremiumMacBlocking { return "Turn on Mac" }
        #endif

        return "Start Focus"
    }

    private var premiumSetupNextActionTitle: String {
        if isTurningOnMacWebsiteBlocking {
            return "Turning on"
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple"
        }

        if !isPremiumSetupComplete {
            return "Save on \(currentDeviceName)"
        }

        if shouldAddPremiumWebsites { return "Add sites" }

        #if os(iOS)
        if shouldTurnOnPremiumSafari { return "Turn on Safari" }
        #elseif os(macOS)
        if shouldFixPremiumMacBlocking { return "Set up Mac" }
        if shouldTurnOnPremiumMacBlocking { return "Turn on Mac" }
        #endif

        return "Start Focus"
    }

    private var premiumSetupNextStepDetail: String {
        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple once."
        }

        if !isPremiumSetupComplete {
            return "Save on \(currentDeviceName)."
        }

        if shouldAddPremiumWebsites {
            return "Add sites to start."
        }

        #if os(iOS)
        if shouldTurnOnPremiumSafari {
            return "Open settings and turn on the ReFocus Safari blocker."
        }
        #elseif os(macOS)
        if shouldFixPremiumMacBlocking {
            if premiumMacBlockingFixCopiedAt != nil {
                return "Steps copied. Chrome will keep opening sites until Mac setup is fixed."
            }

            return "Chrome still opens."
        }

        if shouldTurnOnPremiumMacBlocking {
            return "Turn on Mac. Start Focus."
        }
        #endif

        if premiumProtectionReadyCount < premiumProtectionTotal {
            return "Choose apps for \(currentDeviceName)."
        }

        return "Start Focus with saved sites."
    }

    private var premiumSetupHandoffSummary: String {
        if !supabaseManager.isAuthenticated {
            return "Sign in first. Help is here if you need it."
        }

        if !isPremiumSetupComplete {
            return "Open ReFocus on \(otherPremiumDeviceName)."
        }

        #if os(macOS)
        if shouldFixPremiumMacBlocking {
            return premiumMacBlockingFixCopiedAt == nil
                ? "Keep this help here if Mac still does not block."
                : "Mac setup steps are copied."
        }
        #endif

        if premiumProtectionReadyCount < premiumProtectionTotal {
            return "Keep this help here if blocking does not finish."
        }

        return "Everything is set. Keep this for help only."
    }

    private var premiumSetupHandoffCopiedText: String {
        guard let premiumSetupHandoffCopiedAt else {
            return "Private until you copy or share."
        }

        return "Help copied \(relativeStatusTime(premiumSetupHandoffCopiedAt))."
    }

    private var premiumProtectionTotal: Int { 4 }

    private var premiumProtectionReadyCount: Int {
        var count = 0
        #if os(iOS)
        if blockEnforcementManager.isScreenTimeAuthorized { count += 1 }
        if blockEnforcementManager.localAppSelection.hasSelections { count += 1 }
        if !websiteSyncManager.blockedWebsites.isEmpty { count += 1 }
        if FocusHeroHonestyPlanner.safariLaunchReadinessMayCount(
            safariEnabled: contentBlocker.isEnabled,
            diagnosticsStatus: premiumSafariDiagnosticsStatus
        ) { count += 1 }
        #elseif os(macOS)
        if macAppBlocker.hasAccessibilityPermission { count += 1 }
        if !macAppBlocker.blockedApps.isEmpty { count += 1 }
        if !websiteSyncManager.blockedWebsites.isEmpty { count += 1 }
        if FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount(
            premiumMacFilterDiagnosticsStatus
        ) { count += 1 }
        #endif
        return count
    }

    private var premiumProtectionStatusLabel: String {
        premiumProtectionReadyCount == premiumProtectionTotal ? "Done" : "Choose apps"
    }

    private var premiumProtectionColor: Color {
        premiumProtectionReadyCount == premiumProtectionTotal ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
    }

    private var shouldAddPremiumWebsites: Bool {
        isPremiumSetupComplete && websiteSyncManager.blockedWebsites.isEmpty
    }

    #if os(iOS)
    private var premiumSafariDiagnosticsStatus: String {
        FocusHeroHonestyPlanner.safariRulesStatus(
            savedHostCount: websiteSyncManager.blockedWebsites.count,
            writtenRuleCount: contentBlocker.blockedDomainCount,
            compiledHostCount: blockEnforcementManager.compiledWebsiteDomains.count,
            safariEnabled: contentBlocker.isEnabled,
            shouldBlock: blockEnforcementManager.websitePolicyShouldBlock
        )
    }

    private var shouldTurnOnPremiumSafari: Bool {
        isPremiumSetupComplete &&
            !websiteSyncManager.blockedWebsites.isEmpty &&
            !contentBlocker.isEnabled
    }
    #elseif os(macOS)
    private var shouldFixPremiumMacBlocking: Bool {
        isPremiumSetupComplete &&
            !websiteSyncManager.blockedWebsites.isEmpty &&
            macBlockingNeedsSignedBuild
    }

    private var shouldTurnOnPremiumMacBlocking: Bool {
        isPremiumSetupComplete &&
            !websiteSyncManager.blockedWebsites.isEmpty &&
            !networkManager.isEnabled &&
            !macBlockingNeedsSignedBuild
    }

    private var macBlockingNeedsSignedBuild: Bool {
        networkManager.activationFailureNeedsSignedBuild
    }

    private var premiumMacFilterDiagnosticsStatus: String {
        FocusHeroHonestyPlanner.macFilterRulesStatus(
            savedHostCount: websiteSyncManager.blockedWebsites.count,
            filterEnabled: networkManager.isEnabled,
            blockingIsActive: networkManager.policyBlockingIsActive,
            shouldBlock: BlockEnforcementManager.shared.websitePolicyShouldBlock,
            savedHosts: networkManager.savedPolicyHosts,
            compiledHosts: BlockEnforcementManager.shared.compiledWebsiteDomains,
            needsSignedBuild: macBlockingNeedsSignedBuild,
            fallbackStatus: networkManager.status
        )
    }

    private var premiumMacWebsiteBlockerIcon: String {
        if FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount(
            premiumMacFilterDiagnosticsStatus
        ) { return ReFocusIconography.Premium.networkFilter }
        if macBlockingNeedsSignedBuild { return ReFocusIconography.Premium.diagnostics }
        return ReFocusIconography.Premium.networkSetup
    }

    private var premiumMacWebsiteBlockerDetail: String {
        if networkManager.isEnabled {
            return FocusHeroHonestyPlanner.macFilterRulesSurfaceDetail(
                premiumMacFilterDiagnosticsStatus
            )
        }

        if macBlockingNeedsSignedBuild {
            return "Chrome still opens."
        }

        return "Turn on Mac to block sites."
    }

    private var premiumMacWebsiteBlockerStatus: String {
        if networkManager.isEnabled {
            return FocusHeroHonestyPlanner.macFilterRulesSurfaceStatus(
                premiumMacFilterDiagnosticsStatus
            )
        }
        if macBlockingNeedsSignedBuild { return "Set up" }
        return "Settings"
    }

    private var premiumMacWebsiteBlockerColor: Color {
        FocusHeroHonestyPlanner.macFilterLaunchReadinessMayCount(
            premiumMacFilterDiagnosticsStatus
        ) ? DesignSystem.Colors.positive : DesignSystem.Colors.warning
    }
    #endif

    private var premiumDeviceSyncIcon: String {
        if isPremiumSetupComplete { return ReFocusIconography.Premium.syncMatched }
        if premiumSetupProblemText != nil { return ReFocusIconography.Premium.syncProblem }
        if syncCoordinator.syncStatus == .connecting || deviceRegistry.isRegistering { return ReFocusIconography.Premium.syncUploading }
        return ReFocusIconography.Premium.deviceSync
    }

    private var premiumDeviceSyncStatus: String {
        if isPremiumSetupComplete { return "Saved" }
        if syncCoordinator.syncStatus == .connecting || deviceRegistry.isRegistering { return "Saving" }
        if premiumSetupProblemText != nil { return "Try again" }
        if !supabaseManager.isAuthenticated { return "Waiting" }
        return "Set up"
    }

    private var premiumDeviceSyncColor: Color {
        if isPremiumSetupComplete { return DesignSystem.Colors.positive }
        if premiumSetupProblemText != nil { return DesignSystem.Colors.warning }
        if syncCoordinator.syncStatus == .connecting || deviceRegistry.isRegistering { return DesignSystem.Colors.accent }
        return DesignSystem.Colors.warning
    }

    private var premiumDeviceSyncDetail: String {
        if isPremiumSetupComplete {
            if savedWebsiteCount == 0 {
                return "\(currentDeviceName) is set up for saved sites."
            }

            return "Sites saved."
        }

        if !supabaseManager.isAuthenticated {
            return "Waiting for Apple sign-in."
        }

        if syncCoordinator.syncStatus == .connecting || deviceRegistry.isRegistering {
            return "Adding \(currentDeviceName)."
        }

        return "Add \(currentDeviceName)."
    }

    private var premiumSetupProblemText: String? {
        if let message = premiumManager.syncActivationError {
            return message
        }

        if syncCoordinator.syncStatus == .error {
            return "Add \(currentDeviceName) again."
        }

        if let error = deviceRegistry.registryError {
            return error.localizedDescription
        }

        return nil
    }

    private var purchaseTrustStatusIcon: String {
        if purchasingProductID != nil || isRestoringPurchases { return ReFocusIconography.Premium.purchasePending }
        switch latestPurchaseTrustEvent {
        case .purchaseMissing, .restoreMissing, .restoreCheckFailed, .restoreAccountMismatch:
            return ReFocusIconography.Premium.billingSupport
        case .purchaseVerified, .restoreVerified:
            return ReFocusIconography.Premium.purchaseVerified
        case nil:
            return ReFocusIconography.Premium.nativeBlocking
        }
    }

    private var purchaseTrustStatusColor: Color {
        if purchasingProductID != nil || isRestoringPurchases { return DesignSystem.Colors.accent }
        switch latestPurchaseTrustEvent {
        case .purchaseMissing, .restoreMissing, .restoreCheckFailed, .restoreAccountMismatch:
            return DesignSystem.Colors.warning
        case .purchaseVerified, .restoreVerified:
            return DesignSystem.Colors.positive
        case nil:
            return DesignSystem.Colors.textMuted
        }
    }

    private var purchaseTrustStatusText: String {
        if let purchasingProductID {
            return "Confirming \(planName(for: purchasingProductID)) with the App Store."
        }

        if isRestoringPurchases {
            return "Checking App Store purchases."
        }

        switch latestPurchaseTrustEvent {
        case .purchaseVerified(let date):
            return "Purchase verified \(relativeStatusTime(date)). \(premiumPostPurchaseNextStepText)"
        case .purchaseMissing(let date):
            return "Purchase finished, but your plan is not active yet \(relativeStatusTime(date)). Restore purchases or contact support."
        case .restoreVerified(let date):
            return "Purchase refreshed \(relativeStatusTime(date)). \(premiumPostPurchaseNextStepText)"
        case .restoreMissing(let date):
            return "No active subscription found \(relativeStatusTime(date)). Check the Apple ID or subscribe here."
        case .restoreCheckFailed(let date):
            return "Could not reach the App Store \(relativeStatusTime(date)). Your plan is unchanged — try again when online."
        case .restoreAccountMismatch(let date):
            return "\(PremiumAccountMismatchCopy.restoreError) Checked \(relativeStatusTime(date))."
        case nil:
            return "Billed by Apple."
        }
    }

    private var premiumPostPurchaseNextStepText: String {
        if !supabaseManager.isAuthenticated {
            return "Next: sign in once."
        }

        if !isPremiumSetupComplete {
            return "Next: add \(currentDeviceName)."
        }

        return "Next: \(premiumSetupNextActionTitle)."
    }

    private var premiumPurchaseNextStepPreviewText: String {
        return "Billed by Apple."
    }

    private var premiumPurchaseEventSummary: String {
        if let purchaseCompletedAt {
            return "Purchase verified \(paywallReportDate(purchaseCompletedAt))"
        }

        if let purchaseMissingAt {
            return "Purchase finished without active plan \(paywallReportDate(purchaseMissingAt))"
        }

        if let restoreCompletedAt {
            return "Purchase refreshed \(paywallReportDate(restoreCompletedAt))"
        }

        if let restoreCheckedAt {
            return "Last checked \(paywallReportDate(restoreCheckedAt))"
        }

        return "No purchase event in this sheet"
    }

    private var productCatalogStatusText: String {
        if premiumManager.isLoading {
            return "The App Store is loading the yearly plan."
        }

        if premiumManager.purchaseError != nil {
            return "The App Store could not load the plan. Try again."
        }

        return "The yearly plan has not loaded yet."
    }

    private var productCatalogReportCopiedText: String {
        guard let productCatalogReportCopiedAt else {
            return "Help details are available if support asks."
        }

        return "Help copied \(relativeStatusTime(productCatalogReportCopiedAt))."
    }

    private var productCatalogReport: String {
        let loadedProductIds = productCatalogLoadedSubscriptionIds
        let loadedConsumableIds = productCatalogLoadedConsumableIds
        return [
            "ReFocus Paywall StoreKit Report",
            "Generated: \(paywallReportDate(Date()))",
            "Platform: \(paywallReportPlatform)",
            "Subscription active: \(premiumManager.isPremium ? "yes" : "no")",
            "Loading: \(premiumManager.isLoading ? "yes" : "no")",
            "Expected subscription ids: \(PremiumManager.subscriptionProductIds.joined(separator: ", "))",
            "Loaded subscription ids: \(loadedProductIds)",
            "Loaded consumable ids: \(loadedConsumableIds)",
            "Purchase error: \(premiumManager.purchaseError ?? "none")",
            "Purchase detail: \(premiumManager.purchaseSystemDetail ?? "none")",
            "Sync activation: \(premiumManager.syncActivationError ?? "available or not attempted")",
            "Last purchase verified: \(paywallReportDate(purchaseCompletedAt))",
            "Last purchase without active plan: \(paywallReportDate(purchaseMissingAt))",
            "Last restore check: \(paywallReportDate(restoreCheckedAt))",
            "Last restore refresh: \(paywallReportDate(restoreCompletedAt))",
            "App Store manages billing, renewal, cancellation, refunds, and receipts."
        ].joined(separator: "\n")
    }

    private var premiumSetupHandoffReport: String {
        [
            "ReFocus Plan Help",
            "Generated: \(paywallReportDate(Date()))",
            "Platform: \(paywallReportPlatform)",
            "Purchase event: \(premiumPurchaseEventSummary)",
            "Next action: \(premiumSetupNextActionTitle)",
            "Next detail: \(premiumSetupNextStepDetail)",
            "Subscription active: \(premiumManager.isPremium ? "yes" : "no")",
            "Apple account: \(supabaseManager.isAuthenticated ? "connected" : "needed")",
            "Current device registered: \(deviceRegistry.currentDeviceIsRegistered ? "yes" : "no")",
            "\(currentDeviceName): \(premiumDeviceSyncStatus) - \(premiumDeviceSyncDetail)",
            "Saved sites: \(websiteSyncManager.blockedWebsites.count)",
            "Protection: \(premiumProtectionReadyCount)/\(premiumProtectionTotal)",
            "Needs attention: \(premiumSetupProblemText ?? "none")",
            "Apps are chosen separately. Saved sites use the paid account.",
            "Signed-device check still needed for Screen Time, Safari, and Network Filter blocking.",
            "Open ReFocus on \(otherPremiumDeviceName). Sign in with Apple. Save \(otherPremiumDeviceName). Start Focus."
        ].joined(separator: "\n")
    }

    #if os(macOS)
    private var premiumMacBlockingFixReport: String {
        [
            "ReFocus Mac Blocking Setup",
            "Generated: \(paywallReportDate(Date()))",
            "Platform: \(paywallReportPlatform)",
            "Status: Chrome still opens.",
            "Sites are saved. Blocking is not.",
            "",
            "What this means:",
            "ReFocus can save and sync your sites. Mac cannot stop Chrome until the signed filter setup passes.",
            "",
            "Why it needs setup:",
            "macOS only accepts the ReFocus website filter when both the Mac app and ReFocusNetworkFilter are signed by an Apple Development team with the App Group and Network Extension entitlements.",
            "",
            "Do this first:",
            "1. Open Xcode Settings -> Accounts and sign into the Apple Developer account.",
            "2. Create or download an Apple Development certificate.",
            "3. Preview detected team: swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto",
            "4. Apply detected team: swift Tools/Signing/SetDevelopmentTeam.swift --auto",
            "5. If auto-detect finds multiple teams, apply the exact team: swift Tools/Signing/SetDevelopmentTeam.swift TEAMID",
            "6. Rebuild the Mac app from Xcode.",
            "7. Check it: swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready",
            "",
            "Start Focus. Test a saved site in Chrome and Safari.",
            "",
            "Until that check passes, saved sites sync but Chrome will keep opening them."
        ].joined(separator: "\n")
    }
    #endif

    private var productCatalogLoadedSubscriptionIds: String {
        let ids = premiumManager.products.map(\.id).sorted().joined(separator: ", ")
        return ids.isEmpty ? "none" : ids
    }

    private var productCatalogLoadedConsumableIds: String {
        let ids = premiumManager.overrideProducts.map(\.id).sorted().joined(separator: ", ")
        return ids.isEmpty ? "none" : ids
    }

    private var productCatalogSupportMailURL: URL {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = supportEmailAddress
        components.queryItems = [
            URLQueryItem(name: "subject", value: "ReFocus plan loading issue"),
            URLQueryItem(name: "body", value: productCatalogReport)
        ]
        return components.url ?? URL(string: "mailto:\(supportEmailAddress)")!
    }

    private var paywallReportPlatform: String {
        #if os(iOS)
        return "iOS"
        #elseif os(macOS)
        return "macOS"
        #else
        return "unknown"
        #endif
    }

    private func purchasePremiumProduct(_ product: Product) async {
        guard purchasingProductID == nil, !isRestoringPurchases else { return }

        guard supabaseManager.isAuthenticated else {
            pendingPurchaseProductID = product.id
            showingPurchaseAccountSetup = true
            return
        }

        purchasingProductID = product.id
        defer { purchasingProductID = nil }

        let success = await premiumManager.purchase(product)
        await refreshPremiumSetupState()
        if success, premiumManager.isPremium {
            ReFocusHaptics.completion()
            let eventDate = Date()
            purchaseCompletedAt = eventDate
            purchaseMissingAt = nil
            restoreMissingAt = nil
            latestPurchaseTrustEvent = .purchaseVerified(eventDate)
            if premiumManager.canUsePremiumSync {
                onVerifiedPurchase?()
                dismiss()
            }
        } else if success {
            ReFocusHaptics.failure()
            purchaseCompletedAt = nil
            restoreCompletedAt = nil
            let eventDate = Date()
            purchaseMissingAt = eventDate
            latestPurchaseTrustEvent = .purchaseMissing(eventDate)
        }
    }

    private func continuePendingPurchaseAfterSignIn() {
        guard let pendingPurchaseProductID,
              let product = premiumManager.products.first(where: { $0.id == pendingPurchaseProductID }) else {
            self.pendingPurchaseProductID = nil
            return
        }

        self.pendingPurchaseProductID = nil
        showingPurchaseAccountSetup = false
        Task { @MainActor in
            await purchasePremiumProduct(product)
        }
    }

    private func restoreOrRefreshPurchases() async {
        guard !isRestoringPurchases, purchasingProductID == nil else { return }

        isRestoringPurchases = true
        defer { isRestoringPurchases = false }

        let outcome = await premiumManager.restorePurchases()
        restoreCheckedAt = Date()
        switch outcome {
        case .restored:
            ReFocusHaptics.completion()
            let eventDate = Date()
            restoreCompletedAt = eventDate
            purchaseMissingAt = nil
            restoreMissingAt = nil
            restoreCheckFailedAt = nil
            latestPurchaseTrustEvent = .restoreVerified(eventDate)
            await refreshPremiumSetupState()
        case .noEntitlement:
            ReFocusHaptics.criticalWarning()
            restoreCompletedAt = nil
            purchaseMissingAt = nil
            let eventDate = Date()
            restoreMissingAt = eventDate
            restoreCheckFailedAt = nil
            latestPurchaseTrustEvent = .restoreMissing(eventDate)
        case .belongsToAnotherAccount:
            ReFocusHaptics.criticalWarning()
            restoreCompletedAt = nil
            purchaseMissingAt = nil
            restoreMissingAt = nil
            restoreCheckFailedAt = nil
            latestPurchaseTrustEvent = .restoreAccountMismatch(Date())
        case .checkFailed:
            ReFocusHaptics.failure()
            // The App Store never answered — do NOT tell a possibly-paying
            // subscriber they have no plan, and keep any purchase-missing
            // state intact for support context.
            restoreCompletedAt = nil
            restoreMissingAt = nil
            let eventDate = Date()
            restoreCheckFailedAt = eventDate
            latestPurchaseTrustEvent = .restoreCheckFailed(eventDate)
        }
    }

    private func planName(for productID: String) -> String {
        switch productID {
        case PremiumManager.yearlyProductId:
            return "Annual"
        case PremiumManager.monthlyProductId:
            return "Monthly"
        default:
            return "Plan"
        }
    }

    private func relativeStatusTime(_ date: Date) -> String {
        if Date().timeIntervalSince(date) < 5 {
            return "just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func paywallReportDate(_ date: Date?) -> String {
        guard let date else { return "never" }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    private func copyProductCatalogReport() {
        copyToPasteboard(productCatalogReport)
        productCatalogReportCopiedAt = Date()
    }

    private func copyPremiumSetupHandoffReport() {
        copyToPasteboard(premiumSetupHandoffReport)
        premiumSetupHandoffCopiedAt = Date()
    }

    #if os(macOS)
    private func copyPremiumMacBlockingFixReport() {
        copyToPasteboard(premiumMacBlockingFixReport)
        premiumMacBlockingFixCopiedAt = Date()
    }
    #endif

    private func copyToPasteboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        #endif
    }

    private func refreshPremiumSetupState() async {
        if supabaseManager.isAuthenticated {
            _ = await premiumManager.activatePremiumSync()
        }
    }

    private func retryPremiumSetupSync() async {
        guard supabaseManager.isAuthenticated else { return }

        isRetryingPremiumSetupSync = true
        defer { isRetryingPremiumSetupSync = false }

        let synced = await premiumManager.activatePremiumSync()
        if synced {
            premiumManager.clearSyncActivationError()
        }
    }

    private func openFirstProtectedSetup() {
        if shouldAddPremiumWebsites {
            dismissAndNavigate(tab: "websites", screen: "websites")
            return
        }

        #if os(iOS)
        if shouldTurnOnPremiumSafari {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            return
        }
        #elseif os(macOS)
        if shouldFixPremiumMacBlocking {
            copyPremiumMacBlockingFixReport()
            dismissAndNavigate(tab: "settings", screen: "protection-diagnostics")
            return
        }

        if shouldTurnOnPremiumMacBlocking {
            Task {
                await turnOnPremiumMacWebsiteBlocking()
            }
            return
        }
        #endif

        dismissAndNavigate(screen: "first-session-setup")
    }

    private func dismissAndNavigate(tab: String? = nil, screen: String) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            var userInfo: [String: Any] = [
                ReFocusDeepLinkKey.screen: screen
            ]

            if let tab {
                userInfo[ReFocusDeepLinkKey.tab] = tab
            }

            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: userInfo
            )
        }
    }

    #if os(macOS)
    private func turnOnPremiumMacWebsiteBlocking() async {
        guard !isTurningOnMacWebsiteBlocking else { return }
        guard !websiteSyncManager.domains.isEmpty else {
            dismissAndNavigate(tab: "websites", screen: "websites")
            return
        }

        isTurningOnMacWebsiteBlocking = true
        defer { isTurningOnMacWebsiteBlocking = false }

        let policy = MacFilterSetupPolicyPlanner.persist(
            setupDomains: websiteSyncManager.domains,
            compiledLive: BlockEnforcementManager.shared.compiledWebsiteDomains,
            liveShouldBlock: BlockEnforcementManager.shared.websitePolicyShouldBlock
        )
        let didEnable = await networkManager.enableFilterAndWait(
            domains: policy.domains,
            blockingIsActive: policy.blockingIsActive
        )
        await networkManager.loadFilterConfiguration()

        if !didEnable || !networkManager.isEnabled {
            dismissAndNavigate(tab: "settings", screen: "protection-diagnostics")
        }
    }
    #endif

    private func purchaseErrorSection(_ message: String) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: ReFocusIconography.Premium.billingSupport)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.warning)
                .frame(width: 24, height: 24)
                .background {
                    Circle().fill(DesignSystem.Colors.warning.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text("Subscription")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(message)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md, elevated: true)
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                .strokeBorder(DesignSystem.Colors.warning.opacity(0.35), lineWidth: 1)
        }
    }

    private func syncActivationErrorSection(_ message: String) -> some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: ReFocusIconography.Premium.syncProblem)
                    .foregroundStyle(DesignSystem.Colors.warning)

                Text(message)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()
            }

            if supabaseManager.isAuthenticated {
                Button {
                    Task {
                        let synced = await premiumManager.activatePremiumSync()
                        if synced {
                            dismiss()
                        }
                    }
                } label: {
                    Text("Try again")
                        .font(DesignSystem.Typography.buttonSmall)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            } else {
                SyncAppleSignInButton(
                    onSignedIn: {
                        premiumManager.clearSyncActivationError()
                        dismiss()
                    },
                    onSyncNeedsRetry: {
                        premiumManager.markPremiumSyncNeedsRetryAfterSignIn()
                    }
                )
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md, elevated: true)
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                .strokeBorder(DesignSystem.Colors.warning.opacity(0.35), lineWidth: 1)
        }
    }

    // MARK: - Terms

    private var termsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: ReFocusIconography.Premium.subscribe)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 28, height: 28)
                    .background {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundElevated)
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Billing")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Subscriptions automatically renew unless cancelled at least 24 hours before the end of the current period.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                Link("Terms of Use", destination: URL(string: "https://refocus.app/terms")!)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Text("·")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                Link("Privacy Policy", destination: URL(string: "https://refocus.app/privacy")!)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .padding(.leading, 28 + DesignSystem.Spacing.sm)
        }
        .padding(DesignSystem.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }
}


// MARK: - Paywall Value Strip

struct PaywallValueStepList: View {
    private let steps: [(title: String, detail: String)] = [
        ("Sites", "Add the pages you keep reopening."),
        ("Devices", "Use them on Mac and iPhone."),
        ("Focus", "Start Focus where you are.")
    ]

    var body: some View {
        VStack(spacing: 1) {
            ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(step.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(step.detail)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 6)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Add sites once. Use them on Mac and iPhone. Start Focus.")
    }
}

// MARK: - Product Row

struct ProductRow: View {
    let product: Product
    var savedWebsiteCount: Int = 0
    let onPurchase: () -> Void
    var isRecommended: Bool = false
    var isPurchasing: Bool = false

    @StateObject private var premiumManager = PremiumManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.xs) {
                        Text(planTitle)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        if isRecommended {
                            Text("Best value")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background {
                                    Capsule()
                                        .fill(DesignSystem.Colors.backgroundSubtle)
                                }
                        }
                    }

                    Text(planSubtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                VStack(alignment: .trailing, spacing: 2) {
                    if isPurchasing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(DesignSystem.Colors.accent)

                        Text("Confirming")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    } else {
                        Text(planPriceText)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }

                    if let planPeriodText, !isPurchasing {
                        Text(planPeriodText)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }
                }
            }

            PaywallValueStepList()

            Button(action: onPurchase) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    if isPurchasing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(DesignSystem.Colors.background)
                    }

                    Text(isPurchasing ? "Confirming" : purchaseButtonTitle)
                }
            }
            .buttonStyle(PremiumPrimaryCTAButtonStyle(fill: PremiumPaywallCTAChrome.primaryFill))
            .disabled(premiumManager.isLoading || isPurchasing)

        }
        .padding(DesignSystem.Spacing.md)
        .padding(.vertical, isRecommended ? 2 : 0)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.md,
            elevated: true,
            selected: isRecommended,
            shadowRadius: isRecommended ? 16 : 10
        )
        .accessibilityLabel("\(planTitle), \(planPriceText), \(planSubtitle)")
        .accessibilityValue(isPurchasing ? "Confirming purchase" : "Available")
    }

    private var planTitle: String {
        switch product.id {
        case PremiumManager.yearlyProductId:
            return "Annual"
        case PremiumManager.monthlyProductId:
            return "Monthly"
        default:
            return product.displayName
        }
    }

    private var planSubtitle: String {
        switch product.id {
        case PremiumManager.yearlyProductId:
            return "Add sites once. Use them on Mac and iPhone."
        case PremiumManager.monthlyProductId:
            return "Billed monthly."
        default:
            return product.displayName
        }
    }

    private var planPriceText: String {
        switch product.id {
        case PremiumManager.yearlyProductId:
            return PremiumPriceVoice.formattedYearlyPrice(for: product)
        case PremiumManager.monthlyProductId:
            return "\(product.displayPrice)/month"
        default:
            return product.displayPrice
        }
    }

    private var planPeriodText: String? {
        switch product.id {
        case PremiumManager.yearlyProductId, PremiumManager.monthlyProductId:
            return nil
        default:
            return product.subscription.map { subscriptionPeriodText($0.subscriptionPeriod) }
        }
    }

    private var purchaseButtonTitle: String {
        switch product.id {
        case PremiumManager.yearlyProductId:
            return PremiumPriceVoice.subscribeYearlyTitle(for: product)
        case PremiumManager.monthlyProductId:
            return "Subscribe monthly"
        default:
            return "Subscribe"
        }
    }

    private func subscriptionPeriodText(_ period: Product.SubscriptionPeriod) -> String {
        switch period.unit {
        case .day: return "per day"
        case .week: return "per week"
        case .month: return "per month"
        case .year: return "per year"
        @unknown default: return ""
        }
    }
}

struct SecondaryProductRow: View {
    let product: Product
    var savedWebsiteCount: Int = 0
    let onPurchase: () -> Void
    var isPurchasing: Bool = false

    @StateObject private var premiumManager = PremiumManager.shared

    var body: some View {
        // Calm secondary plan card — more breath than a dense price strip; copy locked.
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text(planTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(planSubtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.sm)

            VStack(alignment: .trailing, spacing: DesignSystem.Spacing.xxxs) {
                if isPurchasing {
                    ProgressView()
                        .controlSize(.small)
                        .tint(DesignSystem.Colors.accent)
                } else {
                    Text(product.displayPrice)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                if let subscription = product.subscription, !isPurchasing {
                    Text(subscriptionPeriodText(subscription.subscriptionPeriod))
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }

            Button(action: onPurchase) {
                Text(isPurchasing ? "Confirming" : "Subscribe")
                    .font(DesignSystem.Typography.captionMedium)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(.horizontal, DesignSystem.Spacing.sm + 2)
                    .frame(height: 34)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .disabled(premiumManager.isLoading || isPurchasing)
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .padding(.vertical, DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
        .accessibilityLabel("\(planTitle), \(product.displayPrice), \(planSubtitle)")
        .accessibilityValue(isPurchasing ? "Confirming purchase" : "Secondary option")
    }

    private var planTitle: String {
        switch product.id {
        case PremiumManager.monthlyProductId:
            return "Monthly option"
        default:
            return product.displayName
        }
    }

    private var planSubtitle: String {
        switch product.id {
        case PremiumManager.monthlyProductId:
            return "Billed monthly."
        default:
            return product.displayName
        }
    }

    private func subscriptionPeriodText(_ period: Product.SubscriptionPeriod) -> String {
        switch period.unit {
        case .day: return "per day"
        case .week: return "per week"
        case .month: return "per month"
        case .year: return "per year"
        @unknown default: return ""
        }
    }
}

/// Ink-on-paper Premium subscribe CTA — idle lift, calm press settle via DesignSystem.Interaction.
private struct PremiumPrimaryCTAButtonStyle: ButtonStyle {
    let fill: LinearGradient

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed

        configuration.label
            .font(DesignSystem.Typography.button)
            .foregroundStyle(DesignSystem.Colors.background)
            .frame(maxWidth: .infinity)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(fill)
                    .opacity(pressed ? DesignSystem.Interaction.pressFillDim : 1.0)
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .strokeBorder(
                                pressed
                                    ? DesignSystem.Interaction.pressEdgeHighlight
                                    : DesignSystem.Interaction.idleEdgeHighlight,
                                lineWidth: 1
                            )
                    }
            }
            .shadow(
                color: pressed
                    ? DesignSystem.Interaction.pressDepthShadow
                    : DesignSystem.Interaction.idleDepthShadow,
                radius: pressed
                    ? DesignSystem.Interaction.pressShadowRadius
                    : DesignSystem.Interaction.idleShadowRadius,
                x: 0,
                y: pressed
                    ? DesignSystem.Interaction.pressShadowY
                    : DesignSystem.Interaction.idleShadowY
            )
            .scaleEffect(pressed ? DesignSystem.Interaction.pressScale : 1.0)
            .opacity(pressed ? DesignSystem.Interaction.pressOpacity : 1.0)
            .animation(DesignSystem.Animation.quick, value: pressed)
    }
}

#Preview {
    PremiumPaywallView()
}
