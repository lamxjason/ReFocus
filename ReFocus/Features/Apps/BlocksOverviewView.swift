import SwiftUI

#if os(iOS)
import FamilyControls
import ManagedSettings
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
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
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
                            .fill(DesignSystem.Colors.borderSubtle)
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
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous))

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
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(protectionHeaderTitle)
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(protectionHeaderSubtitle)
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                }

                Spacer(minLength: DesignSystem.Spacing.md)
            }

        }
        .padding(.vertical, 8)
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
        if blockEnforcementManager.isEnforcing {
            return "Blocking"
        }

        return "Blocks"
    }

    private var protectionHeaderSubtitle: String {
        if blockEnforcementManager.isEnforcing {
            return "Focus is on."
        }

        if hasProtectionTargets {
            return "Saved for Focus."
        }

        return "Choose what Focus blocks."
    }

    #if os(iOS)
    private var appsLaneStatus: String {
        localProtectionTargetCount == 0 ? "Choose" : "Selected"
    }

    private var appsLaneStatusColor: Color {
        localProtectionTargetCount == 0 ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.brand
    }

    private var appsLaneDetail: String {
        if localProtectionTargetCount == 0 {
            return "Choose apps for Focus."
        }

        return "Saved on iPhone."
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
        .padding(.vertical, 11)
        .padding(.horizontal, DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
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
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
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
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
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
        HStack(spacing: DesignSystem.Spacing.sm) {
            icon()
                .frame(width: 50, height: 36, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(statusColor)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.vertical, 13)
        .padding(.horizontal, DesignSystem.Spacing.md)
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

    private var syncIcon: String {
        if !premiumManager.isPremium { return ReFocusIconography.Premium.deviceSync }
        if syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if websitePolicyProofIsReady { return ReFocusIconography.Website.platformPrepared }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.deviceSync }
        if websiteSyncManager.isConnected { return ReFocusIconography.Website.syncMatched }
        if supabaseManager.isAuthenticated { return ReFocusIconography.Website.syncResolving }
        return ReFocusIconography.Premium.deviceSync
    }

    private var syncTitle: String {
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

    private var syncColor: Color {
        if !premiumManager.isPremium { return DesignSystem.Colors.brand }
        if syncCoordinator.syncStatus == .error { return DesignSystem.Colors.warning }
        if websitePolicyProofIsReady { return DesignSystem.Colors.success }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return DesignSystem.Colors.warning }
        if websiteSyncManager.isConnected { return DesignSystem.Colors.warning }
        if supabaseManager.isAuthenticated { return DesignSystem.Colors.warning }
        return DesignSystem.Colors.textTertiary
    }

    private var syncMarkTone: ReFocusLinkMark.Tone {
        if syncCoordinator.syncStatus == .error { return .warning }
        if websitePolicyProofIsReady { return .synced }
        return .idle
    }

    private var websiteLaneDetail: String {
        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites for Focus."
        }

        if !premiumManager.isPremium {
            return "Yearly plan for Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in for Mac and iPhone."
        }

        if websitePolicyProofIsReady {
            return "Saved on Mac and iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Refresh saved sites."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open \(pairedDeviceName)."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice {
            return "Saved on Mac and iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices {
            if let lastSeen = pairedDeviceLastSeenText {
                return "Last opened \(lastSeen). Open it again."
            }
            return "Open \(pairedDeviceName)."
        }

        if websiteSyncManager.isConnected && deviceRegistry.currentDeviceIsRegistered {
            return "Open \(pairedDeviceName)."
        }

        if supabaseManager.isAuthenticated {
            return "Refresh saved sites."
        }

        return "Saved here."
    }

    private var websiteLaneStatus: String {
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add" }
        if !premiumManager.isPremium { return "Plan" }
        if websitePolicyProofIsReady { return "Mac and iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return "Refresh" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return "Mac and iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices { return "Open" }
        return "Saved"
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

// MARK: - Block Card

struct BlockCard: View {
    let icon: String
    let title: String
    let count: Int
    var subtitle: String? = nil
    var isSynced: Bool = false

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            // Icon
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 44, height: 44)
                .background {
                    Circle()
                        .fill(DesignSystem.Colors.accentSoft)
                }

            // Text
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(count == 1 ? "1 selected" : "\(count) selected")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                    if let subtitle {
                        Text("•")
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                        Text(subtitle)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }

                    if isSynced {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 10))
                            .foregroundStyle(DesignSystem.Colors.success)
                    }
                }
            }

            Spacer()

            // Chevron
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }
}

