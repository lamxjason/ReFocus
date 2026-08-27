import SwiftUI

#if os(iOS)
import FamilyControls
import ManagedSettings
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct BlocksOverviewView: View {
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    #if os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    #endif
    @State private var isSyncRetrying = false
    @State private var syncRetryError: String?
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                // Opal Blocks breath: header, then lane cards, then quiet sync only when needed.
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                    protectionHeaderCard

                    VStack(alignment: .leading, spacing: 0) {
                        NavigationLink {
                            WebsiteListView()
                        } label: {
                            protectionLane(
                                title: "Sites",
                                detail: websiteLaneDetail,
                                status: websiteLaneStatus,
                                statusColor: websiteLaneStatusColor
                            ) {
                                websiteLaneIcon
                            }
                        }
                        .buttonStyle(.plain)

                        #if os(iOS)
                        Rectangle()
                            .fill(DesignSystem.Colors.border.opacity(0.28))
                            .frame(height: 0.5)
                            .padding(.leading, 74)

                        NavigationLink {
                            AppSelectionView()
                        } label: {
                            protectionLane(
                                title: "iPhone apps",
                                detail: appsLaneDetail,
                                status: appsLaneStatus,
                                statusColor: appsLaneStatusColor
                            ) {
                                appsLaneIcon
                            }
                        }
                        .buttonStyle(.plain)
                        #endif
                    }

                    if shouldShowBlocksSyncCard {
                        syncCard
                    }
                }
                .padding(DesignSystem.Spacing.lg)
                .padding(.bottom, scrollBottomPadding)
                .refocusReadablePage()
            }
            .safeAreaInset(edge: .bottom) {
                Color.clear
                    .frame(height: tabBarClearanceInset)
                    .allowsHitTesting(false)
            }
        }
        .navigationTitle("Blocks")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
    }

    private var protectionHeaderCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text(protectionHeaderTitle)
                .font(DesignSystem.Typography.timerSmall)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)

            Text(protectionHeaderSubtitle)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, DesignSystem.Spacing.sm)
    }

    private var hasProtectionTargets: Bool {
        #if os(iOS)
        blockEnforcementManager.localAppSelection.hasSelections || !websiteSyncManager.blockedWebsites.isEmpty
        #else
        !macAppBlocker.blockedApps.isEmpty || !websiteSyncManager.blockedWebsites.isEmpty
        #endif
    }

    #if os(iOS)
    private var localProtectionTargetCount: Int {
        blockEnforcementManager.localAppSelection.totalCount
    }
    #endif

    private var protectionHeaderTitle: String {
        "Blocks"
    }

    private var protectionHeaderSubtitle: String {
        hasProtectionTargets ? "Edit what Focus will block." : "Choose apps or sites."
    }

    #if os(iOS)
    private var appsLane: BlocksLaneHonestyPlanner.AppsLane {
        BlocksLaneHonestyPlanner.apps(
            hasSelection: localProtectionTargetCount > 0,
            screenTimeApproved: blockEnforcementManager.screenTimeAuthorizationState == .approved,
            isSimulator: {
                #if targetEnvironment(simulator)
                return true
                #else
                return false
                #endif
            }()
        )
    }

    private var appsLaneStatus: String {
        BlocksLaneHonestyPlanner.appsStatus(appsLane)
    }

    private var appsLaneStatusColor: Color {
        appsLane == .selected ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.brand
    }

    private var appsLaneDetail: String {
        BlocksLaneHonestyPlanner.appsDetail(appsLane)
    }
    #endif

    private var shouldShowBlocksSyncCard: Bool {
        guard premiumManager.isPremium else { return false }
        if !supabaseManager.isAuthenticated { return true }
        if syncCoordinator.syncStatus == .error || websiteSyncManager.hasWebsiteSyncFailure { return true }
        if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return true }
        if deviceRegistry.hasRecentWebsitePolicyMismatch || deviceRegistry.hasRecentWebsitePolicyUnknown { return true }
        if websiteSyncManager.isConnected && !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady { return true }
        return false
    }

    private var syncCard: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ReFocusLinkMark(size: 30, tone: syncMarkTone)

            VStack(alignment: .leading, spacing: 3) {
                Text(syncTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(syncSubtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let syncRepairStatusText {
                    Text(syncRepairStatusText)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.warning)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            syncAction
        }
        .padding(.vertical, DesignSystem.Spacing.md)
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.xl)
    }

    private var scrollBottomPadding: CGFloat {
        #if os(iOS)
        220
        #else
        DesignSystem.Spacing.xxxl
        #endif
    }

    private var tabBarClearanceInset: CGFloat {
        #if os(iOS)
        return 112
        #else
        return 0
        #endif
    }

    @ViewBuilder
    private var syncAction: some View {
        if !premiumManager.isPremium {
            Button {
                showingPaywall = true
            } label: {
                Text("See plan")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.vertical, DesignSystem.Spacing.xs)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.brand)
                    }
            }
            .buttonStyle(.plain)
        } else if !supabaseManager.isAuthenticated {
            Button {
                showingSyncSignIn = true
            } label: {
                    Text("Sign in")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.vertical, DesignSystem.Spacing.xs)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.brand)
                    }
            }
            .buttonStyle(.plain)
        } else if !websiteSyncManager.isConnected || deviceRegistry.hasRecentWebsitePolicyMismatch || websitePolicyProofNeedsRefresh {
            Button {
                Task {
                    await retryWebsiteSync()
                }
            } label: {
                if isSyncRetrying {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text(deviceRegistry.hasRecentWebsitePolicyMismatch ? "Update" : "Retry")
                        .font(DesignSystem.Typography.buttonSmall)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(isSyncRetrying)
        } else if !deviceRegistry.hasRecentlySeenOtherDevice {
            Button {
                openConnectedDevicesSetup()
            } label: {
                Text(deviceRegistry.hasOtherDevices ? "Open again" : "Open")
                    .font(DesignSystem.Typography.buttonSmall)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private func protectionLane<Icon: View>(
        title: String,
        detail: String,
        status: String,
        statusColor: Color,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            icon()
                .frame(width: 50, height: 36, alignment: .leading)

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text(status)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(statusColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.vertical, DesignSystem.Spacing.md)
        .padding(.horizontal, DesignSystem.Spacing.lg)
    }

    private var websiteLaneIcon: some View {
        ReFocusTargetMark(kind: .websites, size: 34, tint: DesignSystem.Colors.brand)
    }

    #if os(iOS)
    @ViewBuilder
    private var appsLaneIcon: some View {
        if blockEnforcementManager.localAppSelection.hasSelections {
            ReFocusScreenTimeTargetIcon(
                selection: blockEnforcementManager.localAppSelection.selection,
                size: 34,
                tint: DesignSystem.Colors.brand
            )
        } else {
            ReFocusTargetMark(kind: .apps, size: 34, tint: DesignSystem.Colors.brand)
        }
    }
    #endif

    private var pairDomains: [String] {
        Array(websiteSyncManager.domains)
    }

    private var syncTitle: String {
        BlockerIdentityHonestyPlanner.livePairTitle(
            claimedTitle: claimedSyncTitle,
            domains: pairDomains
        )
    }

    private var claimedSyncTitle: String {
        if !premiumManager.isPremium { return "Mac and iPhone" }
        if syncCoordinator.syncStatus == .error { return "Sites need a look" }
        if websitePolicyProofIsReady { return "Mac and iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update Mac and iPhone" }
        if !supabaseManager.isAuthenticated { return "Mac and iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return openPairedDeviceTitle }
        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices { return openPairedDeviceTitle }
        if websiteSyncManager.isConnected { return openPairedDeviceTitle }
        if supabaseManager.isAuthenticated { return "Mac and iPhone" }
        if premiumManager.isPremium { return "Mac and iPhone" }
        return "Mac and iPhone"
    }

    private var syncSubtitle: String {
        BlockerIdentityHonestyPlanner.livePairDetail(
            claimedDetail: claimedSyncSubtitle,
            domains: pairDomains
        )
    }

    private var claimedSyncSubtitle: String {
        if !premiumManager.isPremium {
            return "Saved sites on Mac and iPhone. Apps stay on each device."
        }

        if syncCoordinator.syncStatus == .error {
            return "Tap Retry."
        }

        if websitePolicyProofIsReady {
            return "Saved sites on Mac and iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Refresh saved sites."
        }

        if !supabaseManager.isAuthenticated {
            if !BlockerIdentityHonestyPlanner.mayClaimOtherDevice(domains: pairDomains) {
                return "Use the same account."
            }
            return "Use the same account on Mac and iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open \(pairedDeviceName)."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice {
            return "Saved sites on Mac and iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices {
            if let lastSeen = pairedDeviceLastSeenText {
                return "Last opened \(lastSeen). Open it again."
            }
            return "Open ReFocus on \(pairedDeviceName)."
        }

        if websiteSyncManager.isConnected && deviceRegistry.currentDeviceIsRegistered {
            return "Open \(pairedDeviceName)."
        }

        if websiteSyncManager.isConnected {
            return "Open \(pairedDeviceName)."
        }

        if supabaseManager.isAuthenticated {
            return "Tap Sync."
        }

        if premiumManager.isPremium {
            return "Sign in once on Mac and iPhone."
        }

        return "Saved sites on Mac and iPhone."
    }

    private var syncMarkTone: ReFocusLinkMark.Tone {
        if syncCoordinator.syncStatus == .error { return .warning }
        if websitePolicyProofIsReady { return .synced }
        return .idle
    }

    private var sitesLane: BlocksLaneHonestyPlanner.SitesLane {
        BlocksLaneHonestyPlanner.sites(
            hasSites: !websiteSyncManager.blockedWebsites.isEmpty,
            safariEnabled: {
                #if os(iOS)
                return SafariContentBlockerManager.shared.isEnabled
                #else
                return true
                #endif
            }(),
            isSimulator: {
                #if targetEnvironment(simulator)
                return true
                #else
                return false
                #endif
            }(),
            isMac: {
                #if os(macOS)
                return true
                #else
                return false
                #endif
            }(),
            macFilterEnabled: {
                #if os(macOS)
                return NetworkExtensionManager.shared.isEnabled
                #else
                return true
                #endif
            }(),
            macNeedsSignedBuild: {
                #if os(macOS)
                return NetworkExtensionManager.shared.activationFailureNeedsSignedBuild
                #else
                return false
                #endif
            }()
        )
    }

    private var websiteLaneDetail: String {
        BlocksLaneHonestyPlanner.sitesDetail(sitesLane)
    }

    private var websiteLaneStatus: String {
        BlocksLaneHonestyPlanner.sitesStatus(sitesLane)
    }

    private var websiteLaneStatusColor: Color {
        if websiteSyncManager.blockedWebsites.isEmpty {
            return DesignSystem.Colors.brand
        }

        if websitePolicyProofIsReady {
            return DesignSystem.Colors.brand
        }

        if premiumManager.isPremium && websiteSyncManager.isConnected {
            return DesignSystem.Colors.accentMuted
        }

        return DesignSystem.Colors.brand
    }

    private var websitePolicyProofIsReady: Bool {
        premiumManager.isPremium &&
            websiteSyncManager.isConnected &&
            !websiteSyncManager.blockedWebsites.isEmpty &&
            deviceRegistry.hasRecentWebsitePolicyMatch &&
            !deviceRegistry.hasRecentWebsitePolicyMismatch
    }

    private var websitePolicyProofNeedsRefresh: Bool {
        websiteSyncManager.isConnected && !websitePolicyProofIsReady && (deviceRegistry.hasRecentWebsitePolicyUnknown || deviceRegistry.hasRecentlySeenOtherDevice)
    }

    private var syncRepairStatusText: String? {
        if let syncRetryError {
            return syncRetryError
        }

        if let lastPolicyReconciledAt = websiteSyncManager.lastPolicyReconciledAt {
            return "Refresh sent \(relativeDeviceDate(lastPolicyReconciledAt)). Open ReFocus on \(pairedDeviceName)."
        }

        if let latestWebsiteSyncReceipt {
            return latestWebsiteSyncReceipt.matchedPairedPolicy
                ? "Websites checked \(relativeDeviceDate(latestWebsiteSyncReceipt.checkedAt))."
                : "Websites checked. Open ReFocus on \(pairedDeviceName)."
        }

        return nil
    }

    private var latestWebsiteSyncReceipt: WebsiteSyncReceiptRecord? {
        websiteSyncManager.websiteSyncReceiptHistory.first
    }

    private func retryWebsiteSync() async {
        guard supabaseManager.isAuthenticated else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        let receiptAction = deviceRegistry.hasRecentWebsitePolicyMismatch ? "Update" : "Retry"
        isSyncRetrying = true
        syncRetryError = nil
        defer { isSyncRetrying = false }

        do {
            if deviceRegistry.hasRecentWebsitePolicyMismatch {
                try await websiteSyncManager.reconcileWebsitePolicyMismatch()
            } else {
                try await syncCoordinator.bootstrapDeviceSync()
                try await websiteSyncManager.retryPendingWebsiteMutations()
            }
            await deviceRegistry.updateCurrentDeviceWebsitePolicy(domains: websiteSyncManager.domains)
            try await deviceRegistry.fetchDevices()
            recordWebsiteSyncReceipt(action: receiptAction)
            syncRetryError = nil
        } catch {
            syncRetryError = error.localizedDescription
        }
    }

    private func recordWebsiteSyncReceipt(action: String) {
        websiteSyncManager.recordWebsiteSyncReceipt(
            action: action,
            statusTitle: syncTitle,
            statusDetail: syncSubtitle,
            currentDeviceRegistered: deviceRegistry.currentDeviceIsRegistered,
            recentPairedDevice: deviceRegistry.hasRecentlySeenOtherDevice,
            matchedPairedPolicy: deviceRegistry.hasRecentWebsitePolicyMatch
        )
    }

    private func openConnectedDevicesSetup() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "settings",
                ReFocusDeepLinkKey.screen: "connected-devices"
            ]
        )
    }

    private var openPairedDeviceTitle: String {
        "Open \(pairedDeviceName)"
    }

    private var pairedDeviceName: String {
        #if os(iOS)
        return "Mac"
        #elseif os(macOS)
        return "iPhone"
        #else
        return "device"
        #endif
    }

    private var pairedDeviceLastSeenText: String? {
        guard let lastSeenAt = deviceRegistry.mostRecentOtherDevice?.lastSeenAt else { return nil }
        return relativeDeviceDate(lastSeenAt)
    }

    private func relativeDeviceDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - iOS App Selection

#if os(iOS)
struct AppSelectionView: View {
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager

    @State private var showingPicker = false
    @State private var pickerSelection = BlockEnforcementManager.shared.localAppSelection.selection
    @State private var isRequestingAuth = false
    @State private var lastPickerAuthFailed = false
    @State private var confirmedEmptyAppSelection = false
    @State private var lastReadableTokenLabels: [String] = []

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                    appsCommandHeader
                    appsListEditor
                }
                .padding(DesignSystem.Spacing.lg)
                .padding(.bottom, 180)
                .refocusReadablePage(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
            }
            .safeAreaInset(edge: .bottom) {
                Color.clear
                    .frame(height: 96)
                    .allowsHitTesting(false)
            }
        }
        .navigationTitle("Apps")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .familyActivityPicker(
            isPresented: $showingPicker,
            selection: $pickerSelection
        )
        .onChange(of: pickerSelection) { _, newValue in
            confirmedEmptyAppSelection = newValue.applicationTokens.isEmpty
                && newValue.categoryTokens.isEmpty
                && newValue.webDomainTokens.isEmpty
            persistAppSelection(newValue)
        }
        .screenTimeTokenIdentityCommitGate(
            selection: pickerSelection,
            pickerIsPresented: showingPicker,
            mode: .persistGlobalHosts,
            savedHosts: websiteSyncManager.domains,
            persistedThisContextEmpty: !blockEnforcementManager.localAppSelection.hasSelections,
            onTitles: { lastReadableTokenLabels = $0 }
        )
        .onAppear {
            pickerSelection = blockEnforcementManager.localAppSelection.selection
            blockEnforcementManager.checkScreenTimeAuthorization()
        }
    }

    private var appsCommandHeader: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Apps")
                .font(DesignSystem.Typography.timerSmall)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)

            Text(appsCommandSubtitle)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, DesignSystem.Spacing.sm)
        .accessibilityElement(children: .combine)
    }

    private var appsCommandSubtitle: String {
        AppsSurfaceHonestyCopyPolicy.idleSubtitle(
            authorized: blockEnforcementManager.isScreenTimeAuthorized,
            hasSelection: blockEnforcementManager.localAppSelection.hasSelections,
            tokenLabels: lastReadableTokenLabels
        )
    }

    private var appsListEditor: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            appsSetupCard

            BlockerIdentityCatalogSection(
                savedDomains: websiteSyncManager.domains
            ) { identity, selected in
                Task {
                    await BlockerIdentityCatalogActions.apply(
                        identity,
                        selected: selected,
                        websites: websiteSyncManager
                    )
                }
            }

            if blockEnforcementManager.isScreenTimeAuthorized &&
                blockEnforcementManager.localAppSelection.hasSelections {
                AppSelectionRemovalRail(
                    selection: blockEnforcementManager.localAppSelection.selection,
                    accentColor: DesignSystem.Colors.brand,
                    onClearAll: clearAppSelection,
                    onRemoveApplication: removeApplicationToken,
                    onRemoveCategory: removeCategoryToken,
                    onRemoveWebDomain: removeWebDomainToken
                )
            }
        }
    }

    private var appsSetupCard: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            appsSetupLeadingIcon

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text("iPhone apps")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(appsListSubtitle)
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.sm)

            appsInlineAction
        }
        .padding(.vertical, DesignSystem.Spacing.sm)
    }

    @ViewBuilder
    private var appsSetupLeadingIcon: some View {
        if blockEnforcementManager.localAppSelection.hasSelections {
            ReFocusScreenTimeTargetIcon(
                selection: blockEnforcementManager.localAppSelection.selection,
                size: 44,
                tint: DesignSystem.Colors.brand
            )
        }
    }

    private var appsListSubtitle: String {
        AppsSurfaceHonestyCopyPolicy.listSubtitle(
            authorized: blockEnforcementManager.isScreenTimeAuthorized,
            tokenCount: blockEnforcementManager.localAppSelection.totalCount,
            confirmedEmpty: confirmedEmptyAppSelection,
            lastAuthFailed: lastPickerAuthFailed
        )
    }

    private var appsInlineAction: some View {
        Button {
            openAppPickerOrPermission()
        } label: {
            HStack(spacing: DesignSystem.Spacing.xs) {
                if isRequestingAuth {
                    ProgressView()
                        .controlSize(.small)
                        .tint(DesignSystem.Colors.background)
                }

                Text(appsInlineActionTitle)
                    .font(DesignSystem.Typography.buttonSmall)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(DesignSystem.Colors.background)
            .frame(minWidth: 92, maxWidth: 116)
            .frame(height: 44)
            .background {
                Capsule(style: .continuous)
                    .fill(DesignSystem.Colors.brand)
            }
        }
        .buttonStyle(.plain)
        .disabled(isRequestingAuth)
        .accessibilityLabel(appsInlineActionAccessibilityLabel)
    }

    private var appsInlineActionTitle: String {
        if blockEnforcementManager.screenTimeAuthorizationState == .denied {
            return "Settings"
        }
        if !blockEnforcementManager.isScreenTimeAuthorized {
            return "Choose"
        }

        return blockEnforcementManager.localAppSelection.hasSelections ? "Change" : "Choose"
    }

    private var appsInlineActionAccessibilityLabel: String {
        if !blockEnforcementManager.isScreenTimeAuthorized {
            return "Choose iPhone apps to block during Focus."
        }

        return blockEnforcementManager.localAppSelection.hasSelections ? "Change blockers. Deselect below." : "Choose apps to block during Focus."
    }

    private func openAppPickerOrPermission() {
        if blockEnforcementManager.isScreenTimeAuthorized {
            pickerSelection = blockEnforcementManager.localAppSelection.selection
            showingPicker = true
        } else if ScreenTimePickerPresentationPolicy.decision(
            for: blockEnforcementManager.screenTimeAuthorizationState
        ) == .showDeniedRepair {
            lastPickerAuthFailed = true
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        } else {
            requestAuthorization()
        }
    }

    private func requestAuthorization() {
        isRequestingAuth = true
        Task { @MainActor in
            do {
                try await blockEnforcementManager.requestScreenTimeAuthorization()
                if blockEnforcementManager.isScreenTimeAuthorized {
                    lastPickerAuthFailed = false
                    pickerSelection = blockEnforcementManager.localAppSelection.selection
                    showingPicker = true
                } else {
                    lastPickerAuthFailed = true
                }
            } catch {
                lastPickerAuthFailed = true
            }
            isRequestingAuth = false
        }
    }

    private func clearAppSelection() {
        persistAppSelection(FamilyActivitySelection())
    }

    private func removeApplicationToken(_ token: ApplicationToken) {
        var selection = blockEnforcementManager.localAppSelection.selection
        selection.applicationTokens.remove(token)
        persistAppSelection(selection)
    }

    private func removeCategoryToken(_ token: ActivityCategoryToken) {
        var selection = blockEnforcementManager.localAppSelection.selection
        selection.categoryTokens.remove(token)
        persistAppSelection(selection)
    }

    private func removeWebDomainToken(_ token: WebDomainToken) {
        var selection = blockEnforcementManager.localAppSelection.selection
        selection.webDomainTokens.remove(token)
        persistAppSelection(selection)
    }

    private func persistAppSelection(_ selection: FamilyActivitySelection) {
        pickerSelection = selection
        guard blockEnforcementManager.screenTimeAuthorizationState == .approved else {
            return
        }
        blockEnforcementManager.updateAppSelection(LocalAppSelection(selection: selection, lastModified: Date()))
    }
}
#endif

#Preview {
    NavigationStack {
        BlocksOverviewView()
    }
    .environmentObject(WebsiteSyncManager.shared)
    .environmentObject(SupabaseManager.shared)
    .environmentObject(BlockEnforcementManager.shared)
}