// MARK: - iOS App Selection

#if os(iOS)
struct AppSelectionView: View {
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager

    @State private var showingPicker = false
    @State private var pickerSelection = FamilyActivitySelection()
    @State private var isRequestingAuth = false

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    appsListEditor
                }
                .padding(DesignSystem.Spacing.lg)
                .padding(.bottom, 180)
                .refocusReadablePage(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
            }
        }
        .navigationTitle("Apps")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        .familyActivityPicker(
            isPresented: $showingPicker,
            selection: $pickerSelection
        )
        .onChange(of: pickerSelection) { _, newValue in
            persistAppSelection(newValue)
        }
        .onAppear {
            blockEnforcementManager.checkScreenTimeAuthorization()
        }
    }

    private var appsListEditor: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            appsSetupCard

            if blockEnforcementManager.isScreenTimeAuthorized &&
                blockEnforcementManager.localAppSelection.hasSelections {
                AppSelectionRemovalRail(
                    selection: blockEnforcementManager.localAppSelection.selection,
                    accentColor: DesignSystem.Colors.accentMuted,
                    onClearAll: clearAppSelection,
                    onRemoveApplication: removeApplicationToken,
                    onRemoveCategory: removeCategoryToken,
                    onRemoveWebDomain: removeWebDomainToken
                )
            }
        }
    }

    private var appsSetupCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                appsSetupLeadingIcon

                VStack(alignment: .leading, spacing: 4) {
                    Text("iPhone apps")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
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

        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    @ViewBuilder
    private var appsSetupLeadingIcon: some View {
        if blockEnforcementManager.localAppSelection.hasSelections {
            ReFocusScreenTimeTargetIcon(
                selection: blockEnforcementManager.localAppSelection.selection,
                size: 44,
                tint: DesignSystem.Colors.accentMuted
            )
        }
    }

    private var appsListSubtitle: String {
        if !blockEnforcementManager.isScreenTimeAuthorized {
            return "Blocked during Focus."
        }

        if blockEnforcementManager.localAppSelection.hasSelections {
            return "\(blockEnforcementManager.localAppSelection.totalCount) selected"
        }

        return "Blocked during Focus."
    }

    private var appsInlineAction: some View {
        Button {
            openAppPickerOrPermission()
        } label: {
            HStack(spacing: DesignSystem.Spacing.xs) {
                if isRequestingAuth {
                    ProgressView()
                        .controlSize(.small)
                        .tint(DesignSystem.Colors.backgroundElevated)
                }

                Text(appsInlineActionTitle)
                    .font(DesignSystem.Typography.buttonSmall)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(DesignSystem.Colors.backgroundElevated)
            .frame(minWidth: 92, maxWidth: 116)
            .frame(height: 44)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.accent)
            }
        }
        .buttonStyle(.plain)
        .disabled(isRequestingAuth)
        .accessibilityLabel(appsInlineActionAccessibilityLabel)
    }

    private var appsInlineActionTitle: String {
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
                    pickerSelection = blockEnforcementManager.localAppSelection.selection
                    showingPicker = true
                }
            } catch {
                // Authorization denied or failed - user can try again
                print("Screen Time authorization failed: \(error)")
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
        blockEnforcementManager.updateAppSelection(LocalAppSelection(selection: selection, lastModified: Date()))
    }
}

struct StatPill: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.xxs) {
            Text("\(value)")
                .font(DesignSystem.Typography.headline)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .fill(DesignSystem.Colors.backgroundCard)
        }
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
