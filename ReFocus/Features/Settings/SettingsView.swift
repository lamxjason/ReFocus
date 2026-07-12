import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

private enum DiagnosticsRecoveryAction {
    case upgrade
    case signIn
    case registerDevice
    case retrySync
    case retryPolicySync
    case reconcilePolicy
    case addWebsite
    case refreshPolicy
    case authorizeScreenTime
    case openSystemSettings
    case grantAccessibility
    case refreshNetworkFilter
}

private struct DiagnosticsRecoveryStep: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String
    let buttonTitle: String
    let color: Color
    let action: DiagnosticsRecoveryAction
}

private struct SyncHistoryEvent: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String
    let status: String
    let color: Color
    let occurredAt: Date?
    let isAttentionState: Bool
}

struct SettingsView: View {
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var modeSyncManager = FocusModeSyncManager.shared
    @StateObject private var scheduleSyncManager = ScheduleSyncManager.shared
    @StateObject private var scheduleManager = ScheduleManager.shared
    @StateObject private var userSettingsSyncManager = UserSettingsSyncManager.shared
    @StateObject private var userStatsSyncManager = UserStatsSyncManager.shared
    @StateObject private var focusSessionSyncManager = FocusSessionSyncManager.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var hardModeManager = HardModeManager.shared
    @StateObject private var regretManager = RegretPreventionManager.shared
    @StateObject private var localPreferences = LocalPreferencesManager.shared
    @StateObject private var notificationManager = NotificationManager.shared
    #if os(iOS)
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    @StateObject private var systemFocusManager = SystemFocusManager.shared
    #endif
    #if os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    #endif

    @State private var showingPaywall = false
    @State private var showingHardModeSettings = false
    @State private var showingRegretPreventionSettings = false
    @State private var showingCustomRegretEditorOnOpen = false
    @State private var showingSyncSignIn = false
    @State private var showingProtectionDiagnostics = false
    @State private var isReadinessSyncing = false
    @State private var devicePendingRemoval: DeviceInfo?
    @State private var diagnosticsLastCheckedAt: Date?
    @State private var diagnosticsReportCopiedAt: Date?
    @State private var runtimeProofChecklistCopiedAt: Date?
    @State private var runtimeProofTestStartedAt: Date?
    @State private var runtimeProofAttemptedAt: Date?
    @State private var runtimeProofAttemptStatus = "Not run"
    @State private var runtimeProofAttemptDetail = "No blocking check recorded yet."
    @State private var runtimeProofAttemptRoutedToFocus = false
    @State private var runtimeProofAttemptCopiedAt: Date?
    @State private var dataPrivacyExportCopiedAt: Date?
    @State private var localProtectionDataResetAt: Date?
    @State private var localProtectionResetSummary: String?
    @State private var supportIdentifierCopiedAt: Date?
    @State private var supportReportIncludesDeviceIdentifiers = false
    @State private var syncHealthReportCopiedAt: Date?
    @State private var macSignedBuildFixCopiedAt: Date?
    @State private var isRefreshingSubscriptionAccess = false
    @State private var lastSubscriptionAccessRefreshAt: Date?
    @State private var billingAccessReportCopiedAt: Date?
    @State private var billingSupportDetailsExpanded = false
    @State private var premiumProtectionDetailsExpanded = false
    @State private var showingLocalProtectionResetConfirmation = false
    @State private var showingDeleteAccountConfirmation = false
    @State private var isDeletingAccount = false
    @State private var accountDeletionError: String?
    @State private var showingConnectedDevicesRoutePanel = false
    @State private var connectedDeviceDetailsExpanded = false
    @State private var syncHealthDetailsExpanded = false
    @State private var connectedDevicePairingProofCopiedAt: Date?
    @State private var dataPrivacyDetailsExpanded = false

    // Consistent accent color throughout settings
    private let accent = DesignSystem.Colors.accent
    private let supportEmailAddress = "support@refocus.app"
    private static let runtimeProofAttemptedAtKey = "runtimeProofAttemptedAt"
    private static let runtimeProofAttemptStatusKey = "runtimeProofAttemptStatus"
    private static let runtimeProofAttemptDetailKey = "runtimeProofAttemptDetail"
    private static let runtimeProofAttemptRoutedKey = "runtimeProofAttemptRoutedToFocus"

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.xl) {
                    if shouldPrioritizeConnectedDevicesRoutePanel {
                        connectedDevicesPanel
                            .padding(.top, DesignSystem.Spacing.md)
                    } else if shouldPrioritizePremiumRoutePanel {
                        premiumAccountRouteSection
                            .padding(.top, DesignSystem.Spacing.md)
                    } else {
                        settingsEssentialsSection
                            .padding(.top, DesignSystem.Spacing.md)
                    }

                    if !shouldPrioritizeConnectedDevicesRoutePanel && !shouldPrioritizePremiumRoutePanel {
                        // Accountability Section
                        socialSection

                        // Account and sync support
                        accountSection

                        #if os(iOS)
                        // System Focus Integration
                        focusSyncSection

                        // Blocking Settings (iOS)
                        blockingSection
                        #endif

                        #if os(macOS)
                        // Network Extension (macOS)
                        networkExtensionSection
                        #endif

                        // Advanced focus tools
                        featuresSection

                        // About
                        aboutSection
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.bottom, scrollBottomPadding)
                .refocusReadablePage(maxWidth: settingsReadableMaxWidth)
            }
            .safeAreaInset(edge: .bottom) {
                Color.clear
                    .frame(height: tabBarClearanceInset)
                    .allowsHitTesting(false)
            }
        }
        .navigationTitle(shouldPrioritizeConnectedDevicesRoutePanel ? "Saved sites" : (shouldPrioritizePremiumRoutePanel ? "Plan" : "Settings"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
        .sheet(isPresented: $showingHardModeSettings) {
            HardModeSettingsView()
        }
        .sheet(isPresented: $showingRegretPreventionSettings, onDismiss: {
            showingCustomRegretEditorOnOpen = false
        }) {
            RegretWindowsSettingsView(initiallyShowingCustomEditor: showingCustomRegretEditorOnOpen)
        }
        .sheet(isPresented: $showingProtectionDiagnostics) {
            protectionDiagnosticsSheet
                #if os(iOS)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                #endif
                #if os(macOS)
                .frame(minWidth: 560, minHeight: 680)
                #endif
        }
        .confirmationDialog(
            deviceRemovalTitle,
            isPresented: deviceRemovalConfirmationBinding,
            titleVisibility: .visible
        ) {
            if let device = devicePendingRemoval {
                Button("Remove", role: .destructive) {
                    Task {
                        await removeConnectedDevice(device)
                    }
                }
            }

            Button("Cancel", role: .cancel) {
                devicePendingRemoval = nil
            }
        } message: {
            Text(deviceRemovalMessage)
        }
        .confirmationDialog(
            "Reset local protection picks?",
            isPresented: $showingLocalProtectionResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset Local Picks", role: .destructive) {
                resetLocalProtectionData()
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This does not delete synced website domains, routines, schedules, activity history, or your ReFocus account.")
        }
        .confirmationDialog(
            "Delete ReFocus account?",
            isPresented: $showingDeleteAccountConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Account", role: .destructive) {
                Task {
                    await deleteCurrentAccount()
                }
            }

            Button("Cancel", role: .cancel) {}
        } message: {
                    Text("This deletes your ReFocus account data. Your App Store subscription is managed separately by Apple.")
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
        .onAppear {
            loadRuntimeProofAttemptReceipt()
        }
        .task(id: supabaseManager.isAuthenticated) {
            await refreshDeviceRegistryForSettings()
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen {
        case "hardmode", "hard-mode", "strict", "strict-mode":
            showingHardModeSettings = true
        case "regret", "regret-prevention", "regret-windows":
            showingRegretPreventionSettings = true
        case "custom-regret-window", "regret-window-editor", "custom-window":
            showingCustomRegretEditorOnOpen = true
            showingRegretPreventionSettings = true
        case "paywall", "upgrade":
            showingPaywall = true
        case "sync", "signin", "sign-in":
            openPaidSyncSignIn()
        case "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check":
            showingProtectionDiagnostics = true
        case "connected-devices", "device-management", "settings-connected-devices", "pair-device", "pair-devices":
            showingConnectedDevicesRoutePanel = true
            Task {
                await refreshDeviceRegistryForSettings()
            }
        default:
            break
        }
    }

    private func openPaidSyncSignIn() {
        if premiumManager.isPremium {
            showingSyncSignIn = true
        } else {
            showingPaywall = true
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

    private var settingsEssentialsSection: some View {
        settingsListGroup {
            settingsCommandHeader
            settingsListDivider
            premiumSubscriptionControlPanel
            settingsListDivider
            syncHealthDetailsSection
            settingsListDivider
            minimalModeSettingsRow
            settingsListDivider
            notificationsSettingsRow
        }
    }

    private var settingsCommandHeader: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            ReFocusLinkMark(size: 30, tone: setupNeedsAttention ? .warning : .idle)
                .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(settingsCommandTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(settingsCommandSubtitle)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .layoutPriority(1)

            Button {
                runSyncHealthPrimaryAction()
            } label: {
                Text(syncHealthPrimaryActionTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .frame(minWidth: 82, maxWidth: 132)
                    .background { Capsule(style: .continuous).fill(DesignSystem.Colors.accent) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(syncHealthPrimaryActionTitle)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 12)
    }

    private func settingsListGroup<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var settingsListDivider: some View {
        Divider()
            .overlay(DesignSystem.Colors.borderSubtle)
            .padding(.leading, 58)
    }

    private func settingsPlainRow<Content: View>(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> Content
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .regular))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(iconColor)
                .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                if let subtitle {
                    Text(subtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.sm)

            trailing()
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(subtitle != nil ? "\(title), \(subtitle!)" : title)
    }

    private var minimalModeSettingsRow: some View {
        settingsPlainRow(
            icon: localPreferences.isMinimalModeEnabled ? "leaf.fill" : "leaf",
            iconColor: DesignSystem.Colors.textSecondary,
            title: "Minimal mode",
            subtitle: localPreferences.isMinimalModeEnabled ? "Quiet by default" : "Progress details on"
        ) {
            Toggle("", isOn: $localPreferences.isMinimalModeEnabled)
                .tint(accent)
                .labelsHidden()
        }
    }

    private var notificationsSettingsRow: some View {
        settingsPlainRow(
            icon: "bell",
            iconColor: DesignSystem.Colors.textSecondary,
            title: "Notifications",
            subtitle: notificationManager.isAuthorized ? "Enabled" : "Focus reminders"
        ) {
            if notificationManager.isAuthorized {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppTheme.success)
            } else {
                Button("Enable") {
                    Task {
                        try? await notificationManager.requestAuthorization()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }

    private var settingsCommandTitle: String {
        if !premiumManager.isPremium { return "Saved sites" }
        if !supabaseManager.isAuthenticated { return "Saved sites" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return connectedDevicesKeepCurrentListTitle }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Saving sites" }
        if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }
        if !deviceRegistry.hasRecentlySeenOtherDevice { return "Open \(connectedDevicesOtherDeviceLabel)" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }
        if !websitePolicyProofIsReady { return "Check saved sites" }
        return "Saved sites"
    }

    private var settingsCommandSubtitle: String {
        if !premiumManager.isPremium {
            return "Saved sites on Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once. Saved sites on Mac and iPhone."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return connectedDevicesUpdateOtherDeviceDetail
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            return "Saving sites for Mac and iPhone."
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Save on \(connectedDevicesCurrentDeviceNoun)."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        if !websitePolicyProofIsReady {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        return "Saved sites on Mac and iPhone."
    }

    private func settingsStatusChip(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background { Capsule().fill(color.opacity(0.12)) }
        .overlay { Capsule().strokeBorder(color.opacity(0.20), lineWidth: 1) }
    }

    private var setupAccentColor: Color {
        DesignSystem.Colors.accentMuted
    }

    private var syncProofStrip: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            syncProofMetric(
                icon: ReFocusIconography.Website.policy,
                value: "\(websiteSyncManager.blockedWebsites.count)",
                label: "sites",
                color: websitePolicyColor
            )

            proofDivider

            syncProofMetric(
                icon: connectedDevicesIcon,
                value: "\(pairedDeviceProofCount)",
                label: "devices",
                color: connectedDevicesReadinessColor
            )

            proofDivider

            syncProofMetric(
                icon: syncProofRecencyIcon,
                value: latestSyncProofText,
                label: "saved",
                color: syncProofRecencyColor
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Saved sites: \(websiteSyncManager.blockedWebsites.count) sites, \(pairedDeviceProofCount) devices, saved \(latestSyncProofText)")
    }

    private var settingsSetupBoundaryRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            setupBoundaryItem(
                icon: ReFocusIconography.Website.policy,
                title: "Saved sites",
                detail: "Mac and iPhone"
            )

            setupBoundaryItem(
                icon: ReFocusIconography.Setup.localApps,
                title: "Apps",
                detail: "On each device"
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Saved sites work on Mac and iPhone. Apps stay on each device.")
    }

    private func setupBoundaryItem(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accentMuted)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(detail)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private func syncProofMetric(icon: String, value: String, label: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var proofDivider: some View {
        Rectangle()
            .fill(DesignSystem.Colors.border)
            .frame(width: 1, height: 26)
    }

    private var pairedDeviceProofCount: Int {
        deviceRegistry.recentOtherDevices.count
    }

    private var latestSuccessfulSyncAt: Date? {
        [
            websiteSyncManager.lastSyncedAt,
            deviceRegistry.lastRegisteredAt,
            modeSyncManager.lastSyncedAt,
            scheduleSyncManager.lastSyncedAt,
            userSettingsSyncManager.lastSyncedAt,
            userStatsSyncManager.lastSyncedAt,
            focusSessionSyncManager.lastSyncedAt
        ]
        .compactMap { $0 }
        .max()
    }

    private var latestSyncProofText: String {
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return "Retry"
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus == .connecting || isReadinessSyncing {
            return "Saving"
        }

        guard let latestSuccessfulSyncAt else { return "Start" }

        if Date().timeIntervalSince(latestSuccessfulSyncAt) < 5 {
            return "Now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: latestSuccessfulSyncAt, relativeTo: Date())
    }

    private var syncProofRecencyIcon: String {
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return ReFocusIconography.Website.syncMismatch
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus == .connecting || isReadinessSyncing {
            return ReFocusIconography.Website.syncPending
        }

        return latestSuccessfulSyncAt == nil ? "clock" : "clock.arrow.circlepath"
    }

    private var syncProofRecencyColor: Color {
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return DesignSystem.Colors.warning
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus == .connecting || isReadinessSyncing {
            return DesignSystem.Colors.accent
        }

        return latestSuccessfulSyncAt == nil ? setupAccentColor : DesignSystem.Colors.success
    }

    private func syncHealthReportActionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))

            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.74)
        }
        .foregroundStyle(DesignSystem.Colors.accent)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.accent.opacity(0.10))
        }
    }

    private var syncHealthReportCopiedText: String {
        guard let syncHealthReportCopiedAt else {
            return "Copy when needed"
        }

        return "Copied \(relativeDeviceDate(syncHealthReportCopiedAt))"
    }

    private var syncHealthDetailsSection: some View {
        DisclosureGroup(isExpanded: $syncHealthDetailsExpanded) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("Saved sites")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

                VStack(spacing: DesignSystem.Spacing.xs) {
                    syncHealthStatusRow(
                        icon: connectedDevicesIcon,
                        title: "Mac and iPhone",
                        detail: syncHealthDeviceDetail,
                        status: connectedDevicesReadinessStatus,
                        color: connectedDevicesReadinessColor
                    )

                    syncHealthStatusRow(
                        icon: websitePolicyIcon,
                        title: "Sites",
                        detail: syncHealthPolicyDetail,
                        status: syncHealthPolicyStatus,
                        color: syncHealthPolicyColor
                    )

                    syncHealthStatusRow(
                        icon: progressSyncIsHealthy ? "chart.line.uptrend.xyaxis.circle.fill" : "chart.line.uptrend.xyaxis.circle",
                        title: "Activity",
                        detail: syncHealthProgressDetail,
                        status: syncHealthProgressStatus,
                        color: syncHealthProgressColor
                    )
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    syncHealthMetricGrid

                    syncHistoryPanel

                    launchReadinessSection

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Text("Help")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textMuted)

                        Spacer(minLength: DesignSystem.Spacing.xs)

                        Text(syncHealthReportCopiedText)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(syncHealthReportCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .padding(.top, 2)

                    HStack(spacing: DesignSystem.Spacing.sm) {
                        Button {
                            showingProtectionDiagnostics = true
                        } label: {
                            syncHealthReportActionLabel("Check blocking", icon: ReFocusIconography.Premium.diagnostics)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open blocking help")

                        Button {
                            copySyncHealthReport()
                        } label: {
                            syncHealthReportActionLabel("Copy summary", icon: ReFocusIconography.Premium.receiptCopy)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Copy blocking summary")

                        ShareLink(item: syncHealthReport) {
                            syncHealthReportActionLabel("Share", icon: ReFocusIconography.Premium.receiptShare)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Share blocking summary")
                    }

                    Text("Saved sites work on Mac and iPhone. Apps stay on each device.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 2)
                }
            }
            .padding(.top, DesignSystem.Spacing.xs)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Devices")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Saved sites on Mac and iPhone.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(syncHealthDetailsExpanded ? "Hide" : "Open")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, 12)
        }
        .tint(DesignSystem.Colors.accentMuted)
    }

    private var syncHealthMetricGrid: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            syncHealthMetric(
                icon: ReFocusIconography.Website.policy,
                title: "Sites",
                value: "\(websiteSyncManager.blockedWebsites.count)",
                status: websitePolicyStatus,
                color: websitePolicyColor
            )

            syncHealthMetric(
                icon: "calendar",
                title: "Saved",
                value: "\(syncedPolicySurfaceCount)",
                status: syncHealthPolicyStatus,
                color: syncHealthPolicyColor
            )

            syncHealthMetric(
                icon: "chart.bar.xaxis",
                title: "Sessions",
                value: "\(syncedActivityProofCount)",
                status: syncHealthProgressStatus,
                color: syncHealthProgressColor
            )
        }
    }

    private func syncHealthMetric(icon: String, title: String, value: String, status: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(color)

                Text(title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }

            Text(value)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: 9)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private func syncHealthStatusRow(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 24, height: 24)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background {
                    Capsule()
                        .fill(color.opacity(0.12))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: 9)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private var syncHistoryPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Recent activity")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Spacer()

                Button {
                    Task {
                        await refreshSyncHealth()
                    }
                } label: {
                    Label("Check", systemImage: "arrow.clockwise")
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .buttonStyle(.plain)
                .foregroundStyle(DesignSystem.Colors.accent)
            }

            if syncHistoryEvents.isEmpty {
                syncHistoryEmptyState
            } else {
                VStack(spacing: 0) {
                    ForEach(syncHistoryEvents.prefix(5)) { event in
                        syncHistoryRow(event)
                    }
                }
                .background {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Recent activity")
    }

    private var syncHistoryEmptyState: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.warning)
                .frame(width: 24, height: 24)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(DesignSystem.Colors.warning.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text("No activity yet")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Yearly plan for saved sites on Mac and iPhone.")
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private func syncHistoryRow(_ event: SyncHistoryEvent) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            VStack(spacing: 4) {
                Image(systemName: event.icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(event.color)
                    .frame(width: 22, height: 22)
                    .background {
                        Circle()
                            .fill(event.color.opacity(0.12))
                    }

                Rectangle()
                    .fill(event.color.opacity(event.isAttentionState ? 0.28 : 0.14))
                    .frame(width: 1)
                    .frame(maxHeight: .infinity)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(event.detail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(event.status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(event.color)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 8)
    }

    private var syncHistoryEvents: [SyncHistoryEvent] {
        var events: [SyncHistoryEvent] = []

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            events.append(SyncHistoryEvent(
                id: "attention-sync-retry",
                icon: ReFocusIconography.Website.syncMismatch,
                title: "Retry",
                detail: "Open ReFocus on \(connectedDevicesOtherDeviceLabel).",
                status: "Retry",
                color: DesignSystem.Colors.warning,
                occurredAt: nil,
                isAttentionState: true
            ))
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus == .connecting || isReadinessSyncing {
            events.append(SyncHistoryEvent(
                id: "attention-syncing",
                icon: "icloud.and.arrow.up",
                title: "Saving changes",
                detail: policySyncIssueSummary,
                status: "Saving",
                color: DesignSystem.Colors.accent,
                occurredAt: nil,
                isAttentionState: true
            ))
        }

        if let matchedDevice = deviceRegistry.mostRecentWebsitePolicyMatchedDevice {
            events.append(SyncHistoryEvent(
                id: "policy-match-\(matchedDevice.deviceId)",
                icon: "checkmark.shield.fill",
                title: "Sites saved",
                detail: "\(matchedDevice.deviceName) checked the saved sites.",
                status: relativeSyncHistoryTime(matchedDevice.websitePolicyUpdatedAt ?? matchedDevice.lastSeenAt),
                color: DesignSystem.Colors.success,
                occurredAt: matchedDevice.websitePolicyUpdatedAt ?? matchedDevice.lastSeenAt,
                isAttentionState: false
            ))
        } else if deviceRegistry.hasRecentWebsitePolicyMismatch {
            events.append(SyncHistoryEvent(
                id: "attention-policy-mismatch",
                icon: ReFocusIconography.Website.syncResolving,
                title: connectedDevicesKeepCurrentListTitle,
                detail: connectedDevicesKeepCurrentListDetail,
                status: "Update",
                color: DesignSystem.Colors.warning,
                occurredAt: deviceRegistry.mostRecentOtherDevice?.lastSeenAt,
                isAttentionState: true
            ))
        }

        if let device = deviceRegistry.mostRecentOtherDevice {
            events.append(SyncHistoryEvent(
                id: "device-seen-\(device.deviceId)",
                icon: device.platform == .macos ? "laptopcomputer" : "iphone",
                title: "\(connectedDevicesOtherDeviceLabel) seen",
                detail: "\(device.deviceName) checked in as \(device.platform == .macos ? "Mac" : "iPhone").",
                status: relativeSyncHistoryTime(device.lastSeenAt),
                color: deviceRegistry.isRecentlySeen(device) ? DesignSystem.Colors.success : DesignSystem.Colors.warning,
                occurredAt: device.lastSeenAt,
                isAttentionState: !deviceRegistry.isRecentlySeen(device)
            ))
        }

        if let websiteSyncedAt = websiteSyncManager.lastSyncedAt {
            events.append(SyncHistoryEvent(
                id: "website-policy",
                icon: ReFocusIconography.Website.policy,
                title: "Sites saved",
                detail: "\(websiteSyncManager.blockedWebsites.count) sites available on this account.",
                status: relativeSyncHistoryTime(websiteSyncedAt),
                color: websitePolicyColor,
                occurredAt: websiteSyncedAt,
                isAttentionState: false
            ))
        } else if !websiteSyncManager.blockedWebsites.isEmpty {
            events.append(SyncHistoryEvent(
                id: "attention-website-policy",
                icon: ReFocusIconography.Website.addDomain,
                title: "Sites waiting",
                detail: "\(websiteSyncManager.blockedWebsites.count) sites will save after this account is set up.",
                status: "Saving",
                color: setupAccentColor,
                occurredAt: nil,
                isAttentionState: true
            ))
        }

        for snapshot in websiteSyncManager.websitePolicySnapshotHistory.prefix(2) {
            events.append(SyncHistoryEvent(
                id: "policy-snapshot-\(snapshot.id.uuidString)",
                icon: snapshot.reason.iconName,
                title: snapshot.reason.title,
                detail: "\(snapshot.domainCount) sites saved for recovery.",
                status: relativeSyncHistoryTime(snapshot.recordedAt),
                color: DesignSystem.Colors.accent,
                occurredAt: snapshot.recordedAt,
                isAttentionState: false
            ))
        }

        for receipt in websiteSyncManager.websiteSyncReceiptHistory.prefix(2) {
            events.append(SyncHistoryEvent(
                id: "website-sync-receipt-\(receipt.id.uuidString)",
                icon: receipt.matchedPairedPolicy ? ReFocusIconography.Website.syncMatched : "doc.text.magnifyingglass",
                title: "Sites checked",
                detail: "\(receipt.action) checked \(receipt.domainCount) saved sites.",
                status: relativeSyncHistoryTime(receipt.checkedAt),
                color: receipt.matchedPairedPolicy ? DesignSystem.Colors.success : DesignSystem.Colors.accent,
                occurredAt: receipt.checkedAt,
                isAttentionState: !receipt.matchedPairedPolicy && receipt.recentPairedDevice
            ))
        }

        if let modeSyncedAt = modeSyncManager.lastSyncedAt {
            events.append(SyncHistoryEvent(
                id: "routines",
                icon: "rectangle.stack",
                title: "Routines saved",
                detail: "Focus mode changes are available to the shared account.",
                status: relativeSyncHistoryTime(modeSyncedAt),
                color: DesignSystem.Colors.success,
                occurredAt: modeSyncedAt,
                isAttentionState: false
            ))
        }

        if let scheduleSyncedAt = scheduleSyncManager.lastSyncedAt {
            events.append(SyncHistoryEvent(
                id: "schedules",
                icon: "calendar",
                title: "Schedules saved",
                detail: "Recurring protection windows were saved for the account.",
                status: relativeSyncHistoryTime(scheduleSyncedAt),
                color: DesignSystem.Colors.success,
                occurredAt: scheduleSyncedAt,
                isAttentionState: false
            ))
        }

        if let settingsSyncedAt = userSettingsSyncManager.lastSyncedAt {
            events.append(SyncHistoryEvent(
                id: "settings",
                icon: "slider.horizontal.3",
                title: "Settings saved",
                detail: "Strict mode, weekly goal, and account settings are current.",
                status: relativeSyncHistoryTime(settingsSyncedAt),
                color: DesignSystem.Colors.success,
                occurredAt: settingsSyncedAt,
                isAttentionState: false
            ))
        }

        if let statsSyncedAt = userStatsSyncManager.lastSyncedAt {
            events.append(SyncHistoryEvent(
                id: "stats",
                icon: "chart.line.uptrend.xyaxis.circle.fill",
                title: "Activity updated",
                detail: "\(userStatsSyncManager.totalSessions) sessions, \(userStatsSyncManager.totalFocusTimeFormatted), \(userStatsSyncManager.currentStreak)-day streak.",
                status: relativeSyncHistoryTime(statsSyncedAt),
                color: DesignSystem.Colors.success,
                occurredAt: statsSyncedAt,
                isAttentionState: false
            ))
        }

        if let sessionsSyncedAt = focusSessionSyncManager.lastSyncedAt {
            events.append(SyncHistoryEvent(
                id: "sessions",
                icon: "clock.arrow.circlepath",
                title: "Sessions updated",
                detail: "\(focusSessionSyncManager.syncedSessions.count) recent sessions saved for Activity.",
                status: relativeSyncHistoryTime(sessionsSyncedAt),
                color: DesignSystem.Colors.success,
                occurredAt: sessionsSyncedAt,
                isAttentionState: false
            ))
        }

        if let latestSuccessfulSyncAt,
           !events.contains(where: { $0.isAttentionState }) {
            events.append(SyncHistoryEvent(
                id: "all-changes-saved",
                icon: ReFocusIconography.Website.syncMatched,
                title: "All changes saved",
                detail: "Latest saved change includes sites, Mac, iPhone, settings, or activity history.",
                status: relativeSyncHistoryTime(latestSuccessfulSyncAt),
                color: DesignSystem.Colors.success,
                occurredAt: latestSuccessfulSyncAt,
                isAttentionState: false
            ))
        }

        return events.sorted { lhs, rhs in
            if lhs.isAttentionState != rhs.isAttentionState {
                return lhs.isAttentionState && !rhs.isAttentionState
            }

            switch (lhs.occurredAt, rhs.occurredAt) {
            case let (lhsDate?, rhsDate?):
                return lhsDate > rhsDate
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            case (nil, nil):
                return lhs.title < rhs.title
            }
        }
    }

    private func relativeSyncHistoryTime(_ date: Date?) -> String {
        guard let date else { return "Saving" }

        if Date().timeIntervalSince(date) < 5 {
            return "Now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private var syncHealthReadyCount: Int {
        var count = 0
        if premiumManager.isPremium { count += 1 }
        if supabaseManager.isAuthenticated { count += 1 }
        if deviceRegistry.currentDeviceIsRegistered { count += 1 }
        if deviceRegistry.hasRecentlySeenOtherDevice { count += 1 }
        if websitePolicyProofIsReady { count += 1 }
        if !hasPolicySyncFailure && !hasPolicySyncPending { count += 1 }
        if progressSyncIsHealthy { count += 1 }
        if latestSuccessfulSyncAt != nil { count += 1 }
        return count
    }

    private var syncHealthTotalCount: Int { 8 }

    private var progressSyncIsHealthy: Bool {
        guard premiumManager.isPremium, supabaseManager.isAuthenticated else { return false }

        return focusSessionSyncManager.lastSyncError == nil &&
            userStatsSyncManager.syncError == nil &&
            userSettingsSyncManager.syncError == nil &&
            (focusSessionSyncManager.lastSyncedAt != nil ||
                userStatsSyncManager.lastSyncedAt != nil ||
                userSettingsSyncManager.lastSyncedAt != nil)
    }

    private var syncedActivityProofCount: Int {
        max(focusSessionSyncManager.syncedSessions.count, userStatsSyncManager.totalSessions)
    }

    private var syncedPolicySurfaceCount: Int {
        var count = websiteSyncManager.blockedWebsites.isEmpty ? 0 : 1
        if modeSyncManager.lastSyncedAt != nil { count += 1 }
        if scheduleSyncManager.lastSyncedAt != nil { count += 1 }
        return count
    }

    private var syncHealthTitle: String {
        if syncHealthReadyCount == syncHealthTotalCount { return "Saved sites" }
        if !premiumManager.isPremium { return "Saved sites on Mac and iPhone" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if hasPolicySyncFailure || hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Finish sites" }
        if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }
        if !deviceRegistry.hasRecentlySeenOtherDevice { return "Open \(connectedDevicesOtherDeviceLabel)" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }
        if !websitePolicyProofIsReady { return "Check sites" }
        if !progressSyncIsHealthy { return "Check activity" }
        return "Run a quick check"
    }

    private var syncHealthSummary: String {
        if !premiumManager.isPremium {
            return "$99/year. Add sites once."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once. Saved sites on Mac and iPhone."
        }

        if hasPolicySyncFailure {
            return "Saved here. Retry for \(connectedDevicesOtherDeviceLabel)."
        }

        if hasPolicySyncPending {
            return "Saving sites for Mac and iPhone."
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Save on \(connectedDevicesCurrentDeviceNoun)."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if !websitePolicyProofIsReady {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if !progressSyncIsHealthy {
            return "Refresh Activity and recent sessions."
        }

        return "Your sites and recent activity are up to date."
    }

    private var syncHealthOverallColor: Color {
        if syncHealthReadyCount == syncHealthTotalCount { return DesignSystem.Colors.success }
        if setupNeedsAttention { return DesignSystem.Colors.warning }
        return setupAccentColor
    }

    private var syncHealthOverallIcon: String {
        if syncHealthReadyCount == syncHealthTotalCount { return ReFocusIconography.Website.syncMatched }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if hasPolicySyncPending || syncCoordinator.syncStatus == .connecting || isReadinessSyncing { return ReFocusIconography.Website.syncPending }
        return ReFocusIconography.Premium.deviceSync
    }

    private var setupNeedsAttention: Bool {
        hasPolicySyncFailure ||
            syncCoordinator.syncStatus == .error ||
            deviceRegistry.hasRecentWebsitePolicyMismatch ||
            deviceRegistry.registryError != nil
    }

    private var syncHealthDeviceDetail: String {
        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple."
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Saved here."
        }

        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "\(deviceRegistry.recentOtherDevices.count) other \(deviceRegistry.recentOtherDevices.count == 1 ? "device" : "devices") opened ReFocus recently."
        }

        if deviceRegistry.hasOtherDevices {
            return "\(connectedDevicesOtherDeviceLabel) has not opened ReFocus recently."
        }

        return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
    }

    private var syncHealthPolicyStatus: String {
        if hasPolicySyncFailure { return "Retry" }
        if hasPolicySyncPending { return "Saving" }
        return websitePolicyStatus
    }

    private var syncHealthPolicyColor: Color {
        if hasPolicySyncFailure { return DesignSystem.Colors.warning }
        if hasPolicySyncPending { return setupAccentColor }
        return websitePolicyColor
    }

    private var syncHealthPolicyDetail: String {
        if let lastPolicyReconciledAt = websiteSyncManager.lastPolicyReconciledAt {
            return "Saved sites updated \(relativeDeviceDate(lastPolicyReconciledAt))."
        }

        if hasPolicySyncFailure {
            return "Saved here. Retry for \(connectedDevicesOtherDeviceLabel)."
        }

        if hasPolicySyncPending {
            return "\(policySyncIssueSummary) is still saving."
        }

        if websitePolicyProofIsReady {
            return "Saved sites."
        }

        return websitePolicyDetail
    }

    private var syncHealthProgressStatus: String {
        if progressSyncIsHealthy { return "Synced" }
        if focusSessionSyncManager.isSyncing { return "Saving" }
        if focusSessionSyncManager.lastSyncError != nil ||
            userStatsSyncManager.syncError != nil ||
            userSettingsSyncManager.syncError != nil {
            return "Retry"
        }
        return "Check"
    }

    private var syncHealthProgressColor: Color {
        if progressSyncIsHealthy { return DesignSystem.Colors.success }
        if focusSessionSyncManager.lastSyncError != nil ||
            userStatsSyncManager.syncError != nil ||
            userSettingsSyncManager.syncError != nil {
            return DesignSystem.Colors.warning
        }
        return setupAccentColor
    }

    private var syncHealthProgressDetail: String {
        if let error = focusSessionSyncManager.lastSyncError {
            return error
        }

        if let error = userStatsSyncManager.syncError {
            return "Activity needs retry: \(error.localizedDescription)"
        }

        if let error = userSettingsSyncManager.syncError {
            return "Settings sync needs retry: \(error.localizedDescription)"
        }

        if progressSyncIsHealthy {
            return "\(syncedActivityProofCount) synced sessions, \(userStatsSyncManager.totalFocusTimeFormatted), \(userStatsSyncManager.currentStreak)-day streak."
        }

        return "Refresh Activity and recent sessions."
    }

    private var syncHealthPrimaryActionTitle: String {
        if !premiumManager.isPremium { return "See plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return "Update" }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Saving" }
        if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }
        if !deviceRegistry.hasRecentlySeenOtherDevice { return "Check \(connectedDevicesOtherDeviceLabel)" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }
        if !websitePolicyProofIsReady { return "Check sites" }
        if !progressSyncIsHealthy { return "Check activity" }
        return "Check"
    }

    private var syncHealthPrimaryActionIcon: String {
        if !premiumManager.isPremium { return ReFocusIconography.Premium.purchaseAvailable }
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return ReFocusIconography.Website.syncResolving }
        if !deviceRegistry.currentDeviceIsRegistered { return ReFocusIconography.Premium.deviceAdd }
        if !deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.devicePair }
        if websiteSyncManager.blockedWebsites.isEmpty { return ReFocusIconography.Website.addDomain }
        if !websitePolicyProofIsReady { return ReFocusIconography.Website.proofRun }
        if !progressSyncIsHealthy { return "chart.line.uptrend.xyaxis.circle" }
        return "arrow.clockwise"
    }

    private func runSyncHealthPrimaryAction() {
        if !premiumManager.isPremium {
            showingPaywall = true
            return
        }

        if !supabaseManager.isAuthenticated {
            showingSyncSignIn = true
            return
        }

        if !websiteSyncManager.blockedWebsites.isEmpty && deviceRegistry.hasRecentWebsitePolicyMismatch {
            Task {
                await reconcileWebsitePolicyMismatchFromSettings()
                await refreshSyncHealth()
            }
            return
        }

        if hasPolicySyncFailure || hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            Task {
                await retryReadinessSync()
                await refreshSyncHealth()
            }
            return
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            Task {
                try? await deviceRegistry.registerCurrentDevice()
                await refreshSyncHealth()
            }
            return
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            showingConnectedDevicesRoutePanel = true
            Task {
                await refreshDeviceRegistryForSettings()
            }
            return
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            openFirstProtectedSetupFromSettings()
            return
        }

        Task {
            await refreshSyncHealth()
            if progressSyncIsHealthy {
                showingProtectionDiagnostics = true
            }
        }
    }

    private func refreshSyncHealth() async {
        guard premiumManager.isPremium, supabaseManager.isAuthenticated else { return }

        try? await deviceRegistry.registerCurrentDevice()
        await focusSessionSyncManager.fetchAllSessions()
        await userStatsSyncManager.refresh()
        try? await userSettingsSyncManager.subscribe()
    }

    // MARK: - Launch Readiness

    private var launchReadinessSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Blocking test")
                    .sectionHeader()

                Spacer()

                Text("\(launchReadinessReadyCount) of \(launchReadinessTotalCount)")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(readinessOverallColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background {
                        Capsule()
                            .fill(readinessOverallColor.opacity(0.12))
                    }
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                readinessRow(
                    icon: premiumManager.isPremium ? "checkmark.seal.fill" : "lock.shield",
                    title: "Plan",
                    detail: premiumManager.isPremium
                        ? "Subscription is active."
                        : "Saved sites on Mac and iPhone.",
                    status: premiumManager.isPremium ? "Active" : (premiumManager.isLoading ? "Loading" : "Required"),
                    color: premiumManager.isPremium ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                ) {
                    if !premiumManager.isPremium {
                        readinessButton("See yearly plan") {
                            showingPaywall = true
                        }
                    }
                }

                readinessRow(
                    icon: supabaseManager.isAuthenticated ? ReFocusIconography.Premium.accountConnected : ReFocusIconography.Premium.accountNeeded,
                    title: "Apple account",
                    detail: supabaseManager.isAuthenticated
                        ? "Signed in for Mac and iPhone."
                        : "Sign in with Apple on Mac and iPhone.",
                    status: supabaseManager.isAuthenticated ? "Connected" : "Needed",
                    color: supabaseManager.isAuthenticated ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                ) {
                    if !supabaseManager.isAuthenticated {
                        readinessButton(premiumManager.isPremium ? "Sign in" : "See yearly plan") {
                            if premiumManager.isPremium {
                                showingSyncSignIn = true
                            } else {
                                showingPaywall = true
                            }
                        }
                    }
                }

                readinessRow(
                    icon: connectedDevicesIcon,
                    title: "Connected devices",
                    detail: connectedDevicesReadinessDetail,
                    status: connectedDevicesReadinessStatus,
                    color: connectedDevicesReadinessColor
                ) {
                    if supabaseManager.isAuthenticated {
                        readinessButton(deviceRegistry.isRegistering || deviceRegistry.isLoading ? "Checking" : "Check") {
                            Task {
                                try? await deviceRegistry.registerCurrentDevice()
                            }
                        }
                        .disabled(deviceRegistry.isRegistering || deviceRegistry.isLoading)
                    }
                }

                readinessRow(
                    icon: syncStatusIcon,
                    title: "Saved sites",
                    detail: readinessSyncDetail,
                    status: readinessSyncStatus,
                    color: syncStatusColor
                ) {
                    if supabaseManager.isAuthenticated &&
                        (syncCoordinator.syncStatus != .synced || hasPolicySyncFailure || hasPolicySyncPending || deviceRegistry.hasRecentWebsitePolicyMismatch) {
                        readinessButton(deviceRegistry.hasRecentWebsitePolicyMismatch ? connectedDevicesUpdateOtherDeviceTitle : (hasPolicySyncFailure || syncCoordinator.syncStatus == .error ? "Retry" : "Save now")) {
                            Task {
                                if deviceRegistry.hasRecentWebsitePolicyMismatch {
                                    await reconcileWebsitePolicyMismatchFromSettings()
                                } else {
                                    await retryReadinessSync()
                                }
                            }
                        }
                        .disabled(isReadinessSyncing)
                    }
                }

                #if os(iOS)
                readinessRow(
                    icon: blockEnforcementManager.isScreenTimeAuthorized ? "checkmark.shield.fill" : "lock.shield",
                    title: "App blocking",
                    detail: blockEnforcementManager.isScreenTimeAuthorized
                        ? "Screen Time is on for the apps you choose."
                        : "Turn on Screen Time before app blocking can work.",
                    status: blockEnforcementManager.isScreenTimeAuthorized ? "On" : "Permission",
                    color: blockEnforcementManager.isScreenTimeAuthorized ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                ) {
                    if !blockEnforcementManager.isScreenTimeAuthorized {
                        readinessButton("Authorize") {
                            Task {
                                try? await blockEnforcementManager.requestScreenTimeAuthorization()
                            }
                        }
                    }
                }

                readinessRow(
                    icon: contentBlocker.isEnabled ? "safari.fill" : "safari",
                    title: "Safari",
                    detail: contentBlocker.isEnabled
                        ? "Safari is turned on for saved sites."
                        : "Turn on Safari for saved sites.",
                    status: contentBlocker.isEnabled ? "On" : "Settings",
                    color: contentBlocker.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                ) {
                    if !contentBlocker.isEnabled {
                        readinessButton("Open") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                }
                #endif

                #if os(macOS)
                readinessRow(
                    icon: macAppBlocker.hasAccessibilityPermission ? "hand.raised.fill" : "hand.raised",
                    title: "Mac app blocking",
                    detail: macAppBlocker.hasAccessibilityPermission
                        ? "Accessibility is on for the apps you choose."
                        : "Allow Accessibility before Mac app blocking can work.",
                    status: macAppBlocker.hasAccessibilityPermission ? "On" : "Permission",
                    color: macAppBlocker.hasAccessibilityPermission ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                ) {
                    if !macAppBlocker.hasAccessibilityPermission {
                        readinessButton("Grant") {
                            macAppBlocker.requestAccessibilityPermission()
                            macAppBlocker.openAccessibilityPreferences()
                        }
                    }
                }

                readinessRow(
                    icon: networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : "network",
                    title: "Mac",
                    detail: macWebsiteBlockingSetupDetail,
                    status: macWebsiteBlockingSetupStatus,
                    color: networkManager.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                ) {
                    readinessButton(macWebsiteBlockingSetupActionTitle) {
                        if macBlockingNeedsSignedBuild {
                            showingProtectionDiagnostics = true
                        } else {
                            Task {
                                await networkManager.loadFilterConfiguration()
                            }
                        }
                    }
                }
                #endif
            }

            protectionDiagnosticsButton
        }
    }

    private func readinessRow<Trailing: View>(
        icon: String,
        title: String,
        detail: String,
        status: String,
        color: Color,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            VStack(alignment: .trailing, spacing: 8) {
                Text(status)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background {
                        Capsule()
                            .fill(color.opacity(0.12))
                    }
                    .lineLimit(1)

                trailing()
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(status), \(detail)")
    }

    private func readinessButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(DesignSystem.Typography.buttonSmall)
            .foregroundStyle(DesignSystem.Colors.background)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background {
                Capsule()
                    .fill(DesignSystem.Colors.accent)
            }
            .buttonStyle(.plain)
    }

    private var protectionDiagnosticsButton: some View {
        Button {
            showingProtectionDiagnostics = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: diagnosticsOverallIcon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(diagnosticsOverallColor)
                    .frame(width: 32, height: 32)
                    .background {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(diagnosticsOverallColor.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Protection")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(diagnosticsSummary)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Text("Open")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent.opacity(0.12))
                    }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open protection")
    }

    private var launchReadinessReadyCount: Int {
        var count = 0
        if premiumManager.isPremium { count += 1 }
        if supabaseManager.isAuthenticated { count += 1 }
        if deviceRegistry.hasRecentlySeenOtherDevice { count += 1 }
        if deviceSyncIsReady { count += 1 }

        #if os(iOS)
        if blockEnforcementManager.isScreenTimeAuthorized { count += 1 }
        if contentBlocker.isEnabled { count += 1 }
        #endif

        #if os(macOS)
        if macAppBlocker.hasAccessibilityPermission { count += 1 }
        if networkManager.isEnabled { count += 1 }
        #endif

        return count
    }

    private var launchReadinessTotalCount: Int {
        #if os(iOS)
        return 6
        #elseif os(macOS)
        return 6
        #else
        return 4
        #endif
    }

    private var readinessOverallColor: Color {
        launchReadinessReadyCount == launchReadinessTotalCount
            ? DesignSystem.Colors.success
            : setupAccentColor
    }

    private var readinessSyncStatus: String {
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update" }
        if hasPolicySyncFailure { return "Retry" }
        if hasPolicySyncPending { return "Saving" }
        if syncCoordinator.syncStatus == .synced && !websiteSyncManager.blockedWebsites.isEmpty && deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch { return "Check" }
        if syncCoordinator.syncStatus == .synced && websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }

        switch syncCoordinator.syncStatus {
        case .synced:
            return "Saved"
        case .connecting:
            return "Connecting"
        case .error:
            return "Retry"
        case .disconnected:
            return supabaseManager.isAuthenticated ? "Waiting" : "Sign in"
        }
    }

    private var readinessSyncDetail: String {
        if !premiumManager.isPremium {
            return "Yearly plan is needed before Mac and iPhone can share saved sites."
        }

        if hasPolicySyncFailure {
            return connectedDevicesUpdateOtherDeviceDetail
        }

        if hasPolicySyncPending {
            return "Saving \(policySyncIssueSummary) across Mac and iPhone."
        }

        if websitePolicyProofIsReady {
            return "Ready on Mac and iPhone."
        }

        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if syncCoordinator.syncStatus == .synced && websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        switch syncCoordinator.syncStatus {
        case .synced:
            return "Saved here. Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        case .connecting:
            return "Saving."
        case .error:
            return "Reconnect to save your latest sites."
        case .disconnected:
            return supabaseManager.isAuthenticated
                ? "Retry."
                : "Sign in with Apple to link devices."
        }
    }

    private func retryReadinessSync() async {
        guard supabaseManager.isAuthenticated else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        isReadinessSyncing = true
        defer { isReadinessSyncing = false }

        _ = try? await syncCoordinator.bootstrapDeviceSync()
        try? await websiteSyncManager.retryPendingWebsiteMutations()
        try? await modeSyncManager.retryPendingModeMutations()
        try? await scheduleSyncManager.retryPendingScheduleMutations()
    }

    private func reconcileWebsitePolicyMismatchFromSettings() async {
        guard supabaseManager.isAuthenticated else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        isReadinessSyncing = true
        defer { isReadinessSyncing = false }

        try? await websiteSyncManager.reconcileWebsitePolicyMismatch()
        await refreshDeviceRegistryForSettings()
    }

    private var hasPolicySyncFailure: Bool {
        guard premiumManager.isPremium else { return false }

        return websiteSyncManager.hasWebsiteSyncFailure ||
            modeSyncManager.hasModeSyncFailure ||
            scheduleSyncManager.hasScheduleSyncFailure
    }

    private var hasPolicySyncPending: Bool {
        guard premiumManager.isPremium else { return false }

        return websiteSyncManager.hasPendingWebsiteSync ||
            modeSyncManager.hasPendingModeSync ||
            scheduleSyncManager.hasPendingScheduleSync
    }

    private var deviceSyncIsReady: Bool {
        syncCoordinator.syncStatus == .synced && !hasPolicySyncFailure && !hasPolicySyncPending &&
            websitePolicyProofIsReady
    }

    private var websitePolicyProofIsReady: Bool {
        premiumManager.isPremium &&
            supabaseManager.isAuthenticated &&
            syncCoordinator.syncStatus == .synced &&
            !hasPolicySyncFailure &&
            !hasPolicySyncPending &&
            !websiteSyncManager.blockedWebsites.isEmpty &&
            deviceRegistry.hasRecentWebsitePolicyMatch
    }

    private var policySyncIssueSummary: String {
        var issues: [String] = []

        if websiteSyncManager.hasWebsiteSyncFailure || websiteSyncManager.hasPendingWebsiteSync {
            issues.append("websites: \(websiteSyncManager.websiteSyncIssueSummary)")
        }

        if modeSyncManager.hasModeSyncFailure || modeSyncManager.hasPendingModeSync {
            issues.append("routines: \(modeSyncManager.modeSyncIssueSummary)")
        }

        if scheduleSyncManager.hasScheduleSyncFailure || scheduleSyncManager.hasPendingScheduleSync {
            issues.append("schedules: \(scheduleSyncManager.scheduleSyncIssueSummary)")
        }

        return issues.isEmpty ? "Policy changes" : issues.joined(separator: ", ")
    }

    private func refreshDeviceRegistryForSettings() async {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "refocus.qa.connectedDevicesPreview") {
            supabaseManager.seedPreviewAuthenticatedSessionForQA()
            deviceRegistry.seedPreviewDevicesForQA()
            return
        }
        #endif

        guard supabaseManager.isAuthenticated else {
            await deviceRegistry.unsubscribe()
            deviceRegistry.clearLocalState()
            return
        }

        if deviceRegistry.isUsingPreviewDevicesForQA {
            return
        }

        try? await deviceRegistry.registerCurrentDevice()
    }

    private var connectedDevicesIcon: String {
        if deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.devicePair }
        if deviceRegistry.hasOtherDevices { return "clock.fill" }
        if deviceRegistry.currentDeviceIsRegistered { return "checkmark.circle.fill" }
        if supabaseManager.isAuthenticated { return "plus.circle.fill" }
        return ReFocusIconography.Premium.deviceSync
    }

    private var connectedDevicesReadinessStatus: String {
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if deviceRegistry.isRegistering || deviceRegistry.isLoading { return "Checking" }
        if deviceRegistry.registryError != nil { return "Retry" }
        if deviceRegistry.hasRecentlySeenOtherDevice { return "On" }
        if deviceRegistry.hasOtherDevices { return "Open" }
        if deviceRegistry.currentDeviceIsRegistered { return "On" }
        return "Save"
    }

    private var connectedDevicesReadinessColor: Color {
        if deviceRegistry.registryError != nil { return DesignSystem.Colors.warning }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return DesignSystem.Colors.warning }
        if deviceRegistry.hasRecentlySeenOtherDevice { return DesignSystem.Colors.info }
        return setupAccentColor
    }

    private var connectedDevicesReadinessDetail: String {
        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple."
        }

        if deviceRegistry.registryError != nil {
            return "\(connectedDevicesCurrentDeviceNoun) could not refresh. Retry."
        }

        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "Saved sites are on Mac and iPhone."
        }

        if deviceRegistry.hasOtherDevices {
            let lastSeen = deviceRegistry.mostRecentOtherDevice.map { relativeDeviceDate($0.lastSeenAt) } ?? "a while ago"
            return "\(connectedDevicesOtherDeviceLabel) was last seen \(lastSeen)."
        }

        if deviceRegistry.currentDeviceIsRegistered {
            return "Saved here. Open \(connectedDevicesOtherDeviceLabel)."
        }

        return "Save on \(connectedDevicesCurrentDeviceNoun)."
    }

    // MARK: - Protection Diagnostics

    private var protectionDiagnosticsSheet: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    diagnosticsHero

                    diagnosticsRecoveryChecklist

                    runtimeProofChecklistPanel

                    protectionSupportReportPanel

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Sites")
                            .sectionHeader()

                        VStack(spacing: DesignSystem.Spacing.xs) {
                            readinessRow(
                                icon: websitePolicyIcon,
                                title: "Saved sites",
                                detail: websitePolicyDetail,
                                status: websitePolicyStatus,
                                color: websitePolicyColor
                            ) {
                                EmptyView()
                            }

                            readinessRow(
                                icon: syncStatusIcon,
                                title: "Saving changes",
                                detail: readinessSyncDetail,
                                status: readinessSyncStatus,
                                color: syncStatusColor
                            ) {
                                if supabaseManager.isAuthenticated && (syncCoordinator.syncStatus != .synced || deviceRegistry.hasRecentWebsitePolicyMismatch) {
                                    readinessButton(deviceRegistry.hasRecentWebsitePolicyMismatch ? connectedDevicesUpdateOtherDeviceTitle : (syncCoordinator.syncStatus == .error ? "Retry" : "Save now")) {
                                        Task {
                                            if deviceRegistry.hasRecentWebsitePolicyMismatch {
                                                await reconcileWebsitePolicyMismatchFromSettings()
                                            } else {
                                                await retryReadinessSync()
                                            }
                                        }
                                    }
                                    .disabled(isReadinessSyncing)
                                }
                            }

                            platformPolicyOutputRow
                        }
                    }

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Devices")
                            .sectionHeader()

                        VStack(spacing: DesignSystem.Spacing.xs) {
                            readinessRow(
                                icon: premiumManager.isPremium ? "checkmark.seal.fill" : "lock.shield",
                                title: "Plan",
                                detail: premiumManager.isPremium
                                    ? "Annual plan is active."
                                    : "Mac and iPhone saved sites.",
                                status: premiumManager.isPremium ? "On" : "Yearly",
                                color: premiumManager.isPremium ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                            ) {
                                if !premiumManager.isPremium {
                                    readinessButton("See yearly plan") {
                                        showingProtectionDiagnostics = false
                                        showingPaywall = true
                                    }
                                }
                            }

                            readinessRow(
                                icon: supabaseManager.isAuthenticated ? ReFocusIconography.Premium.accountConnected : ReFocusIconography.Premium.accountNeeded,
                                title: "Account",
                                detail: supabaseManager.isAuthenticated
                                    ? "Signed in on \(connectedDevicesCurrentDeviceNoun)."
                                    : "Sign in to share saved sites.",
                                status: supabaseManager.isAuthenticated ? "Connected" : "Needed",
                                color: supabaseManager.isAuthenticated ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                            ) {
                                if !supabaseManager.isAuthenticated {
                                    readinessButton(premiumManager.isPremium ? "Sign in" : "See yearly plan") {
                                        showingProtectionDiagnostics = false
                                        if premiumManager.isPremium {
                                            showingSyncSignIn = true
                                        } else {
                                            showingPaywall = true
                                        }
                                    }
                                }
                            }

                            readinessRow(
                                icon: connectedDevicesIcon,
                                title: "Devices",
                                detail: connectedDevicesReadinessDetail,
                                status: connectedDevicesReadinessStatus,
                                color: connectedDevicesReadinessColor
                            ) {
                                if supabaseManager.isAuthenticated {
                                    readinessButton(deviceRegistry.isRegistering || deviceRegistry.isLoading ? "Checking" : "Check") {
                                        Task {
                                            try? await deviceRegistry.registerCurrentDevice()
                                        }
                                    }
                                    .disabled(deviceRegistry.isRegistering || deviceRegistry.isLoading)
                                }
                            }

                            platformPermissionRows
                        }
                    }

                    diagnosticsActionBar
                }
                .padding(DesignSystem.Spacing.lg)
                .padding(.bottom, DesignSystem.Spacing.xl)
                .refocusReadablePage(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
            }
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .navigationTitle("Protection")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        showingProtectionDiagnostics = false
                    }
                }
            }
            .onAppear {
                refreshProtectionDiagnostics()
            }
        }
    }

    private var diagnosticsHero: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Protection")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(diagnosticsSummary)
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                    Text(diagnosticsOverallTitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .padding(.horizontal, 13)
                        .frame(height: 36)
                        .background {
                            Capsule()
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    @ViewBuilder
    private var platformPolicyOutputRow: some View {
        #if os(iOS)
        readinessRow(
            icon: contentBlockerRuleOutputIcon,
            title: "Safari",
            detail: contentBlockerRuleOutputDetail,
            status: contentBlockerRuleOutputStatus,
            color: contentBlockerRuleOutputColor
        ) {
            readinessButton("Check") {
                blockEnforcementManager.refreshSyncedWebsiteBlockingRules()
                contentBlocker.checkBlockerStatus()
            }
        }
        #elseif os(macOS)
        readinessRow(
            icon: "externaldrive.badge.icloud",
            title: "Saved sites",
            detail: "Saved on Mac.",
            status: websiteSyncManager.blockedWebsites.isEmpty ? "Empty" : "Written",
            color: websiteSyncManager.blockedWebsites.isEmpty ? DesignSystem.Colors.warning : DesignSystem.Colors.success
        ) {
            readinessButton("Check") {
                networkManager.updateBlockedDomains(websiteSyncManager.domains)
                Task {
                    await networkManager.loadFilterConfiguration()
                }
            }
        }
        #endif
    }

    @ViewBuilder
    private var platformPermissionRows: some View {
        #if os(iOS)
        if diagnosticsRequiresScreenTime {
            readinessRow(
                icon: blockEnforcementManager.isScreenTimeAuthorized ? "checkmark.shield.fill" : "lock.shield",
                title: "Screen Time",
                detail: blockEnforcementManager.isScreenTimeAuthorized
                    ? "Screen Time is on for the apps you choose."
                    : "Turn this on to block selected apps.",
                status: blockEnforcementManager.isScreenTimeAuthorized ? "On" : "Permission",
                color: blockEnforcementManager.isScreenTimeAuthorized ? DesignSystem.Colors.success : DesignSystem.Colors.textSecondary
            ) {
                if !blockEnforcementManager.isScreenTimeAuthorized {
                    readinessButton("Allow") {
                        Task {
                            try? await blockEnforcementManager.requestScreenTimeAuthorization()
                        }
                    }
                }
            }
        }

            readinessRow(
                icon: contentBlocker.isEnabled ? "safari.fill" : "safari",
                title: "Safari extension",
                detail: contentBlocker.isEnabled
                    ? "Safari is turned on for saved websites."
                    : "Turn on ReFocus in Settings to block saved sites.",
                status: contentBlocker.isEnabled ? "On" : "Settings",
                color: contentBlocker.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.textSecondary
            ) {
            if !contentBlocker.isEnabled {
                readinessButton("Open") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
        #elseif os(macOS)
            readinessRow(
                icon: macAppBlocker.hasAccessibilityPermission ? "hand.raised.fill" : "hand.raised",
                title: "Accessibility",
                detail: macAppBlocker.hasAccessibilityPermission
                    ? "Accessibility is on for the apps you choose."
                    : "Grant Accessibility before local Mac app blocking can run.",
            status: macAppBlocker.hasAccessibilityPermission ? "On" : "Permission",
            color: macAppBlocker.hasAccessibilityPermission ? DesignSystem.Colors.success : DesignSystem.Colors.warning
        ) {
            if !macAppBlocker.hasAccessibilityPermission {
                readinessButton("Grant") {
                    macAppBlocker.requestAccessibilityPermission()
                    macAppBlocker.openAccessibilityPreferences()
                }
            }
        }

        readinessRow(
            icon: networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : "network",
            title: "Mac",
            detail: macNetworkFilterDiagnosticsSetupDetail,
            status: macNetworkFilterDiagnosticsStatus,
            color: networkManager.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning
        ) {
            readinessButton(macNetworkFilterDiagnosticsActionTitle) {
                turnOnMacWebsiteFilterFromSettings()
            }
        }
        #endif
    }

    private var diagnosticsActionBar: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Button {
                runPrimaryDiagnosticsAction()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: diagnosticsPrimaryActionIcon)
                    Text(diagnosticsPrimaryActionTitle)
                }
                .font(DesignSystem.Typography.buttonSmall)
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.accent)
                }
            }
            .buttonStyle(.plain)

            Button {
                refreshProtectionDiagnostics()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .frame(width: 44, height: 44)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Check protection")
        }
    }

    private var runtimeProofChecklistPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "checklist.checked")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 32, height: 32)
                    .background {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Test once")
                        .sectionHeader()

                    Text("Run a one-minute Focus on each device.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text(runtimeProofChecklistCopiedText)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(runtimeProofChecklistCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                runtimeProofChecklistRow(
                    icon: premiumManager.isPremium ? "checkmark.seal.fill" : "lock.shield",
                    title: "Plan",
                    detail: premiumManager.isPremium && supabaseManager.isAuthenticated
                        ? "Subscription and Apple sign-in are ready."
                        : "See yearly plan and sign in before testing Mac and iPhone.",
                    status: premiumManager.isPremium && supabaseManager.isAuthenticated ? "On" : "Needed",
                    color: premiumManager.isPremium && supabaseManager.isAuthenticated ? DesignSystem.Colors.success : DesignSystem.Colors.textSecondary
                )

                runtimeProofChecklistRow(
                    icon: connectedDevicesIcon,
                    title: "Devices",
                    detail: connectedDevicesReadinessDetail,
                    status: connectedDevicesReadinessStatus,
                    color: DesignSystem.Colors.textSecondary
                )

                runtimeProofChecklistRow(
                    icon: websitePolicyIcon,
                    title: "Saved sites",
                    detail: websitePolicyDetail,
                    status: websitePolicyStatus,
                    color: DesignSystem.Colors.textSecondary
                )

                runtimeProofChecklistRow(
                    icon: diagnosticsOverallIcon,
                    title: "Try Focus",
                    detail: "Start Focus and try a saved site or selected app.",
                    status: "Test",
                    color: DesignSystem.Colors.textSecondary
                )
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                Button {
                    runRuntimeProofTestFocus()
                } label: {
                    supportContactActionLabel("Check blocking", icon: "play.circle.fill")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Check blocking")

                Text(runtimeProofTestFocusStatusText)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if runtimeProofAttemptedAt != nil {
                    runtimeProofAttemptReceipt
                }
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    copyRuntimeProofChecklist()
                } label: {
                    supportReportActionLabel("Copy steps", icon: "doc.on.clipboard")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy steps")

                ShareLink(item: runtimeProofReport) {
                    supportReportActionLabel("Share steps", icon: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Share steps")
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func runtimeProofChecklistRow(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 26, height: 26)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background {
                    Capsule()
                        .fill(color.opacity(0.12))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(status), \(detail)")
    }

    private var runtimeProofAttemptReceipt: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: runtimeProofAttemptRoutedToFocus ? "checkmark.seal.fill" : "arrow.triangle.2.circlepath.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(runtimeProofAttemptColor)
                .frame(width: 28, height: 28)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(runtimeProofAttemptColor.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text("Blocking check")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    Text(runtimeProofAttemptStatus)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(runtimeProofAttemptColor)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background {
                            Capsule().fill(runtimeProofAttemptColor.opacity(0.12))
                        }
                }

                Text(runtimeProofAttemptTimestampText)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(runtimeProofAttemptDetail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: DesignSystem.Spacing.xs) {
                    Button {
                        runRuntimeProofTestFocus()
                    } label: {
                        runtimeProofAttemptActionLabel("Check again", icon: "arrow.clockwise")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Run blocking check again")

                    Button {
                        copyRuntimeProofAttemptReceipt()
                    } label: {
                        runtimeProofAttemptActionLabel("Copy summary", icon: "doc.on.clipboard")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Copy blocking check summary")
                }
                .padding(.top, 2)

                Text(runtimeProofAttemptCopiedText)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(runtimeProofAttemptCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(runtimeProofAttemptColor.opacity(0.08))
        }
        .accessibilityElement(children: .contain)
    }

    private var protectionSupportReportPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Support")
                        .sectionHeader()

                    Text("Share a blocking summary. Local app choices stay private.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text(diagnosticsReportCopiedText)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(diagnosticsReportCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    copyProtectionSupportReport()
                } label: {
                    supportReportActionLabel("Copy summary", icon: "doc.on.clipboard")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy support summary")

                ShareLink(item: protectionSupportReport) {
                    supportReportActionLabel("Share summary", icon: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Share support summary")
            }

            supportReportPrivacyPanel

            supportIssueCategoryPanel

            supportEnvironmentSnapshotPanel

            Link(destination: supportContactMailURL) {
                supportContactActionLabel("Contact support", icon: "envelope.badge.shield.half.filled")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Contact support with blocking summary")

            Text("Send this if blocking still needs help. \(supportAttachmentGuidance)")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var supportReportPrivacyPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.success)
                    .frame(width: 28, height: 28)
                    .background {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(DesignSystem.Colors.success.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Privacy")
                        .sectionHeader()

                    Text("The summary hides device IDs by default. Add them only if support asks.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)
            }

            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Support ID")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    Text(supportPublicIdentifier)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }

                Spacer(minLength: DesignSystem.Spacing.xs)

                Button {
                    copySupportIdentifier()
                } label: {
                    Label("Copy ID", systemImage: "number.square")
                        .font(DesignSystem.Typography.buttonSmall)
                        .foregroundStyle(DesignSystem.Colors.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy support ID")
            }

            Toggle(isOn: $supportReportIncludesDeviceIdentifiers) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Include device IDs")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Adds device IDs to the summary.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .toggleStyle(.switch)

            Text(supportIdentifierCopiedText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(supportIdentifierCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.success.opacity(0.08))
        }
    }

    private var supportIssueCategoryPanel: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: supportIssueCategoryIcon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 28, height: 28)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(DesignSystem.Colors.accent.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 3) {
                Text("Help topic")
                    .sectionHeader()

                Text(supportIssueCategory)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Based on what needs attention: \(supportIssueCategoryDetail)")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.accent.opacity(0.08))
        }
    }

    private var supportEnvironmentSnapshotPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Device")
                .sectionHeader()

            HStack(spacing: DesignSystem.Spacing.xs) {
                supportEnvironmentMetric(
                    title: "App",
                    value: supportAppVersionText,
                    icon: ReFocusIconography.Setup.localApps
                )

                supportEnvironmentMetric(
                    title: "OS",
                    value: supportOSVersionText,
                    icon: "apple.logo"
                )
            }

            HStack(spacing: DesignSystem.Spacing.xs) {
                supportEnvironmentMetric(
                    title: "Device",
                    value: supportDeviceNameText,
                    icon: "rectangle.inset.filled.and.person.filled"
                )

                supportEnvironmentMetric(
                    title: "Model",
                    value: supportDeviceModelText,
                    icon: "cpu"
                )
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.72))
        }
    }

    private func supportEnvironmentMetric(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                Text(value)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 38)
    }

    private func supportReportActionLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(DesignSystem.Typography.buttonSmall)
            .foregroundStyle(DesignSystem.Colors.accent)
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.accent.opacity(0.12))
            }
    }

    private func runtimeProofAttemptActionLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(runtimeProofAttemptColor)
            .lineLimit(1)
            .minimumScaleFactor(0.74)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 8)
            .background {
                RoundedRectangle(cornerRadius: 8)
                    .fill(runtimeProofAttemptColor.opacity(0.12))
            }
    }

    private func supportContactActionLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(DesignSystem.Typography.buttonSmall)
            .foregroundStyle(DesignSystem.Colors.background)
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.accent)
            }
    }

    private var diagnosticsRecoveryChecklist: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Turn on")
                    .sectionHeader()

                Spacer()
            }

            if diagnosticsRecoverySteps.isEmpty {
                diagnosticsAllClearRow
            } else {
                VStack(spacing: DesignSystem.Spacing.xs) {
                    ForEach(diagnosticsRecoverySteps.prefix(5)) { step in
                        diagnosticsRecoveryRow(step)
                    }
                }
            }
        }
    }

    private var diagnosticsAllClearRow: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.success)
                .frame(width: 30, height: 30)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(DesignSystem.Colors.success.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 3) {
                    Text("You're set up")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Saved sites and app permissions look healthy here.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.success.opacity(0.22), lineWidth: 1)
        }
    }

    private func diagnosticsRecoveryRow(_ step: DiagnosticsRecoveryStep) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: step.icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(step.color)
                .frame(width: 30, height: 30)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(step.color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(step.detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                runDiagnosticsRecoveryAction(step.action)
            } label: {
                Text(step.buttonTitle)
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(step.color)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(step.title), \(step.detail)")
    }

    private var diagnosticsRecoverySteps: [DiagnosticsRecoveryStep] {
        var steps: [DiagnosticsRecoveryStep] = []

        if !premiumManager.isPremium {
            steps.append(DiagnosticsRecoveryStep(
                id: "premium",
                icon: "checkmark.seal.fill",
                title: "Mac and iPhone",
                detail: "Saved sites on Mac and iPhone.",
                buttonTitle: "See yearly plan",
                color: DesignSystem.Colors.brand,
                action: .upgrade
            ))
        }

        if premiumManager.isPremium && !supabaseManager.isAuthenticated {
            steps.append(DiagnosticsRecoveryStep(
                id: "signin",
                icon: ReFocusIconography.Premium.accountNeeded,
                title: "Connect Mac and iPhone",
                detail: "Sign in with Apple so the saved sites and timer state can follow Mac and iPhone.",
                buttonTitle: "Sign in",
                color: DesignSystem.Colors.accent,
                action: .signIn
            ))
        }

        if supabaseManager.isAuthenticated && diagnosticsShouldShowSavedSitesStep {
            steps.append(diagnosticsSavedSitesRecoveryStep)
        }

        if supabaseManager.isAuthenticated && !deviceRegistry.currentDeviceIsRegistered {
            steps.append(DiagnosticsRecoveryStep(
                id: "register-device",
                icon: "plus.circle.fill",
                title: "Save on \(connectedDevicesCurrentDeviceNoun)",
                detail: "Saved here.",
                buttonTitle: "Save",
                color: DesignSystem.Colors.accent,
                action: .registerDevice
            ))
        } else if supabaseManager.isAuthenticated && !deviceRegistry.hasRecentlySeenOtherDevice {
            steps.append(DiagnosticsRecoveryStep(
                id: "pair-device",
                icon: "link",
                title: deviceRegistry.hasOtherDevices ? "Open \(connectedDevicesOtherDeviceLabel)" : "Add \(connectedDevicesOtherDeviceLabel)",
                detail: deviceRegistry.hasOtherDevices
                    ? "\(connectedDevicesOtherDeviceLabel) has not checked in recently."
                    : "Open ReFocus on \(connectedDevicesOtherDeviceLabel).",
                buttonTitle: "Open",
                color: DesignSystem.Colors.accent,
                action: .registerDevice
            ))
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            steps.append(DiagnosticsRecoveryStep(
                id: "add-domain",
                icon: ReFocusIconography.Website.addDomain,
                title: "Add your first website",
                detail: "Choose the sites you want blocked during Focus.",
                buttonTitle: "Add",
                color: DesignSystem.Colors.accent,
                action: .addWebsite
            ))
        }

        #if os(iOS)
        if !contentBlockerRuleOutputIsAligned && !websiteSyncManager.blockedWebsites.isEmpty {
            steps.append(DiagnosticsRecoveryStep(
                id: "refresh-safari-rules",
                icon: "doc.badge.gearshape",
                title: "Check Safari",
                detail: blockEnforcementManager.isEnforcing
                    ? "Update Safari with your current focus-session sites."
                    : "Clear Safari until the next focus session starts.",
                buttonTitle: "Check",
                color: DesignSystem.Colors.accent,
                action: .refreshPolicy
            ))
        }

        if diagnosticsRequiresScreenTime && !blockEnforcementManager.isScreenTimeAuthorized {
            steps.append(DiagnosticsRecoveryStep(
                id: "screen-time",
                icon: "lock.shield",
                title: "Allow Screen Time",
                detail: "Turn this on to block your selected apps.",
                buttonTitle: "Allow",
                color: DesignSystem.Colors.accent,
                action: .authorizeScreenTime
            ))
        }

        if !contentBlocker.isEnabled {
            steps.append(DiagnosticsRecoveryStep(
                id: "safari-settings",
                icon: "safari",
                title: "Turn on Safari",
                detail: "Enable ReFocus in Settings to block saved sites.",
                buttonTitle: "Open",
                color: DesignSystem.Colors.accent,
                action: .openSystemSettings
            ))
        }
        #elseif os(macOS)
        if !macAppBlocker.hasAccessibilityPermission {
            steps.append(DiagnosticsRecoveryStep(
                id: "accessibility",
                icon: "hand.raised",
                title: "Grant Mac app blocking",
                detail: "Accessibility permission lets ReFocus close blocked apps during focus sessions.",
                buttonTitle: "Grant",
                color: DesignSystem.Colors.accent,
                action: .grantAccessibility
            ))
        }

        if !networkManager.isEnabled {
            steps.append(DiagnosticsRecoveryStep(
                id: "network-filter",
                icon: macBlockingNeedsSignedBuild ? ReFocusIconography.Premium.diagnostics : "network",
                title: macBlockingNeedsSignedBuild ? "Chrome not blocked" : "Check website filter",
                detail: macBlockingNeedsSignedBuild
                    ? "Chrome still opens."
                    : "Turn on Mac before saved websites can block in Chrome.",
                buttonTitle: macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on",
                color: DesignSystem.Colors.accent,
                action: .refreshNetworkFilter
            ))
        }
        #endif

        return steps
    }

    private var diagnosticsShouldShowSavedSitesStep: Bool {
        deviceRegistry.hasRecentWebsitePolicyMismatch ||
            hasPolicySyncFailure ||
            hasPolicySyncPending ||
            syncCoordinator.syncStatus != .synced
    }

    private var diagnosticsSavedSitesRecoveryStep: DiagnosticsRecoveryStep {
        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return DiagnosticsRecoveryStep(
                id: "website-policy-reconcile",
                icon: ReFocusIconography.Website.syncResolving,
                title: connectedDevicesUpdateOtherDeviceTitle,
                detail: connectedDevicesUpdateOtherDeviceDetail,
                buttonTitle: "Update",
                color: DesignSystem.Colors.accent,
                action: .reconcilePolicy
            )
        }

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return DiagnosticsRecoveryStep(
                id: "saved-sites-sync",
                icon: ReFocusIconography.Website.syncMismatch,
                title: connectedDevicesUpdateOtherDeviceTitle,
                detail: connectedDevicesUpdateOtherDeviceDetail,
                buttonTitle: "Update",
                color: DesignSystem.Colors.accent,
                action: .retryPolicySync
            )
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus == .connecting {
            return DiagnosticsRecoveryStep(
                id: "saved-sites-pending",
                icon: ReFocusIconography.Website.syncPending,
                title: "Saving sites",
                detail: "Saving sites for Mac and iPhone.",
                buttonTitle: "Check",
                color: DesignSystem.Colors.accent,
                action: .retryPolicySync
            )
        }

        return DiagnosticsRecoveryStep(
            id: "sync",
            icon: "arrow.triangle.2.circlepath",
            title: "Update saved sites",
            detail: "Saved on \(connectedDevicesCurrentDeviceNoun).",
            buttonTitle: "Save",
            color: DesignSystem.Colors.accent,
            action: .retrySync
        )
    }

    private func runDiagnosticsRecoveryAction(_ action: DiagnosticsRecoveryAction) {
        switch action {
        case .upgrade:
            showingProtectionDiagnostics = false
            showingPaywall = true
        case .signIn:
            guard premiumManager.isPremium else {
                showingPaywall = true
                return
            }

            showingProtectionDiagnostics = false
            showingSyncSignIn = true
        case .registerDevice:
            Task {
                try? await deviceRegistry.registerCurrentDevice()
                refreshProtectionDiagnostics()
            }
        case .retrySync, .retryPolicySync:
            Task {
                await retryReadinessSync()
                refreshProtectionDiagnostics()
            }
        case .reconcilePolicy:
            Task {
                await reconcileWebsitePolicyMismatchFromSettings()
                refreshProtectionDiagnostics()
            }
        case .addWebsite:
            showingProtectionDiagnostics = false
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: "blocks",
                    ReFocusDeepLinkKey.screen: "websites"
                ]
            )
        case .refreshPolicy:
            refreshProtectionDiagnostics()
        case .authorizeScreenTime:
            #if os(iOS)
            Task {
                try? await blockEnforcementManager.requestScreenTimeAuthorization()
                refreshProtectionDiagnostics()
            }
            #endif
        case .openSystemSettings:
            #if os(iOS)
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            #endif
        case .grantAccessibility:
            #if os(macOS)
            macAppBlocker.requestAccessibilityPermission()
            macAppBlocker.openAccessibilityPreferences()
            refreshProtectionDiagnostics()
            #endif
        case .refreshNetworkFilter:
            #if os(macOS)
            turnOnMacWebsiteFilterFromSettings()
            #endif
        }
    }

    #if os(iOS)
    private var diagnosticsRequiresScreenTime: Bool {
        blockEnforcementManager.localAppSelection.hasSelections
    }
    #endif

    private var diagnosticsReadyCount: Int {
        var count = 0
        if premiumManager.isPremium { count += 1 }
        if supabaseManager.isAuthenticated { count += 1 }
        if deviceRegistry.hasRecentlySeenOtherDevice { count += 1 }
        if websitePolicyProofIsReady { count += 1 }
        if !websiteSyncManager.blockedWebsites.isEmpty { count += 1 }

        #if os(iOS)
        if contentBlockerRuleOutputIsAligned { count += 1 }
        if diagnosticsRequiresScreenTime && blockEnforcementManager.isScreenTimeAuthorized { count += 1 }
        if contentBlocker.isEnabled { count += 1 }
        #elseif os(macOS)
        if !websiteSyncManager.blockedWebsites.isEmpty { count += 1 }
        if macAppBlocker.hasAccessibilityPermission { count += 1 }
        if networkManager.isEnabled { count += 1 }
        #endif

        return count
    }

    private var diagnosticsTotalCount: Int {
        #if os(iOS)
        return diagnosticsRequiresScreenTime ? 8 : 7
        #elseif os(macOS)
        return 8
        #else
        return 5
        #endif
    }

    private var diagnosticsSummary: String {
        if hasPolicySyncFailure {
            return "Your saved sites need one more update."
        }

        if hasPolicySyncPending {
            return "Saving sites to Mac and iPhone."
        }

        if websitePolicyProofIsReady {
            return "\(diagnosticsSavedSitesCountText) saved on Mac and iPhone."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return connectedDevicesUpdateOtherDeviceDetail
        }

        if deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        #if os(iOS)
        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites before turning on blocking."
        }
        if !contentBlocker.isEnabled {
            return "Turn on Safari to block saved sites."
        }
        if diagnosticsRequiresScreenTime && !blockEnforcementManager.isScreenTimeAuthorized {
            return "Turn on Screen Time to block selected apps."
        }
        return "\(diagnosticsSavedSitesCountText) saved on iPhone."
        #elseif os(macOS)
        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites first."
        }
        if !networkManager.isEnabled {
            return "Turn on Mac to block."
        }
        return "\(diagnosticsSavedSitesCountText) saved on Mac."
        #else
        return "\(diagnosticsSavedSitesCountText) saved."
        #endif
    }

    private var diagnosticsOverallTitle: String {
        diagnosticsReadyCount == diagnosticsTotalCount ? "All set" : "Needs check"
    }

    private var diagnosticsSavedSitesCountText: String {
        let count = websiteSyncManager.blockedWebsites.count
        return "\(count) saved \(count == 1 ? "site" : "sites")"
    }

    private var diagnosticsOverallIcon: String {
        diagnosticsReadyCount == diagnosticsTotalCount ? "checkmark.shield.fill" : "shield"
    }

    private var diagnosticsOverallColor: Color {
        diagnosticsReadyCount == diagnosticsTotalCount
            ? DesignSystem.Colors.success
            : DesignSystem.Colors.textSecondary
    }

    private var diagnosticsLastCheckedText: String {
        guard let diagnosticsLastCheckedAt else {
            return "Not checked"
        }

        if Date().timeIntervalSince(diagnosticsLastCheckedAt) < 5 {
            return "Just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: diagnosticsLastCheckedAt, relativeTo: Date())
    }

    private var diagnosticsReportCopiedText: String {
        guard let diagnosticsReportCopiedAt else {
            return "Copy summary"
        }

        if Date().timeIntervalSince(diagnosticsReportCopiedAt) < 5 {
            return "Copied just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Copied \(formatter.localizedString(for: diagnosticsReportCopiedAt, relativeTo: Date()))"
    }

    private var runtimeProofChecklistCopiedText: String {
        guard let runtimeProofChecklistCopiedAt else {
            return "Copy steps"
        }

        if Date().timeIntervalSince(runtimeProofChecklistCopiedAt) < 5 {
            return "Copied just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Copied \(formatter.localizedString(for: runtimeProofChecklistCopiedAt, relativeTo: Date()))"
    }

    private var runtimeProofAttemptCopiedText: String {
        guard let runtimeProofAttemptCopiedAt else {
            return "Copy summary"
        }

        if Date().timeIntervalSince(runtimeProofAttemptCopiedAt) < 5 {
            return "Summary copied just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Summary copied \(formatter.localizedString(for: runtimeProofAttemptCopiedAt, relativeTo: Date()))"
    }

    private var runtimeProofTestFocusStatusText: String {
        guard let runtimeProofTestStartedAt else {
            return "Checks your account, devices, saved sites, and blocking before a short Focus."
        }

        if Date().timeIntervalSince(runtimeProofTestStartedAt) < 5 {
            return "Test focus starting now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Test focus launched \(formatter.localizedString(for: runtimeProofTestStartedAt, relativeTo: Date()))"
    }

    private var runtimeProofUnprovenCopy: String {
        "Not proven until tested on signed Mac and iPhone"
    }

    private var dataPrivacyExportCopiedText: String {
        guard let dataPrivacyExportCopiedAt else {
            return "Export data"
        }

        if Date().timeIntervalSince(dataPrivacyExportCopiedAt) < 5 {
            return "Export copied just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Export copied \(formatter.localizedString(for: dataPrivacyExportCopiedAt, relativeTo: Date()))"
    }

    private var localProtectionResetStatusText: String {
        guard let localProtectionDataResetAt else {
            return localProtectionSelectionCount == 0 ? "No local picks" : "\(localProtectionSelectionCount) local"
        }

        if Date().timeIntervalSince(localProtectionDataResetAt) < 5 {
            return "Reset just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Reset \(formatter.localizedString(for: localProtectionDataResetAt, relativeTo: Date()))"
    }

    private var localProtectionResetDetailText: String {
        localProtectionResetSummary ?? "Use before selling, lending, or reconfiguring \(connectedDevicesCurrentDeviceNoun). Synced website policy stays intact."
    }

    private var localProtectionResetNonSyncedDataCopy: String {
        "This does not delete synced website domains, routines, schedules, activity history, or your ReFocus account."
    }

    private var supportIdentifierCopiedText: String {
        guard let supportIdentifierCopiedAt else {
            return "Use the support ID when you want help without sharing full device identifiers."
        }

        if Date().timeIntervalSince(supportIdentifierCopiedAt) < 5 {
            return "Support ID copied just now"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return "Support ID copied \(formatter.localizedString(for: supportIdentifierCopiedAt, relativeTo: Date()))"
    }

    private var runtimeProofReport: String {
        [
            "ReFocus Blocking Steps",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Platform: \(supportReportPlatform)",
            "Plan: \(premiumManager.isPremium ? "active" : "inactive")",
            "Account: \(supabaseManager.isAuthenticated ? "connected" : "not connected")",
            "Note: simulator builds can check the app path, but signed devices still need the real blocking check.",
            "Mac and iPhone check: still needed",
            "Latest blocking check: \(supportReportDate(runtimeProofAttemptedAt))",
            "Latest blocking check result: \(runtimeProofAttemptStatus)",
            "Latest blocking check detail: \(runtimeProofAttemptDetail)",
            "",
            "Current status:",
            "- Devices: \(connectedDevicesReadinessStatus) - \(connectedDevicesReadinessDetail)",
            "- Account updates: \(readinessSyncStatus) - \(readinessSyncDetail)",
            "- Saved sites: \(websitePolicyStatus) - \(websitePolicyDetail)",
            "- Blocking: \(supportReportPlatformBlockingStatus)",
            "",
            "Before we say it works everywhere:",
            "1. Build and install the signed iPhone app",
            "2. Sign into the same paid/test account on Mac and iPhone",
            "3. Authorize Screen Time and select at least one app/category",
            "4. Tap Check blocking, or start a focus session, and verify the selected app is shielded",
            "4a. Check blocking starts a short focus through the same Start Focus path",
            "5. Verify the same timer and active website snapshot on Mac",
            "6. Verify a scheduled shield applies without the app foregrounded",
            "7. Enable Safari Content Blocker and verify root/subdomain blocking",
            "8. Verify Mac website edits sync to iPhone without relaunch",
            "9. Activate the signed macOS Network Filter and verify root/subdomain blocking",
            "10. Stop/end protection and verify shields and rules relax",
            "Check blocking opens Focus only after account, saved sites, and device checks pass.",
            "",
            "Final check still needed: real iPhone blocking, Safari blocking, Mac Network Filter blocking, and Mac/iPhone sync on signed devices."
        ].joined(separator: "\n")
    }

    private var runtimeProofAttemptReport: String {
        [
            "ReFocus Blocking Check",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Checked: \(supportReportDate(runtimeProofAttemptedAt))",
            "Platform: \(supportReportPlatform)",
            "Status: \(runtimeProofAttemptStatus)",
            "Setup checks: \(runtimeProofAttemptReadinessText)",
            "Detail: \(runtimeProofAttemptDetail)",
            "Signed-device check: still needed"
        ].joined(separator: "\n")
    }

    private var macSignedBuildFixReport: String {
        [
            "ReFocus Mac Blocking Setup",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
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

    private var syncHealthReport: String {
        [
            "ReFocus Blocking Summary",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Platform: \(supportReportPlatform)",
            "Plan: \(premiumManager.isPremium ? "active" : "inactive")",
            "Account: \(supabaseManager.isAuthenticated ? "connected" : "not connected")",
            "Setup checks: \(syncHealthReadyCount)/\(syncHealthTotalCount)",
            "Summary: \(syncHealthTitle) - \(syncHealthSummary)",
            "Next action: \(syncHealthPrimaryActionTitle)",
            "Devices: \(syncHealthDeviceDetail)",
            "Current device registered: \(deviceRegistry.currentDeviceIsRegistered ? "yes" : "no")",
            "Recent paired device: \(deviceRegistry.hasRecentlySeenOtherDevice ? "yes" : "no")",
            "Saved sites: \(syncHealthPolicyStatus) - \(syncHealthPolicyDetail)",
            "Saved-sites fingerprint: \(syncHealthWebsitePolicyFingerprintLine)",
            "Saved sites matched: \(deviceRegistry.hasRecentWebsitePolicyMatch ? "yes" : "no")",
            "Activity: \(syncHealthProgressStatus) - \(syncHealthProgressDetail)",
            "Latest successful sync: \(supportReportDate(latestSuccessfulSyncAt))",
            "Recent sync history:",
            syncHealthReportHistoryLines,
            "Live blocking check: not finished on signed devices",
            "Privacy: app/category tokens and Mac bundle IDs stay local; this report uses counts, statuses, timestamps, and fingerprint prefixes."
        ].joined(separator: "\n")
    }

    private var syncHealthReportHistoryLines: String {
        let events = syncHistoryEvents.prefix(5)
        guard !events.isEmpty else {
            return "- No recent sync history yet"
        }

        return events
            .map { event in
                "- \(event.title): \(event.status) - \(event.detail)"
            }
            .joined(separator: "\n")
    }

    private var syncHealthWebsitePolicyFingerprintLine: String {
        let count = websiteSyncManager.blockedWebsites.count
        if count == 0 {
            return "empty policy (0 domains)"
        }

        return "\(count) domains, \(websiteSyncManager.currentPolicyFingerprintPrefix)"
    }

    private var privacyDataExport: String {
        [
            "ReFocus Data Export",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Platform: \(supportReportPlatform)",
            "Account: \(supabaseManager.isAuthenticated ? "connected" : "not connected")",
            "Plan: \(premiumManager.isPremium ? "active" : "inactive")",
            "",
            "Synced website domains: \(privacyExportWebsiteDomains)",
            "Focus modes: \(privacyExportFocusModes)",
            "Schedules: \(privacyExportSchedules)",
            "Activity: \(privacyExportActivitySummary)",
            "Recent synced sessions: \(focusSessionSyncManager.syncedSessions.count)",
            "Connected devices: \(deviceRegistry.devices.count)",
            "",
            "Last website sync: \(supportReportDate(websiteSyncManager.lastSyncedAt))",
            "Last mode sync: \(supportReportDate(modeSyncManager.lastSyncedAt))",
            "Last schedule sync: \(supportReportDate(scheduleSyncManager.lastSyncedAt))",
            "Last settings sync: \(supportReportDate(userSettingsSyncManager.lastSyncedAt))",
            "Activity sync: \(supportReportDate(userStatsSyncManager.lastSyncedAt))",
            "Last session-history sync: \(supportReportDate(focusSessionSyncManager.lastSyncedAt))",
            "",
            "Synced data: website domains, timer state, routines, schedules, settings, activity history, and device check-ins",
            "Local-only data: Screen Time app/category tokens and Mac app bundle IDs stay on \(connectedDevicesCurrentDeviceNoun)",
            "Delete account: removes synced ReFocus account data; App Store subscription cancellation stays in Apple's subscription settings"
        ].joined(separator: "\n")
    }

    private var privacyExportWebsiteDomains: String {
        privacyExportList(websiteSyncManager.blockedWebsites.map(\.domain).sorted())
    }

    private var privacyExportFocusModes: String {
        privacyExportList(modeSyncManager.focusModes.map(\.name).sorted())
    }

    private var privacyExportSchedules: String {
        privacyExportList(scheduleSyncManager.schedules.map(\.name).sorted())
    }

    private var privacyExportActivitySummary: String {
        "\(userStatsSyncManager.totalSessions) sessions, \(userStatsSyncManager.completedSessions) completed, \(userStatsSyncManager.totalFocusTimeFormatted), \(userStatsSyncManager.currentStreak)-day streak"
    }

    private var localProtectionSelectionCount: Int {
        var count = 0

        #if os(iOS)
        count += modeSyncManager.focusModes.filter { $0.appSelectionData != nil }.count
        #endif

        count += scheduleSyncManager.schedules.filter { $0.appSelectionData != nil }.count

        #if os(macOS)
        count += macAppBlocker.blockedApps.count
        #endif

        return count
    }

    private func privacyExportList(_ values: [String]) -> String {
        values.isEmpty ? "none" : values.joined(separator: ", ")
    }

    private var protectionSupportReport: String {
        var lines: [String] = [
            "ReFocus Protection Support Report",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Device identifiers: \(supportReportIncludesDeviceIdentifiers ? "included by user" : "redacted")",
            "Platform: \(supportReportPlatform)",
            "App version: \(supportAppVersionText)",
            "OS version: \(supportOSVersionText)",
            "Device name: \(supportDeviceNameText)",
            "Device model: \(supportDeviceModelText)",
            "Current device id: \(supportReportDeviceIdentifierLine)",
            "",
            "Plan: \(premiumManager.isPremium ? "active" : "inactive")",
            "Account: \(supabaseManager.isAuthenticated ? "connected" : "not connected")",
            "Issue category: \(supportIssueCategory)",
            "Category detail: \(supportIssueCategoryDetail)",
            "Account updates: \(readinessSyncStatus) - \(readinessSyncDetail)",
            "Saved sites: \(websitePolicyStatus) - \(websitePolicyDetail)",
            "Mac and iPhone: \(connectedDevicesReadinessStatus) - \(connectedDevicesReadinessDetail)",
            "Current device registered: \(deviceRegistry.currentDeviceIsRegistered ? "yes" : "no")",
            "Recent paired device: \(deviceRegistry.hasRecentlySeenOtherDevice ? "yes" : "no")",
            "Most recent paired device: \(supportReportMostRecentDevice)",
            "Saved sites count: \(websiteSyncManager.blockedWebsites.count)",
            "Policy snapshot history: \(supportReportPolicySnapshotHistory)",
            "Schedule proof history: \(supportReportScheduleProofHistory)",
            "Last successful sync: \(supportReportDate(latestSuccessfulSyncAt))",
            "Settings saved: \(supportReportDate(userSettingsSyncManager.lastSyncedAt))",
            "Activity saved: \(supportReportDate(userStatsSyncManager.lastSyncedAt))",
            "Sessions saved: \(supportReportDate(focusSessionSyncManager.lastSyncedAt))",
            "Next steps: \(supportReportRecoveryActions)",
            "App choices: chosen on each device",
            "Saved data: sites, focus timer, routines, schedules, settings, activity",
            "Blocking: \(supportReportPlatformBlockingStatus)",
            "Attachments: \(supportAttachmentGuidance)"
        ]

        if let issue = supportReportIssueSummary {
            lines.insert("Attention: \(issue)", at: 4)
        }

        return lines.joined(separator: "\n")
    }

    private var supportContactMailURL: URL {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = supportEmailAddress
        components.queryItems = [
            URLQueryItem(name: "subject", value: supportReportEmailSubject),
            URLQueryItem(name: "body", value: protectionSupportReport)
        ]

        return components.url ?? URL(string: "mailto:\(supportEmailAddress)")!
    }

    private var billingSupportMailURL: URL {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = supportEmailAddress
        components.queryItems = [
            URLQueryItem(name: "subject", value: "ReFocus billing support"),
            URLQueryItem(name: "body", value: billingAccessReport)
        ]

        return components.url ?? URL(string: "mailto:\(supportEmailAddress)")!
    }

    private var billingAccessReport: String {
        [
            "ReFocus Billing Summary",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Plan: \(premiumManager.isPremium ? "active" : "inactive")",
            "Account: \(supabaseManager.isAuthenticated ? "connected" : "not connected")",
            "Platform: \(supportReportPlatform)",
            "App version: \(supportAppVersionText)",
            "Available plans: \(billingProductCatalogSummary)",
            "Purchase error: \(premiumManager.purchaseError ?? "none")",
            "Purchase detail: \(premiumManager.purchaseSystemDetail ?? "none")",
            "Sync activation: \(premiumManager.syncActivationError ?? "available or not attempted")",
            "Current device registered: \(deviceRegistry.currentDeviceIsRegistered ? "yes" : "no")",
            "Recent paired device: \(deviceRegistry.hasRecentlySeenOtherDevice ? "yes" : "no")",
            "Saved sites count: \(websiteSyncManager.blockedWebsites.count)",
            "Last purchase check: \(supportReportDate(lastSubscriptionAccessRefreshAt))",
            "Last successful sync: \(supportReportDate(latestSuccessfulSyncAt))",
            "App Store subscription management: Apple manages renewal, cancellation, refunds, and receipts.",
            "",
            "Question:"
        ].joined(separator: "\n")
    }

    private var billingAccessReportCopiedText: String {
        guard let billingAccessReportCopiedAt else {
            return "Copy when needed"
        }

        return "Copied \(RelativeDateTimeFormatter().localizedString(for: billingAccessReportCopiedAt, relativeTo: Date()))"
    }

    private var billingProductCatalogSummary: String {
        let productIds = premiumManager.products.map(\.id).sorted()
        if productIds.isEmpty {
            return "none loaded"
        }

        return "\(productIds.count) loaded: \(productIds.joined(separator: ", "))"
    }

    private var appStoreSubscriptionManagementURL: URL {
        URL(string: "https://apps.apple.com/account/subscriptions")!
    }

    private var supportReportEmailSubject: String {
        "ReFocus \(supportIssueCategory.lowercased()) - \(supportReportPlatform) - \(diagnosticsOverallTitle)"
    }

    private var supportIssueCategory: String {
        if !premiumManager.isPremium {
            return "Subscription/billing"
        }

        if !supabaseManager.isAuthenticated {
            return "Account/login"
        }

        if hasPolicySyncFailure ||
            hasPolicySyncPending ||
            syncCoordinator.syncStatus != .synced ||
            deviceRegistry.hasRecentWebsitePolicyMismatch ||
            deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Sync issue"
        }

        if !deviceRegistry.currentDeviceIsRegistered || !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Device check"
        }

        #if os(iOS)
        if !blockEnforcementManager.isScreenTimeAuthorized {
            return "Blocking not working"
        }

        if !contentBlocker.isEnabled || !contentBlockerRuleOutputIsAligned {
            return "Website/VPN/security conflict"
        }
        #elseif os(macOS)
        if !macAppBlocker.hasAccessibilityPermission {
            return "Blocking not working"
        }

        if !networkManager.isEnabled {
            return "Website/VPN/security conflict"
        }
        #endif

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Blocking not working"
        }

        return "Blocking summary"
    }

    private var supportIssueCategoryDetail: String {
        switch supportIssueCategory {
        case "Subscription/billing":
            return "Yearly plan is needed before Mac and iPhone can share saved sites."
        case "Account/login":
            return "Sign in with Apple before Mac and iPhone can share saved sites."
        case "Sync issue":
            return policySyncIssueSummary.isEmpty
                ? "Saved sites need another check on Mac and iPhone."
                : policySyncIssueSummary
        case "Device check":
            return connectedDevicesReadinessDetail
        case "Blocking not working":
            return diagnosticsRecoverySteps.map(\.title).first ?? "A platform blocking prerequisite still needs setup."
        case "Website/VPN/security conflict":
            return supportReportPlatformBlockingStatus
        default:
            return diagnosticsRecoverySteps.isEmpty
                ? "Setup looks healthy; include this summary for a support review."
                : diagnosticsRecoverySteps.map(\.title).joined(separator: ", ")
        }
    }

    private var supportIssueCategoryIcon: String {
        switch supportIssueCategory {
        case "Subscription/billing":
            return "creditcard.fill"
        case "Account/login":
            return ReFocusIconography.Premium.accountNeeded
        case "Sync issue":
            return ReFocusIconography.Website.syncMismatch
        case "Device check":
            return ReFocusIconography.Premium.devicePair
        case "Blocking not working":
            return "shield.slash.fill"
        case "Website/VPN/security conflict":
            return ReFocusIconography.Website.networkFilter
        default:
            return "doc.text.magnifyingglass"
        }
    }

    private var supportAttachmentGuidance: String {
        #if os(macOS)
        if macBlockingNeedsSignedBuild {
            return "Use Set up Mac to copy the signing steps. Attach screenshots or logs in Mail if the problem continues after a signed build."
        }
        #endif

        return "Attach screenshots or logs in Mail if the problem is visual, intermittent, or tied to a specific blocked app or website."
    }

    private var supportAppVersionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "unknown"
        let build = info?["CFBundleVersion"] as? String ?? "unknown"
        return "\(version) (\(build))"
    }

    private var supportOSVersionText: String {
        ProcessInfo.processInfo.operatingSystemVersionString
    }

    private var supportDeviceNameText: String {
        #if os(iOS)
        return UIDevice.current.name
        #elseif os(macOS)
        return Host.current().localizedName ?? "Mac"
        #else
        return "Unknown device"
        #endif
    }

    private var supportDeviceModelText: String {
        #if os(iOS)
        return UIDevice.current.model
        #elseif os(macOS)
        return "Mac"
        #else
        return "Unknown"
        #endif
    }

    private var supportCurrentDeviceIdentifier: String {
        if let device = deviceRegistry.currentDevice {
            return device.deviceId
        }

        return "unregistered: \(DeviceInfo.currentDeviceId)"
    }

    private var supportReportDeviceIdentifierLine: String {
        supportReportIncludesDeviceIdentifiers ? supportCurrentDeviceIdentifier : supportRedactedDeviceIdentifier
    }

    private var supportRedactedDeviceIdentifier: String {
        "redacted; use \(supportPublicIdentifier)"
    }

    private var supportPublicIdentifier: String {
        let seed = [
            Bundle.main.bundleIdentifier ?? "Zero.Re-Focus",
            supportReportPlatform,
            supportCurrentDeviceIdentifier
        ].joined(separator: "|")

        return "RF-\(supportReportPlatform.uppercased())-\(stableSupportHash(seed))"
    }

    private func stableSupportHash(_ value: String) -> String {
        var hash: UInt64 = 1_469_598_103_934_665_603
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1_099_511_628_211
        }

        let hex = String(hash, radix: 16, uppercase: true)
        let padded = String(repeating: "0", count: max(0, 16 - hex.count)) + hex
        return String(padded.prefix(12))
    }

    private var supportReportPlatform: String {
        #if os(iOS)
        return "iOS"
        #elseif os(macOS)
        return "macOS"
        #else
        return "unknown"
        #endif
    }

    private var supportReportMostRecentDevice: String {
        guard let device = deviceRegistry.mostRecentOtherDevice else {
            return "none"
        }

        return "\(devicePlatformLabel(device.platform)) last seen \(relativeDeviceDate(device.lastSeenAt))"
    }

    private var supportReportRecoveryActions: String {
        let actions = diagnosticsRecoverySteps.map(\.title)
        return actions.isEmpty ? "none" : actions.joined(separator: ", ")
    }

    private var supportReportPolicySnapshotHistory: String {
        let snapshots = websiteSyncManager.websitePolicySnapshotHistory.prefix(3)
        guard !snapshots.isEmpty else {
            return "none"
        }

        return snapshots
            .map { snapshot in
                "\(snapshot.reason.title), \(snapshot.domainCount) domains, fingerprint \(snapshot.fingerprintPrefix), \(supportReportDate(snapshot.recordedAt))"
            }
            .joined(separator: " | ")
    }

    private var supportReportScheduleProofHistory: String {
        let receipts = scheduleManager.scheduleProofTestReceipts.prefix(3)
        guard !receipts.isEmpty else {
            return "none"
        }

        return receipts
            .map { receipt in
                let scheduleName = receipt.scheduleName.isEmpty ? "Untitled schedule" : receipt.scheduleName
                let duration = Int(receipt.duration.rounded(.toNearestOrAwayFromZero))
                return "\(scheduleName), \(receipt.status), \(duration)s, local \(receipt.localTargetCount), sites \(receipt.websiteTargetCount), \(supportReportDate(receipt.startedAt)) -> \(supportReportDate(receipt.endedAt))"
            }
            .joined(separator: " | ")
    }

    private var supportReportIssueSummary: String? {
        if hasPolicySyncFailure {
            return "Policy sync failure: \(policySyncIssueSummary)"
        }

        if hasPolicySyncPending {
            return "Policy sync pending: \(policySyncIssueSummary)"
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Recent paired device has a mismatched website-policy fingerprint"
        }

        if deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Recent paired device has not refreshed saved sites"
        }

        if diagnosticsReadyCount < diagnosticsTotalCount {
            return "\(diagnosticsReadyCount)/\(diagnosticsTotalCount) setup checks set"
        }

        return nil
    }

    #if os(macOS)
    private var macWebsiteBlockingReadinessDetail: String {
        "The signed website filter is on for saved websites."
    }

    private var macWebsiteBlockingSetupDetail: String {
        if networkManager.isEnabled {
            return macWebsiteBlockingReadinessDetail
        }

        if macBlockingNeedsSignedBuild {
            if macSignedBuildFixCopiedAt != nil {
                return "Steps copied. Chrome will keep opening sites until Mac setup is fixed."
            }

            return "Chrome still opens."
        }

        return "Turn on Mac before saved websites can block in Chrome."
    }

    private var macWebsiteBlockingSetupStatus: String {
        if networkManager.isEnabled { return "On" }
        if macBlockingNeedsSignedBuild { return "Set up" }
        return networkManager.status
    }

    private var macWebsiteBlockingSetupActionTitle: String {
        macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on"
    }

    private var macNetworkFilterDiagnosticsDetail: String {
        "The signed website filter is on for saved sites. \(networkManager.runtimeReceiptSummary)"
    }

    private var macNetworkFilterDiagnosticsSetupDetail: String {
        if networkManager.isEnabled {
            return macNetworkFilterDiagnosticsDetail
        }

        if macBlockingNeedsSignedBuild {
            if macSignedBuildFixCopiedAt != nil {
                return "Steps copied. Chrome will keep opening sites until Mac setup is fixed."
            }

            return "Chrome still opens."
        }

        return "Turn on Mac to block sites."
    }

    private var macNetworkFilterDiagnosticsStatus: String {
        if networkManager.isEnabled { return "Active" }
        if macBlockingNeedsSignedBuild { return "Set up" }
        return networkManager.status
    }

    private var macNetworkFilterDiagnosticsActionTitle: String {
        macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on"
    }

    private var macBlockingNeedsSignedBuild: Bool {
        networkManager.activationFailureNeedsSignedBuild
    }

    private var macPremiumNetworkFilterDetail: String {
        "The signed website filter is on for saved sites."
    }
    #endif

    private var supportReportPlatformBlockingStatus: String {
        #if os(iOS)
        return "Screen Time \(blockEnforcementManager.isScreenTimeAuthorized ? "authorized" : "needs permission"); Safari \(contentBlocker.isEnabled ? "enabled" : "needs setup"); Safari rules \(contentBlockerRuleOutputStatus)"
        #elseif os(macOS)
        return "Accessibility \(macAppBlocker.hasAccessibilityPermission ? "allowed" : "needs permission"); Network Filter \(networkManager.isEnabled ? "active" : networkManager.status); runtime receipt \(networkManager.runtimeReceiptExportSummary)"
        #else
        return "not available"
        #endif
    }

    private func supportReportDate(_ date: Date?) -> String {
        guard let date else {
            return "never"
        }

        return ISO8601DateFormatter().string(from: date)
    }

    private var runtimeProofAttemptColor: Color {
        runtimeProofAttemptRoutedToFocus ? DesignSystem.Colors.success : DesignSystem.Colors.warning
    }

    private var runtimeProofAttemptTimestampText: String {
        guard let runtimeProofAttemptedAt else {
            return "No blocking check yet"
        }

        return "\(supportReportPlatform) blocking check at \(supportReportDate(runtimeProofAttemptedAt))"
    }

    private var runtimeProofAttemptReadinessText: String {
        "\(diagnosticsReadyCount)/\(diagnosticsTotalCount) setup checks on \(supportReportPlatform)"
    }

    private func recordRuntimeProofAttempt(
        at date: Date,
        status: String,
        detail: String,
        routedToFocus: Bool
    ) {
        runtimeProofAttemptedAt = date
        runtimeProofAttemptStatus = status
        runtimeProofAttemptDetail = detail
        runtimeProofAttemptRoutedToFocus = routedToFocus

        UserDefaults.standard.set(date, forKey: Self.runtimeProofAttemptedAtKey)
        UserDefaults.standard.set(status, forKey: Self.runtimeProofAttemptStatusKey)
        UserDefaults.standard.set(detail, forKey: Self.runtimeProofAttemptDetailKey)
        UserDefaults.standard.set(routedToFocus, forKey: Self.runtimeProofAttemptRoutedKey)
    }

    private func loadRuntimeProofAttemptReceipt() {
        guard let attemptedAt = UserDefaults.standard.object(forKey: Self.runtimeProofAttemptedAtKey) as? Date else {
            return
        }

        runtimeProofAttemptedAt = attemptedAt
        runtimeProofAttemptStatus = UserDefaults.standard.string(forKey: Self.runtimeProofAttemptStatusKey) ?? "Recorded"
        runtimeProofAttemptDetail = UserDefaults.standard.string(forKey: Self.runtimeProofAttemptDetailKey) ?? "Previous blocking check restored."
        runtimeProofAttemptRoutedToFocus = UserDefaults.standard.bool(forKey: Self.runtimeProofAttemptRoutedKey)
    }

    private func copyProtectionSupportReport() {
        copyToPasteboard(protectionSupportReport)
        diagnosticsReportCopiedAt = Date()
    }

    private func copyRuntimeProofChecklist() {
        copyToPasteboard(runtimeProofReport)
        runtimeProofChecklistCopiedAt = Date()
    }

    private func copyRuntimeProofAttemptReceipt() {
        copyToPasteboard(runtimeProofAttemptReport)
        runtimeProofAttemptCopiedAt = Date()
    }

    private func copyMacSignedBuildFixReport() {
        copyToPasteboard(macSignedBuildFixReport)
        macSignedBuildFixCopiedAt = Date()
    }

    private func copySyncHealthReport() {
        copyToPasteboard(syncHealthReport)
        syncHealthReportCopiedAt = Date()
    }

    private func runRuntimeProofTestFocus() {
        let attemptDate = Date()

        guard premiumManager.isPremium else {
            recordRuntimeProofAttempt(
                at: attemptDate,
                status: "Needs setup",
                detail: "\(runtimeProofAttemptReadinessText). Next action: See plan.",
                routedToFocus: false
            )
            showingPaywall = true
            return
        }

        guard supabaseManager.isAuthenticated,
              !hasPolicySyncFailure,
              !hasPolicySyncPending,
              syncCoordinator.syncStatus == .synced,
              deviceRegistry.currentDeviceIsRegistered,
              deviceRegistry.hasRecentlySeenOtherDevice,
              !websiteSyncManager.blockedWebsites.isEmpty,
              websitePolicyProofIsReady
        else {
            recordRuntimeProofAttempt(
                at: attemptDate,
                status: "Needs setup",
                detail: "\(runtimeProofAttemptReadinessText). Next action: \(diagnosticsPrimaryActionTitle).",
                routedToFocus: false
            )
            runPremiumProtectionPrimaryAction()
            return
        }

        #if os(iOS)
        guard blockEnforcementManager.isScreenTimeAuthorized,
              contentBlocker.isEnabled
        else {
            recordRuntimeProofAttempt(
                at: attemptDate,
                status: "Needs setup",
                detail: "\(runtimeProofAttemptReadinessText). Next action: \(diagnosticsPrimaryActionTitle).",
                routedToFocus: false
            )
            runPremiumProtectionPrimaryAction()
            return
        }
        #elseif os(macOS)
        guard macAppBlocker.hasAccessibilityPermission,
              networkManager.isEnabled
        else {
            recordRuntimeProofAttempt(
                at: attemptDate,
                status: "Needs setup",
                detail: "\(runtimeProofAttemptReadinessText). Next action: \(diagnosticsPrimaryActionTitle).",
                routedToFocus: false
            )
            runPremiumProtectionPrimaryAction()
            return
        }
        #endif

        recordRuntimeProofAttempt(
            at: attemptDate,
            status: "Routed",
            detail: "\(runtimeProofAttemptReadinessText). Opened a 60-second blocking check.",
            routedToFocus: true
        )
        runtimeProofTestStartedAt = attemptDate
        showingProtectionDiagnostics = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: "focus",
                    ReFocusDeepLinkKey.screen: "runtime-proof-test"
                ]
            )
        }
    }

    private func copyPrivacyDataExport() {
        copyToPasteboard(privacyDataExport)
        dataPrivacyExportCopiedAt = Date()
    }

    private func resetLocalProtectionData() {
        let clearedModes = FocusModeManager.shared.clearLocalAppSelections()
        let clearedSchedules = ScheduleManager.shared.clearLocalAppSelections()
        var clearedItems: [String] = []

        if clearedModes > 0 {
            clearedItems.append("\(clearedModes) mode \(clearedModes == 1 ? "selection" : "selections")")
        }

        if clearedSchedules > 0 {
            clearedItems.append("\(clearedSchedules) schedule \(clearedSchedules == 1 ? "selection" : "selections")")
        }

        #if os(macOS)
        let clearedMacApps = macAppBlocker.removeAllBlockedApps()
        if clearedMacApps > 0 {
            clearedItems.append("\(clearedMacApps) Mac \(clearedMacApps == 1 ? "app" : "apps")")
        }
        #endif

        localProtectionResetSummary = clearedItems.isEmpty
            ? "No local app/category or Mac bundle picks were stored on \(connectedDevicesCurrentDeviceNoun)."
            : "Cleared \(clearedItems.joined(separator: ", ")). Synced website domains, routines, schedules, activity history, and account data were not deleted."
        localProtectionDataResetAt = Date()
        refreshProtectionDiagnostics()
    }

    private func copySupportIdentifier() {
        copyToPasteboard(supportPublicIdentifier)
        supportIdentifierCopiedAt = Date()
    }

    private func copyBillingAccessReport() {
        copyToPasteboard(billingAccessReport)
        billingAccessReportCopiedAt = Date()
    }

    private func copyConnectedDevicePairingProof() {
        copyToPasteboard(connectedDevicePairingProofReport)
        connectedDevicePairingProofCopiedAt = Date()
    }

    private func runConnectedDevicePairingHandoffNextStep() {
        if !premiumManager.isPremium || !supabaseManager.isAuthenticated {
            runPremiumProtectionPrimaryAction()
            return
        }

        if !websiteSyncManager.blockedWebsites.isEmpty && deviceRegistry.hasRecentWebsitePolicyMismatch {
            Task {
                await reconcileWebsitePolicyMismatchFromSettings()
                await refreshSyncHealth()
            }
            return
        }

        if !websiteSyncManager.blockedWebsites.isEmpty &&
            (hasPolicySyncFailure || hasPolicySyncPending || syncCoordinator.syncStatus != .synced) {
            Task {
                await retryReadinessSync()
                await refreshSyncHealth()
            }
            return
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            openConnectedDeviceWebsiteSetup()
            return
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            Task {
                try? await deviceRegistry.registerCurrentDevice()
                await refreshDeviceRegistryForSettings()
            }
            return
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            Task {
                await refreshDeviceRegistryForSettings()
            }
            return
        }

        if !websitePolicyProofIsReady {
            openConnectedDeviceWebsiteSetup()
            return
        }

        runConnectedDeviceRuntimeProofTest()
    }

    private func openConnectedDeviceWebsiteSetup() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "blocks",
                ReFocusDeepLinkKey.screen: "websites"
            ]
        )
    }

    private func runConnectedDeviceRuntimeProofTest() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "focus",
                ReFocusDeepLinkKey.screen: "runtime-proof-test"
            ]
        )
    }

    private func refreshSubscriptionAccess() async {
        isRefreshingSubscriptionAccess = true
        defer { isRefreshingSubscriptionAccess = false }

        _ = await premiumManager.restorePurchases()
        lastSubscriptionAccessRefreshAt = Date()
        if premiumManager.isPremium {
            await retryReadinessSync()
        }
    }

    private func copyToPasteboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        #endif
    }

    private var websitePolicyIcon: String {
        if websitePolicyProofIsReady { return "checkmark.shield.fill" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "exclamationmark.circle" }
        return ReFocusIconography.Website.policy
    }

    private var websitePolicyStatus: String {
        if websitePolicyProofIsReady { return "Saved" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update" }
        return websiteSyncManager.blockedWebsites.isEmpty ? "Add sites" : "\(websiteSyncManager.blockedWebsites.count)"
    }

    private var websitePolicyDetail: String {
        let count = websiteSyncManager.blockedWebsites.count
        if websitePolicyProofIsReady {
            return "Ready on Mac and iPhone."
        }

        if let lastPolicyReconciledAt = websiteSyncManager.lastPolicyReconciledAt {
            return "Sites saved \(relativeDeviceDate(lastPolicyReconciledAt))."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if count == 0 {
            return "Add sites once."
        }

        return "Saved here."
    }

    private var websitePolicyColor: Color {
        if websitePolicyProofIsReady { return DesignSystem.Colors.success }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return DesignSystem.Colors.warning }
        return setupAccentColor
    }

    #if os(iOS)
    private var contentBlockerRuleOutputIsAligned: Bool {
        guard !websiteSyncManager.blockedWebsites.isEmpty else { return false }
        let expectedRuleCount = blockEnforcementManager.isEnforcing ? websiteSyncManager.domains.count : 0
        return contentBlocker.blockedDomainCount == expectedRuleCount
    }

    private var contentBlockerRuleOutputIcon: String {
        contentBlockerRuleOutputIsAligned ? "doc.text.magnifyingglass" : "doc.badge.gearshape"
    }

    private var contentBlockerRuleOutputStatus: String {
        if websiteSyncManager.blockedWebsites.isEmpty { return "Empty" }
        if blockEnforcementManager.isEnforcing {
            return contentBlockerRuleOutputIsAligned ? "Active" : "Check"
        }
        return contentBlockerRuleOutputIsAligned ? "Idle" : "Clear"
    }

    private var contentBlockerRuleOutputColor: Color {
        contentBlockerRuleOutputIsAligned ? DesignSystem.Colors.success : DesignSystem.Colors.warning
    }

    private var contentBlockerRuleOutputDetail: String {
        if websiteSyncManager.blockedWebsites.isEmpty {
            return "No domains are available for the Safari rule list."
        }

        if blockEnforcementManager.isEnforcing {
            return "\(contentBlocker.blockedDomainCount) of \(websiteSyncManager.domains.count) domains are active in the Safari rule list."
        }

        return contentBlocker.blockedDomainCount == 0
            ? "Safari rules are cleared while protection is idle; domains load when a focus session starts."
            : "\(contentBlocker.blockedDomainCount) domains are still active while protection is idle."
    }
    #endif

    private var diagnosticsNeedsMacSignedBuildFix: Bool {
        #if os(macOS)
        return !websiteSyncManager.blockedWebsites.isEmpty && !networkManager.isEnabled && macBlockingNeedsSignedBuild
        #else
        return false
        #endif
    }

    private var diagnosticsPrimaryActionTitle: String {
        if diagnosticsNeedsMacSignedBuildFix { return "Set up Mac" }
        if !premiumManager.isPremium { return "See plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncFailure { return "Retry" }
        if syncCoordinator.syncStatus != .synced { return syncCoordinator.syncStatus == .error ? "Retry" : "Save now" }
        return "Check"
    }

    private var diagnosticsPrimaryActionIcon: String {
        if diagnosticsNeedsMacSignedBuildFix { return ReFocusIconography.Premium.diagnostics }
        if !premiumManager.isPremium { return "checkmark.seal.fill" }
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "exclamationmark.circle" }
        if hasPolicySyncFailure { return ReFocusIconography.Website.syncMismatch }
        if syncCoordinator.syncStatus != .synced { return "arrow.triangle.2.circlepath" }
        return "arrow.clockwise"
    }

    private func runPrimaryDiagnosticsAction() {
        if diagnosticsNeedsMacSignedBuildFix {
            turnOnMacWebsiteFilterFromSettings()
            return
        }

        if !premiumManager.isPremium {
            showingProtectionDiagnostics = false
            showingPaywall = true
            return
        }

        if !supabaseManager.isAuthenticated {
            showingProtectionDiagnostics = false
            showingSyncSignIn = true
            return
        }

        Task {
            if deviceRegistry.hasRecentWebsitePolicyMismatch {
                await reconcileWebsitePolicyMismatchFromSettings()
                openConnectedDeviceWebsiteSetup()
            } else {
                await retryReadinessSync()
            }
            refreshProtectionDiagnostics()
        }
    }

    private func refreshProtectionDiagnostics() {
        diagnosticsLastCheckedAt = Date()

        if supabaseManager.isAuthenticated {
            Task {
                try? await deviceRegistry.registerCurrentDevice()
            }
        }

        #if os(iOS)
        blockEnforcementManager.checkScreenTimeAuthorization()
        blockEnforcementManager.refreshSyncedWebsiteBlockingRules()
        contentBlocker.checkBlockerStatus()
        #elseif os(macOS)
        macAppBlocker.checkAccessibilityPermission()
        networkManager.updateBlockedDomains(websiteSyncManager.domains)
        Task {
            await networkManager.loadFilterConfiguration()
        }
        #endif
    }

    // MARK: - Premium Section

    private var premiumSection: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            premiumSubscriptionControlPanel
        }
    }

    private var premiumAccountRouteSection: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            if premiumManager.isPremium {
                premiumProtectionSetupPanel
            } else {
                premiumUpgradePromptCard
            }

            premiumSubscriptionControlPanel
        }
    }

    private var premiumUpgradePromptCard: some View {
        Button {
            showingPaywall = true
        } label: {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                ReFocusLinkMark(size: 38, tone: .idle, kind: .websiteList)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Mac and iPhone")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Saved sites.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("See plan")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("See yearly plan for saved sites on Mac and iPhone")
    }

    private var premiumSubscriptionControlPanel: some View {
        DisclosureGroup(isExpanded: $billingSupportDetailsExpanded) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("Billed by Apple. Saved sites stay in ReFocus.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: DesignSystem.Spacing.xs) {
                    Link(destination: appStoreSubscriptionManagementURL) {
                        premiumSubscriptionActionLabel("Manage subscription", icon: "arrow.up.forward.app")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Manage subscription in App Store settings")

                    Button {
                        Task {
                            await refreshSubscriptionAccess()
                        }
                    } label: {
                        premiumSubscriptionActionLabel(isRefreshingSubscriptionAccess ? "Checking" : "Check purchase", icon: isRefreshingSubscriptionAccess ? "hourglass" : "arrow.triangle.2.circlepath")
                    }
                    .buttonStyle(.plain)
                    .disabled(isRefreshingSubscriptionAccess || premiumManager.isLoading)
                    .accessibilityLabel("Check purchase")
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    Text("Billing summary")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Text("Only if support asks")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)

                        Spacer(minLength: DesignSystem.Spacing.xs)

                        Text(billingAccessReportCopiedText)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(billingAccessReportCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.positive)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }

                    Text("Last purchase check: \(supportReportDate(lastSubscriptionAccessRefreshAt))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    VStack(spacing: DesignSystem.Spacing.xs) {
                        Button {
                            copyBillingAccessReport()
                        } label: {
                            premiumSubscriptionActionLabel("Copy summary", icon: "doc.on.clipboard")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Copy billing summary")

                        ShareLink(item: billingAccessReport) {
                            premiumSubscriptionActionLabel("Share summary", icon: "square.and.arrow.up")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Share billing summary")

                        Link(destination: billingSupportMailURL) {
                            premiumSubscriptionActionLabel("Billing support", icon: "envelope.badge.shield.half.filled")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Contact billing support")
                    }
                }
            }
            .padding(.top, DesignSystem.Spacing.xs)
        } label: {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "creditcard")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Subscription")
                        .font(DesignSystem.Typography.buttonSmall)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(premiumManager.isPremium ? "Active" : "Free plan")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(billingSupportDetailsExpanded ? "Hide" : (premiumManager.isPremium ? "Manage" : "View"))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, 12)
        }
        .tint(DesignSystem.Colors.textSecondary)
    }

    private func premiumSubscriptionActionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 18)

            Text(title)
                .font(DesignSystem.Typography.buttonSmall)
                .lineLimit(1)
                .minimumScaleFactor(0.74)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
    }

    private var premiumProtectionSetupPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text(premiumProtectionSetupTitle)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(premiumProtectionSetupSummary)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            premiumProtectionActionButton(
                title: premiumProtectionPrimaryActionTitle,
                icon: premiumProtectionPrimaryActionIcon,
                filled: true
            ) {
                runPremiumProtectionPrimaryAction()
            }

            DisclosureGroup(isExpanded: $premiumProtectionDetailsExpanded) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        premiumProtectionMetricChip(
                            icon: supabaseManager.isAuthenticated ? ReFocusIconography.Premium.accountConnected : ReFocusIconography.Premium.accountNeeded,
                            title: "Account",
                            status: supabaseManager.isAuthenticated ? "On" : "Setup",
                            color: supabaseManager.isAuthenticated ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                        )

                        premiumProtectionMetricChip(
                            icon: connectedDevicesIcon,
                            title: "Device",
                            status: deviceRegistry.hasRecentlySeenOtherDevice ? "Seen" : "Needed",
                            color: deviceRegistry.hasRecentlySeenOtherDevice ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                        )

                        premiumProtectionMetricChip(
                            icon: websitePolicyIcon,
                            title: "Sites",
                            status: websitePolicyStatus,
                            color: websitePolicyColor
                        )
                    }

                    premiumProtectionStep(
                        icon: supabaseManager.isAuthenticated ? ReFocusIconography.Website.syncMatched : ReFocusIconography.Premium.accountNeeded,
                        title: "Apple account",
                        detail: supabaseManager.isAuthenticated
                            ? "Signed in on \(connectedDevicesCurrentDeviceNoun)."
                            : "Sign in with Apple before Mac and iPhone can share saved sites.",
                        status: supabaseManager.isAuthenticated ? "Connected" : "Needed",
                        color: supabaseManager.isAuthenticated ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                    )

                    premiumProtectionStep(
                        icon: deviceRegistry.currentDeviceIsRegistered ? "checkmark.circle.fill" : "plus.circle.fill",
                        title: connectedDevicesCurrentDeviceNoun,
                        detail: currentDevicePairingDetail,
                        status: deviceRegistry.currentDeviceIsRegistered ? "On" : "Save",
                        color: deviceRegistry.currentDeviceIsRegistered ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                    )

                    premiumProtectionStep(
                        icon: connectedDevicesIcon,
                        title: connectedDevicesOtherDeviceLabel,
                        detail: otherDevicePairingDetail,
                        status: connectedDevicesReadinessStatus,
                        color: connectedDevicesReadinessColor
                    )

                    premiumProtectionStep(
                        icon: websitePolicyIcon,
                        title: "Saved sites",
                        detail: websitePolicyDetail,
                        status: websitePolicyStatus,
                        color: websitePolicyColor
                    )

                    #if os(iOS)
                    premiumProtectionStep(
                        icon: blockEnforcementManager.isScreenTimeAuthorized ? "checkmark.shield.fill" : "lock.shield",
                        title: "Screen Time",
                        detail: blockEnforcementManager.isScreenTimeAuthorized
                            ? "Screen Time is allowed for app and category blocking."
                            : "Turn on Screen Time before apps can block here.",
                        status: blockEnforcementManager.isScreenTimeAuthorized ? "On" : "Needed",
                        color: blockEnforcementManager.isScreenTimeAuthorized ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                    )

                    premiumProtectionStep(
                        icon: contentBlocker.isEnabled ? "safari.fill" : "safari",
                        title: "Safari blocker",
                        detail: contentBlocker.isEnabled
                            ? "Safari can use ReFocus website rules."
                            : "Turn on Safari before saved sites can block here.",
                        status: contentBlocker.isEnabled ? "On" : "Settings",
                        color: contentBlocker.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                    )
                    #endif

                    #if os(macOS)
                    premiumProtectionStep(
                        icon: macAppBlocker.hasAccessibilityPermission ? "checkmark.shield.fill" : "hand.raised.fill",
                        title: "Accessibility",
                        detail: macAppBlocker.hasAccessibilityPermission
                            ? "Accessibility is allowed for Mac app blocking."
                            : "Turn on Accessibility before Mac apps can close here.",
                        status: macAppBlocker.hasAccessibilityPermission ? "On" : "Needed",
                        color: macAppBlocker.hasAccessibilityPermission ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                    )

                    premiumProtectionStep(
                        icon: networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : "network",
                        title: "Mac",
                        detail: networkManager.isEnabled
                            ? macPremiumNetworkFilterDetail
                            : "Turn on Mac to block sites.",
                        status: networkManager.isEnabled ? "On" : networkManager.status,
                        color: networkManager.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                    )
                    #endif

                    premiumProtectionActionButton(
                        title: "Check blocking",
                        icon: ReFocusIconography.Premium.diagnostics,
                        filled: false
                    ) {
                        showingProtectionDiagnostics = true
                    }
                }
                .padding(.top, DesignSystem.Spacing.xs)
            } label: {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 18)

                    Text("Help")
                        .font(DesignSystem.Typography.buttonSmall)

                    Spacer()

                    Text(premiumProtectionDetailsExpanded ? "Hide" : "Show")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                }
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundSubtle)
                }
            }
            .tint(DesignSystem.Colors.textSecondary)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(AppTheme.cardBackground)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func premiumProtectionMetricChip(icon: String, title: String, status: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(color)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(AppTheme.textMuted)
                    .lineLimit(1)
                Text(status)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 9)
                .fill(AppTheme.elevatedBackground)
        }
    }

    private func premiumProtectionStep(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 24, height: 24)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background {
                    Capsule()
                        .fill(color.opacity(0.12))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(status), \(detail)")
    }

    private func premiumProtectionActionButton(
        title: String,
        icon: String,
        filled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(DesignSystem.Typography.buttonSmall)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .padding(.horizontal, 10)
                .foregroundStyle(filled ? DesignSystem.Colors.background : DesignSystem.Colors.accent)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(filled ? DesignSystem.Colors.accent : DesignSystem.Colors.accent.opacity(0.12))
                }
        }
        .buttonStyle(.plain)
    }

    private var premiumProtectionSetupTitle: String {
        if premiumProtectionSetupIsComplete {
            return "Mac and iPhone"
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites"
        }

        #if os(macOS)
        if macBlockingNeedsSignedBuild {
            return "Chrome not blocked"
        }
        #endif

        return "Saved sites"
    }

    private var premiumProtectionReadyCount: Int {
        var count = 0
        if supabaseManager.isAuthenticated { count += 1 }
        if deviceRegistry.currentDeviceIsRegistered { count += 1 }
        if deviceRegistry.hasRecentlySeenOtherDevice { count += 1 }
        if websitePolicyProofIsReady { count += 1 }

        #if os(iOS)
        if blockEnforcementManager.isScreenTimeAuthorized { count += 1 }
        if contentBlocker.isEnabled { count += 1 }
        #elseif os(macOS)
        if macAppBlocker.hasAccessibilityPermission { count += 1 }
        if networkManager.isEnabled { count += 1 }
        #endif

        return count
    }

    private var premiumProtectionTotalCount: Int { 6 }

    private var premiumProtectionSetupIsComplete: Bool {
        premiumProtectionReadyCount == premiumProtectionTotalCount
    }

    private var premiumProtectionSetupSummary: String {
        if premiumProtectionSetupIsComplete {
            return "Saved sites."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once. Saved sites on Mac and iPhone."
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Save on \(connectedDevicesCurrentDeviceNoun)."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        #if os(macOS)
        if macBlockingNeedsSignedBuild {
            return "Chrome still opens."
        }
        #endif

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return connectedDevicesUpdateOtherDeviceDetail
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            return "Saving your latest sites."
        }

        if !websitePolicyProofIsReady {
            return "Check saved sites on Mac and iPhone."
        }

        #if os(iOS)
        if !blockEnforcementManager.isScreenTimeAuthorized {
            return "Turn on Screen Time permission for app blocking."
        }

        if !contentBlocker.isEnabled {
            return "Turn on Safari for saved sites."
        }
        #elseif os(macOS)
        if !macAppBlocker.hasAccessibilityPermission {
            return "Allow Accessibility so ReFocus can close blocked Mac apps."
        }

        if !networkManager.isEnabled {
            return "Turn on Mac."
        }
        #endif

        return "Start one focus session and try a saved site."
    }

    private var premiumProtectionPrimaryActionTitle: String {
        if !supabaseManager.isAuthenticated { return "Sign in with Apple" }
        if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }

        #if os(macOS)
        if macBlockingNeedsSignedBuild { return "Set up Mac" }
        #endif

        if !deviceRegistry.hasRecentlySeenOtherDevice { return openOtherDeviceSetupTitle }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Save sites" }
        if !websitePolicyProofIsReady { return "Check sites" }

        #if os(iOS)
        if !blockEnforcementManager.isScreenTimeAuthorized { return "Turn on Screen Time" }
        if !contentBlocker.isEnabled { return "Turn on Safari" }
        #elseif os(macOS)
        if !macAppBlocker.hasAccessibilityPermission { return "Allow Mac access" }
        if !networkManager.isEnabled { return "Turn on Mac" }
        #endif

        return "Start Focus"
    }

    private var openOtherDeviceSetupTitle: String {
        return "Open \(connectedDevicesOtherDeviceLabel)"
    }

    private var premiumProtectionPrimaryActionIcon: String {
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if !deviceRegistry.currentDeviceIsRegistered { return "plus.circle.fill" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "plus" }

        #if os(macOS)
        if macBlockingNeedsSignedBuild { return ReFocusIconography.Premium.diagnostics }
        #endif

        if !deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.devicePair }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "exclamationmark.circle" }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return ReFocusIconography.Premium.syncRetry }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "arrow.triangle.2.circlepath" }
        if !websitePolicyProofIsReady { return ReFocusIconography.Website.proofRun }

        #if os(iOS)
        if !blockEnforcementManager.isScreenTimeAuthorized { return "lock.shield" }
        if !contentBlocker.isEnabled { return "safari" }
        #elseif os(macOS)
        if !macAppBlocker.hasAccessibilityPermission { return "hand.raised.fill" }
        if !networkManager.isEnabled { return "network" }
        #endif

        return "arrow.clockwise"
    }

    private func runPremiumProtectionPrimaryAction() {
        if !supabaseManager.isAuthenticated {
            showingSyncSignIn = true
            return
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            Task {
                try? await deviceRegistry.registerCurrentDevice()
                await refreshDeviceRegistryForSettings()
            }
            return
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            openFirstProtectedSetupFromSettings()
            return
        }

        #if os(macOS)
        if macBlockingNeedsSignedBuild {
            refreshProtectionDiagnostics()
            showingProtectionDiagnostics = true
            return
        }
        #endif

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            showingConnectedDevicesRoutePanel = true
            Task {
                await refreshDeviceRegistryForSettings()
            }
            return
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            Task {
                await reconcileWebsitePolicyMismatchFromSettings()
                refreshProtectionDiagnostics()
                openConnectedDeviceWebsiteSetup()
            }
            return
        }

        if !websitePolicyProofIsReady {
            openFirstProtectedSetupFromSettings()
            return
        }

        if hasPolicySyncFailure || hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            Task {
                await retryReadinessSync()
                refreshProtectionDiagnostics()
            }
            return
        }

        if !websitePolicyProofIsReady {
            openFirstProtectedSetupFromSettings()
            return
        }

        #if os(iOS)
        if !blockEnforcementManager.isScreenTimeAuthorized {
            Task {
                try? await blockEnforcementManager.requestScreenTimeAuthorization()
            }
            return
        }

        if !contentBlocker.isEnabled {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            return
        }
        #elseif os(macOS)
        if !macAppBlocker.hasAccessibilityPermission {
            macAppBlocker.requestAccessibilityPermission()
            macAppBlocker.openAccessibilityPreferences()
            return
        }

        if !networkManager.isEnabled {
            turnOnMacWebsiteFilterFromSettings()
            return
        }
        #endif

        refreshProtectionDiagnostics()
        showingProtectionDiagnostics = true
    }

    #if os(macOS)
    private func openMacWebsiteProtectionSettingsFromSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
        }
    }
    #endif

    private func turnOnMacWebsiteFilterFromSettings() {
        #if os(macOS)
        if macBlockingNeedsSignedBuild {
            copyMacSignedBuildFixReport()
            refreshProtectionDiagnostics()
            showingProtectionDiagnostics = true
            return
        }

        networkManager.updateBlockedDomains(websiteSyncManager.domains)

        Task {
            let didEnable = await networkManager.enableFilterAndWait(domains: websiteSyncManager.domains)
            await networkManager.loadFilterConfiguration()

            if !didEnable || !networkManager.isEnabled {
                if macBlockingNeedsSignedBuild {
                    showingProtectionDiagnostics = true
                } else {
                    openMacWebsiteProtectionSettingsFromSettings()
                }
                return
            }

            refreshProtectionDiagnostics()
        }
        #else
        refreshProtectionDiagnostics()
        #endif
    }

    private func openFirstProtectedSetupFromSettings() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.screen: "first-session-setup"
            ]
        )
    }

    // MARK: - More Focus Tools

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("More focus tools")
                .sectionHeader()

            VStack(spacing: DesignSystem.Spacing.xs) {
                // Session Lock
                SettingRow(
                    icon: premiumManager.isStrictModeEnabled ? "lock.fill" : "lock.open",
                    iconColor: accent,
                    title: "Session Lock",
                    subtitle: premiumManager.isStrictModeEnabled
                        ? "\(hardModeManager.config.minimumCommitmentMinutes)min commitment"
                        : "Lock focus sessions",
                    showPremiumBadge: !premiumManager.isPremium
                ) {
                    if premiumManager.isPremium {
                        Toggle("", isOn: Binding(
                            get: { premiumManager.isStrictModeEnabled },
                            set: { _ in premiumManager.toggleStrictMode() }
                        ))
                        .tint(accent)
                        .labelsHidden()
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .onTapGesture {
                    if premiumManager.isPremium {
                        showingHardModeSettings = true
                    } else {
                        showingPaywall = true
                    }
                }

                // Guard times
                SettingRow(
                    icon: regretManager.config.isEnabled ? ReFocusIconography.Website.platformPrepared : "shield",
                    iconColor: accent,
                    title: "Guard times",
                    subtitle: regretManager.config.isEnabled
                        ? "\(regretManager.config.enabledWindows.count) guard time\(regretManager.config.enabledWindows.count == 1 ? "" : "s")"
                        : "Late night and after-focus blocks",
                    showPremiumBadge: !premiumManager.isPremium
                ) {
                    if premiumManager.isPremium {
                        Toggle("", isOn: Binding(
                            get: { regretManager.config.isEnabled },
                            set: { newValue in
                                regretManager.config.isEnabled = newValue
                                regretManager.checkProtection()
                            }
                        ))
                        .tint(accent)
                        .labelsHidden()
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .onTapGesture {
                    if premiumManager.isPremium {
                        showingRegretPreventionSettings = true
                    } else {
                        showingPaywall = true
                    }
                }
            }
        }
    }

    // MARK: - Account Section

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            if shouldShowSettingsDeviceSyncSection {
                deviceSyncSection
            }

            dataPrivacyExportPanel

            deleteAccountPanel
        }
    }

    private var shouldShowSettingsDeviceSyncSection: Bool {
        premiumManager.isPremium && supabaseManager.isAuthenticated
    }

    private var deviceSyncSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack {
                Text("Mac and iPhone")
                    .sectionHeader()

                Text("Active")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background {
                        Capsule()
                            .fill(accent)
                    }
            }

            HStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: syncStatusIcon)
                    .font(.system(size: 20))
                    .foregroundStyle(syncStatusColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(syncStatusTitle)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(syncStatusSubtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
                    Button("Retry") {
                        Task {
                            await retryReadinessSync()
                        }
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background {
                        Capsule()
                            .fill(AppTheme.elevatedBackground)
                    }
                }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.cardBackground)
            }

            if let error = supabaseManager.authError {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.warning)
            }

            if !shouldPrioritizeConnectedDevicesRoutePanel {
                connectedDevicesPanel
            }
        }
    }

    private var dataPrivacyExportPanel: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .frame(width: 32, height: 32)
                    .background {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(DesignSystem.Colors.accent.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Data & privacy")
                        .sectionHeader()

                    Text("Export data or reset local picks")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Button {
                    copyPrivacyDataExport()
                } label: {
                    Text(dataPrivacyExportCopiedAt == nil ? "Copy" : "Copied")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(dataPrivacyExportCopiedAt == nil ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.success)
                        .lineLimit(1)
                        .minimumScaleFactor(0.74)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.backgroundSubtle)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy data export")
            }
            .padding(DesignSystem.Spacing.md)

            Divider()
                .overlay(DesignSystem.Colors.borderSubtle)
                .padding(.leading, 58)

            DisclosureGroup(isExpanded: $dataPrivacyDetailsExpanded) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    HStack(spacing: DesignSystem.Spacing.sm) {
                        privacyExportMetric(
                            icon: ReFocusIconography.Website.policy,
                            title: "Sites",
                            value: "\(websiteSyncManager.blockedWebsites.count)"
                        )

                        privacyExportMetric(
                            icon: "rectangle.3.group",
                            title: "Modes",
                            value: "\(modeSyncManager.focusModes.count)"
                        )

                        privacyExportMetric(
                            icon: "calendar",
                            title: "Plans",
                            value: "\(scheduleSyncManager.schedules.count)"
                        )
                    }

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        HStack(spacing: DesignSystem.Spacing.xs) {
                            Text("Local apps")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(DesignSystem.Colors.success)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background {
                                    Capsule()
                                        .fill(DesignSystem.Colors.success.opacity(0.12))
                                }

                            Text("Apps stay on each device.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Text("The export includes saved sites, routines, schedules, activity history, device check-ins, and save times.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(DesignSystem.Spacing.sm)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }

                    HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Local protection reset")
                                .font(DesignSystem.Typography.captionMedium)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)

                            Text(localProtectionResetDetailText)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: DesignSystem.Spacing.sm)

                        Text(localProtectionResetStatusText)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(localProtectionDataResetAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .padding(DesignSystem.Spacing.sm)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }

                    HStack(spacing: DesignSystem.Spacing.sm) {
                        Button {
                            copyPrivacyDataExport()
                        } label: {
                            supportReportActionLabel("Copy data export", icon: "doc.on.doc")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Copy data export")

                        ShareLink(item: privacyDataExport) {
                            supportReportActionLabel("Share data export", icon: "square.and.arrow.up")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Share data export")
                    }

                    Button {
                        showingLocalProtectionResetConfirmation = true
                    } label: {
                        supportReportActionLabel("Reset app picks", icon: "eraser")
                    }
                    .buttonStyle(.plain)
                    .disabled(localProtectionSelectionCount == 0)
                    .accessibilityLabel("Reset app picks")
                }
                .padding(.top, DesignSystem.Spacing.xs)
            } label: {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(width: 30, height: 30)

                    Text("Privacy details")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Spacer(minLength: DesignSystem.Spacing.xs)

                    Text(dataPrivacyDetailsExpanded ? "Hide" : "Open")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
            }
            .tint(DesignSystem.Colors.textSecondary)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, 12)
        }
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func privacyExportMetric(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                Text(value)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 9)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
    }

    @ViewBuilder
    private var deleteAccountPanel: some View {
        if supabaseManager.isAuthenticated {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack(spacing: DesignSystem.Spacing.md) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.destructive)
                        .frame(width: 30, height: 30)
                        .background {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(DesignSystem.Colors.destructive.opacity(0.12))
                        }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Delete account")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)

                        Text("Permanently remove your synced ReFocus data from this account. App Store subscription cancellation stays in Apple's subscription settings.")
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Button {
                        showingDeleteAccountConfirmation = true
                    } label: {
                        if isDeletingAccount {
                            ProgressView()
                                .controlSize(.small)
                                .frame(width: 68)
                        } else {
                            Text("Delete")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(DesignSystem.Colors.destructive)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                        }
                    }
                    .buttonStyle(.plain)
                    .background {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(DesignSystem.Colors.destructive.opacity(0.10))
                    }
                    .disabled(isDeletingAccount)
                }

                if let accountDeletionError {
                    Text(accountDeletionError)
                        .font(.system(size: 11))
                        .foregroundStyle(AppTheme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.cardBackground)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(DesignSystem.Colors.destructive.opacity(0.18), lineWidth: 1)
            }
        }
    }

    private var settingsReadableMaxWidth: CGFloat {
        #if os(macOS)
        if shouldPrioritizeConnectedDevicesRoutePanel || shouldPrioritizePremiumRoutePanel {
            return 940
        }
        return 860
        #else
        return DesignSystem.Sizes.iOSReadableMaxWidth
        #endif
    }

    private var connectedDevicesPanelPadding: CGFloat {
        #if os(macOS)
        return DesignSystem.Spacing.lg
        #else
        return DesignSystem.Spacing.md
        #endif
    }

    private var connectedDevicesPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            connectedDevicesFriendlySummary
            connectedDevicesDetailsDisclosure
        }
        .padding(connectedDevicesPanelPadding)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.cardBackground)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var connectedDevicesFriendlySummary: some View {
        #if os(iOS)
        connectedDevicesFriendlySummaryStacked
        #elseif os(macOS)
        ViewThatFits(in: .horizontal) {
            connectedDevicesFriendlySummaryWide
            connectedDevicesFriendlySummaryStacked
        }
        #endif
    }

    private var connectedDevicesFriendlySummaryWide: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            if connectedDevicesShouldShowSummaryMark {
                connectedDevicesSummaryMark(size: 46)
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                connectedDevicesEyebrow

                Text(connectedDevicesFriendlyTitle)
                    .font(.system(size: 25, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)

                Text(connectedDevicesFriendlySubtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                connectedDevicesFirstViewportDeviceRows
                    .padding(.top, 2)
            }
            .layoutPriority(1)

            connectedDevicesPrimaryActions
        }
    }

    private var connectedDevicesFriendlySummaryStacked: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                if connectedDevicesShouldShowSummaryMark {
                    connectedDevicesSummaryMark(size: 42)
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    connectedDevicesEyebrow

                    Text(connectedDevicesFriendlyTitle)
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)

                    Text(connectedDevicesFriendlySubtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            connectedDevicesFirstViewportDeviceRows

            connectedDevicesPrimaryActions
        }
    }

    private var connectedDevicesEyebrow: some View {
        Text(connectedDevicesEyebrowText)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(DesignSystem.Colors.accentMuted)
    }

    private var connectedDevicesEyebrowText: String {
        return "Saved sites"
    }

    @ViewBuilder
    private func connectedDevicesSummaryMark(size: CGFloat) -> some View {
        if connectedDevicesSavedSiteDomains.isEmpty {
            ReFocusLinkMark(size: size, tone: connectedDevicesLinkTone, kind: .websiteList)
        } else {
            WebsiteFaviconStack(
                domains: connectedDevicesSavedSiteDomains,
                maxVisible: 3,
                size: size,
                style: .bare
            )
        }
    }

    private var connectedDevicesShouldShowSummaryMark: Bool {
        false
    }

    private var connectedDevicesPrimaryActions: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Button {
                runConnectedDevicePairingHandoffNextStep()
            } label: {
                Text(connectedDevicesFriendlyPrimaryActionTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(connectedDevicesFriendlyPrimaryActionTitle)
            .disabled(isReadinessSyncing)

        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var connectedDevicesFirstViewportDeviceRows: some View {
        connectedDevicesSavedSitesAccountRow
    }

    private var connectedDevicesShouldShowListChoicePreview: Bool {
        false
    }

    private var connectedDevicesFirstViewportAccessibilityLabel: String {
        "Saved sites. \(connectedDevicesSavedSitesAccountDetail) \(connectedDevicesSavedSitesAccountStatus)."
    }

    private var connectedDevicesSavedSitesAccountRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            connectedDevicesSavedSitesAccountMark(savedWebsiteDomains: connectedDevicesSavedSiteDomains)
                .frame(width: 44, height: 36, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text("Saved sites")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(connectedDevicesSavedSitesAccountDetail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.80)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(connectedDevicesSavedSitesAccountStatus)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.70)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(AppTheme.elevatedBackground)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(connectedDevicesFirstViewportAccessibilityLabel)
    }

    @ViewBuilder
    private func connectedDevicesSavedSitesAccountMark(savedWebsiteDomains: [String]) -> some View {
        if savedWebsiteDomains.isEmpty {
            ReFocusTargetMark(kind: .websites, size: 30, tint: AppTheme.textSecondary)
        } else {
            WebsiteFaviconStack(
                domains: savedWebsiteDomains,
                maxVisible: 3,
                size: 24,
                spacing: -5,
                style: .bare
            )
            .frame(width: 44, height: 28, alignment: .leading)
        }
    }

    private var connectedDevicesSavedSitesAccountDetail: String {
        if !premiumManager.isPremium {
            return "$99/year. Add sites once."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        if connectedDevicesHasExpectedOtherPolicyMismatch || hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return "Save again."
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            return "Saving."
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Save on \(connectedDevicesCurrentDeviceNoun)."
        }

        if !connectedDevicesHasRecentExpectedOtherDevice {
            return "Check \(connectedDevicesOtherDeviceLabel)."
        }

        return "Ready on Mac and iPhone."
    }

    private var connectedDevicesSavedSitesAccountStatus: String {
        if !premiumManager.isPremium { return "Plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add" }
        if connectedDevicesHasExpectedOtherPolicyMismatch || hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return "Save" }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Saving" }
        if !deviceRegistry.currentDeviceIsRegistered { return "Save" }
        if !connectedDevicesHasRecentExpectedOtherDevice { return "Check" }
        return "Saved"
    }

    private var connectedDevicesListChoicePreview: some View {
        VStack(spacing: DesignSystem.Spacing.xs) {
            connectedDevicesListChoiceRow(
                title: connectedDevicesCurrentDeviceLabel,
                detail: connectedDevicesCurrentPolicySiteCountText,
                status: "Current"
            ) {
                if websiteSyncManager.domains.isEmpty {
                    ReFocusTargetMark(kind: .websites, size: 28, tint: AppTheme.textSecondary)
                } else {
                    WebsiteFaviconStack(
                        domains: websiteSyncManager.domains.sorted(),
                        maxVisible: 3,
                        size: 24,
                        spacing: -5,
                        style: .bare
                    )
                    .frame(width: 72, height: 28, alignment: .leading)
                }
            }

            connectedDevicesListChoiceRow(
                title: connectedDevicesMismatchedDeviceTitle,
                detail: connectedDevicesMismatchedPolicySiteCountText,
                status: "Check"
            ) {
                connectedDeviceRowMark(
                    icon: connectedDevicesMismatchedDeviceIcon,
                    color: AppTheme.textSecondary
                )
            }
        }
        .padding(8)
        .frame(maxWidth: 420, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(AppTheme.elevatedBackground.opacity(0.72))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(connectedDevicesKeepCurrentListTitle). \(connectedDevicesCurrentDeviceLabel): \(connectedDevicesCurrentPolicySiteCountText). \(connectedDevicesMismatchedDeviceTitle): \(connectedDevicesMismatchedPolicySiteCountText).")
    }

    private func connectedDevicesListChoiceRow<Icon: View>(
        title: String,
        detail: String,
        status: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: 9) {
            icon()
                .frame(width: 42, height: 28, alignment: .leading)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background {
                    Capsule()
                        .fill(AppTheme.cardBackground)
                }
        }
        .frame(minHeight: 34)
    }

    private func connectedDevicesFirstViewportDeviceRow(
        title: String,
        status: String,
        icon: String,
        savedWebsiteDomains: [String] = []
    ) -> some View {
        HStack(spacing: 8) {
            if savedWebsiteDomains.isEmpty {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(width: 20, height: 20)
            } else {
                WebsiteFaviconStack(
                    domains: savedWebsiteDomains,
                    maxVisible: 3,
                    size: 22,
                    spacing: -5,
                    style: .bare
                )
                .frame(width: 68, height: 24, alignment: .leading)
            }

            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 36)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(AppTheme.elevatedBackground)
        }
    }

    private var connectedDevicesLinkedRows: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignSystem.Spacing.xs) {
                connectedDevicesCurrentDeviceRow
                connectedDevicesOtherDeviceRow
                connectedDevicesWebsiteRow
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                connectedDevicesCurrentDeviceRow
                connectedDevicesOtherDeviceRow
                connectedDevicesWebsiteRow
            }
        }
    }

    private var connectedDevicesCurrentDeviceRow: some View {
        connectedDeviceFriendlyStatusRow(
            title: connectedDevicesCurrentDeviceLabel,
            detail: connectedDevicesThisDeviceFriendlyDetail,
            status: deviceRegistry.currentDeviceIsRegistered ? "On" : "Save"
        ) {
            connectedDeviceRowMark(
                icon: connectedDevicesCurrentDeviceIcon,
                color: AppTheme.textSecondary
            )
        }
    }

    private var connectedDevicesOtherDeviceRow: some View {
        connectedDeviceFriendlyStatusRow(
            title: connectedDevicesOtherDeviceTitle,
            detail: connectedDevicesOtherDeviceFriendlyDetail,
            status: connectedDevicesOtherDeviceFriendlyStatus
        ) {
            connectedDeviceRowMark(
                icon: connectedDevicesOtherDeviceIcon,
                color: AppTheme.textSecondary
            )
        }
    }

    private var connectedDevicesWebsiteRow: some View {
        connectedDeviceFriendlyStatusRow(
            title: "Sites",
            detail: connectedDevicesWebsiteFriendlyDetail,
            status: connectedDevicesWebsiteFriendlyStatus
        ) {
            if connectedDevicesSavedSiteDomains.isEmpty {
                ReFocusTargetMark(kind: .websites, size: 30, tint: AppTheme.textSecondary)
            } else {
                WebsiteFaviconStack(
                    domains: connectedDevicesSavedSiteDomains,
                    maxVisible: 1,
                    size: 28,
                    spacing: 5,
                    style: .bare
                )
                .frame(width: 52, height: 34, alignment: .leading)
            }
        }
    }

    private var connectedDevicesDetailsDisclosure: some View {
        DisclosureGroup(isExpanded: $connectedDeviceDetailsExpanded) {
            VStack(spacing: DesignSystem.Spacing.xs) {
                connectedDevicesLinkedRows

                if deviceRegistry.devices.isEmpty {
                    devicePlaceholderRow
                } else {
                    ForEach(Array(deviceRegistry.devices.prefix(4))) { device in
                        deviceRegistryRow(device)
                    }
                }

                connectedDeviceSupportSection
            }
            .padding(.top, DesignSystem.Spacing.xs)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Text("Details")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(connectedDeviceDetailsExpanded ? "Hide" : "Mac and iPhone")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
        .tint(DesignSystem.Colors.accentMuted)
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(AppTheme.elevatedBackground)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func connectedDeviceFriendlyStatusRow<Icon: View>(
        title: String,
        detail: String,
        status: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            icon()
                .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(AppTheme.elevatedBackground)
        }
    }

    private var connectedDeviceSupportSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            HStack(spacing: DesignSystem.Spacing.xs) {
                Button {
                    showingProtectionDiagnostics = true
                } label: {
                    connectedDeviceSupportActionLabel("Check blocking", icon: ReFocusIconography.Premium.diagnostics)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Check blocking")

                Menu {
                    Button {
                        copyConnectedDevicePairingProof()
                    } label: {
                        connectedDevicePairingProofActionLabel("Copy summary", icon: ReFocusIconography.Premium.receiptCopy)
                    }

                    ShareLink(item: connectedDevicePairingProofReport) {
                        connectedDevicePairingProofActionLabel("Share summary", icon: ReFocusIconography.Premium.receiptShare)
                    }
                } label: {
                    connectedDeviceSupportActionLabel("More", icon: "ellipsis")
                }
                .accessibilityLabel("More connected-device options")
            }

            if connectedDevicePairingProofCopiedAt != nil {
                Text(connectedDevicePairingProofCopiedText)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.info)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
        .padding(.top, 2)
    }

    private func connectedDeviceSupportActionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))

            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .foregroundStyle(AppTheme.textPrimary)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .fill(AppTheme.cardBackground)
        }
    }

    private func connectedDevicePairingProofActionLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
    }

    private var connectedDevicesCurrentDeviceIcon: String {
        #if os(macOS)
        return "laptopcomputer"
        #else
        return "iphone"
        #endif
    }

    private var connectedDevicesOtherDeviceIcon: String {
        connectedDevicesExpectedOtherPlatform == .macos ? "laptopcomputer" : "iphone"
    }

    private var connectedDevicesMismatchedDevice: DeviceInfo? {
        deviceRegistry.recentWebsitePolicyMismatchedDevices
            .filter { $0.platform == connectedDevicesExpectedOtherPlatform }
            .sorted { $0.lastSeenAt > $1.lastSeenAt }
            .first
    }

    private var connectedDevicesHasExpectedOtherPolicyMismatch: Bool {
        connectedDevicesMismatchedDevice != nil
    }

    private var connectedDevicesMismatchedDeviceTitle: String {
        connectedDevicesOtherDeviceLabel
    }

    private var connectedDevicesMismatchedDeviceIcon: String {
        guard let platform = connectedDevicesMismatchedDevice?.platform else {
            return connectedDevicesOtherDeviceIcon
        }

        return platform == .macos ? "laptopcomputer" : "iphone"
    }

    private var connectedDevicesCurrentPolicySiteCountText: String {
        if websiteSyncManager.blockedWebsites.isEmpty {
            return "No sites yet"
        }

        return "Saved here"
    }

    private var connectedDevicesSavedSiteCountText: String {
        let count = websiteSyncManager.blockedWebsites.count
        if count == 0 {
            return "No sites"
        }

        return "Saved"
    }

    private var connectedDevicesMismatchedPolicySiteCountText: String {
        let count = connectedDevicesMismatchedDevice?.websitePolicyDomainCount ?? 0
        if count == 0 {
            return "No sites yet"
        }

        return "Will update"
    }

    private var connectedDevicesKeepCurrentListTitle: String {
        "Save sites"
    }

    private var connectedDevicesKeepCurrentListDetail: String {
        "Save again."
    }

    private var connectedDevicesUpdateOtherDeviceTitle: String {
        "Save sites"
    }

    private var connectedDevicesUpdateOtherDeviceDetail: String {
        "Save again."
    }

    private func connectedDeviceRowMark(icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(color)
            .frame(width: 34, height: 34)
    }

    private var shouldShowConnectedDevicesRoutePanel: Bool {
        showingConnectedDevicesRoutePanel || isConnectedDevicesPreviewRoute
    }

    private var shouldPrioritizeConnectedDevicesRoutePanel: Bool {
        shouldShowConnectedDevicesRoutePanel
    }

    private var shouldPrioritizePremiumRoutePanel: Bool {
        isPremiumSettingsPreviewRoute
    }

    private var isConnectedDevicesPreviewRoute: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "refocus.qa.connectedDevicesPreview")
        #else
        return false
        #endif
    }

    private var isPremiumSettingsPreviewRoute: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "refocus.qa.premiumSettingsPreview")
        #else
        return false
        #endif
    }

    private var connectedDevicesPanelSubtitle: String {
        if !premiumManager.isPremium {
            return "$99/year. Add sites once."
        }
        if deviceRegistry.registryError != nil {
            return "Could not refresh \(connectedDevicesCurrentDeviceNoun)."
        }
        if connectedDevicesHasRecentExpectedOtherDevice {
            return "Ready on Mac and iPhone."
        }
        if connectedDevicesHasAnyExpectedOtherDevice {
            return "Check \(connectedDevicesOtherDeviceLabel)."
        }
        if deviceRegistry.currentDeviceIsRegistered {
            return "Check \(connectedDevicesOtherDeviceLabel)."
        }
        return "Save on \(connectedDevicesCurrentDeviceNoun)."
    }

    private var connectedDevicesFriendlyTitle: String {
        if connectedDevicesHasExpectedOtherPolicyMismatch {
            return "Save sites"
        }

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return "Save sites"
        }

        if !premiumManager.isPremium {
            return "Block sites on Mac and iPhone"
        }

        if deviceRegistry.registryError != nil {
            return "Retry"
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites"
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            return "Saving sites"
        }

        return "Saved sites"
    }

    private var connectedDevicesFriendlySubtitle: String {
        if !premiumManager.isPremium {
            return "$99/year. Add sites once."
        }

        if deviceRegistry.registryError != nil {
            return "ReFocus could not refresh \(connectedDevicesCurrentDeviceNoun). Retry."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        if connectedDevicesHasExpectedOtherPolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return connectedDevicesUpdateOtherDeviceDetail
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            return "Saving."
        }

        if websitePolicyProofIsReady {
            return "Ready on Mac and iPhone."
        }

        if connectedDevicesHasAnyExpectedOtherDevice {
            return "Check \(connectedDevicesOtherDeviceLabel)."
        }

        if deviceRegistry.currentDeviceIsRegistered {
            return "Check \(connectedDevicesOtherDeviceLabel)."
        }

        return "Save on \(connectedDevicesCurrentDeviceNoun)."
    }

    private var connectedDevicesFriendlyPrimaryActionTitle: String {
        if !premiumManager.isPremium { return "See plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites" }
        if connectedDevicesHasExpectedOtherPolicyMismatch { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return connectedDevicesUpdateOtherDeviceTitle }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Save sites" }
        if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }
        if !connectedDevicesHasRecentExpectedOtherDevice { return "Check \(connectedDevicesOtherDeviceLabel)" }
        if !websitePolicyProofIsReady { return "Check sites" }
        return "Start Focus"
    }

    private var connectedDevicesLinkTone: ReFocusLinkMark.Tone {
        return .idle
    }

    private var connectedDevicesSavedSiteDomains: [String] {
        websiteSyncManager.domains.sorted()
    }

    private var connectedDevicesCurrentDeviceFirstViewportStatus: String {
        if !websiteSyncManager.blockedWebsites.isEmpty &&
            (hasPolicySyncFailure || syncCoordinator.syncStatus == .error) {
            return "Saved"
        }

        if deviceRegistry.currentDeviceIsRegistered {
            return "On"
        }

        if deviceRegistry.isRegistering || deviceRegistry.isLoading {
            return "Checking"
        }

        if deviceRegistry.registryError != nil {
            return "Retry"
        }

        return "Save"
    }

    private var connectedDevicesOtherDeviceFirstViewportStatus: String {
        if !websiteSyncManager.blockedWebsites.isEmpty &&
            (hasPolicySyncFailure || syncCoordinator.syncStatus == .error) {
            return "Check"
        }

        if connectedDevicesHasRecentExpectedOtherDevice {
            return "On"
        }

        if connectedDevicesHasAnyExpectedOtherDevice {
            return "Open"
        }

        return "Open"
    }

    private var connectedDevicesOtherDeviceFriendlyStatus: String {
        if !websiteSyncManager.blockedWebsites.isEmpty &&
            (hasPolicySyncFailure || syncCoordinator.syncStatus == .error) {
            return "Check"
        }

        if connectedDevicesHasRecentExpectedOtherDevice {
            return "On"
        }

        if connectedDevicesHasAnyExpectedOtherDevice {
            return "Open"
        }

        return "Open"
    }

    private var connectedDevicesCurrentDeviceNoun: String {
        #if os(macOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var connectedDevicesCurrentDeviceLabel: String {
        connectedDevicesCurrentDeviceNoun
    }

    private var connectedDevicesCurrentDeviceSentenceLabel: String {
        #if os(macOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var connectedDevicesOtherDeviceLabel: String {
        #if os(macOS)
        return "iPhone"
        #else
        return "Mac"
        #endif
    }

    private var connectedDevicesExpectedOtherPlatform: DeviceInfo.Platform {
        #if os(macOS)
        return .ios
        #else
        return .macos
        #endif
    }

    private var connectedDevicesRecentExpectedOtherDevice: DeviceInfo? {
        deviceRegistry.recentOtherDevices
            .filter { $0.platform == connectedDevicesExpectedOtherPlatform }
            .sorted { $0.lastSeenAt > $1.lastSeenAt }
            .first
    }

    private var connectedDevicesExpectedOtherDevice: DeviceInfo? {
        if let recent = connectedDevicesRecentExpectedOtherDevice {
            return recent
        }

        return deviceRegistry.otherDevices
            .filter { $0.platform == connectedDevicesExpectedOtherPlatform }
            .sorted { $0.lastSeenAt > $1.lastSeenAt }
            .first
    }

    private var connectedDevicesHasRecentExpectedOtherDevice: Bool {
        connectedDevicesRecentExpectedOtherDevice != nil
    }

    private var connectedDevicesHasAnyExpectedOtherDevice: Bool {
        connectedDevicesExpectedOtherDevice != nil
    }

    private var connectedDevicesOtherDeviceTitle: String {
        if let device = connectedDevicesExpectedOtherDevice {
            return device.deviceName
        }

        return connectedDevicesOtherDeviceLabel
    }

    private var connectedDevicesThisDeviceFriendlyDetail: String {
        if deviceRegistry.currentDeviceIsRegistered {
            return "Saved on \(connectedDevicesCurrentDeviceNoun)."
        }

        if deviceRegistry.isRegistering || deviceRegistry.isLoading {
            return "Checking \(connectedDevicesCurrentDeviceNoun)."
        }

        if deviceRegistry.registryError != nil {
            return "Tap refresh to try again."
        }

        return "Save on \(connectedDevicesCurrentDeviceNoun)."
    }

    private var connectedDevicesOtherDeviceFriendlyDetail: String {
        if let device = connectedDevicesRecentExpectedOtherDevice {
            return "\(device.deviceName) checked in."
        }

        if let device = connectedDevicesExpectedOtherDevice {
            return "Last seen \(relativeDeviceDate(device.lastSeenAt))."
        }

        if deviceRegistry.hasOtherDevices {
            return "Check \(connectedDevicesOtherDeviceLabel)."
        }

        return "Check \(connectedDevicesOtherDeviceLabel)."
    }

    private var connectedDevicesWebsiteFriendlyStatus: String {
        if websiteSyncManager.blockedWebsites.isEmpty { return "No sites" }
        if connectedDevicesHasExpectedOtherPolicyMismatch { return connectedDevicesSavedSiteCountText }
        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error { return connectedDevicesSavedSiteCountText }
        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced { return "Saving" }
        return connectedDevicesSavedSiteCountText
    }

    private var connectedDevicesWebsiteFriendlyDetail: String {
        if connectedDevicesHasExpectedOtherPolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {
            return connectedDevicesUpdateOtherDeviceDetail
        }

        if websitePolicyProofIsReady {
            return "Ready on Mac and iPhone."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        if hasPolicySyncPending || syncCoordinator.syncStatus != .synced {
            return "Saving."
        }

        return "Check \(connectedDevicesOtherDeviceLabel)."
    }

    private var connectedDevicePairingProofCopiedText: String {
        guard let connectedDevicePairingProofCopiedAt else {
            return "Copy when needed"
        }

        return "Copied \(relativeDeviceDate(connectedDevicePairingProofCopiedAt))"
    }

    private var connectedDeviceRealtimeProofDetail: String {
        if syncCoordinator.syncStatus == .synced {
            return "Latest changes are saved for this account."
        }

        if syncCoordinator.syncStatus == .error {
            return "Saving needs another try."
        }

        if syncCoordinator.syncStatus == .connecting {
            return "Still saving sites."
        }

        return "Yearly plan keeps sites on Mac and iPhone."
    }

    private var connectedDeviceSavingStatus: String {
        if syncCoordinator.syncStatus == .synced { return "Saved" }
        if syncCoordinator.syncStatus == .error { return "Update" }
        if syncCoordinator.syncStatus == .connecting { return "Saving" }
        return "Plan"
    }

    private var connectedDeviceWebsitePolicyProofStatus: String {
        if connectedDevicesHasExpectedOtherPolicyMismatch { return "Choose" }
        if deviceRegistry.hasRecentWebsitePolicyUnknown { return "Check" }
        if websiteSyncManager.blockedWebsites.isEmpty { return "Add" }
        return "Save"
    }

    private var connectedDevicePairingProofReport: String {
        [
            "ReFocus Device Summary",
            "Generated: \(supportReportDate(Date()))",
            "Support ID: \(supportPublicIdentifier)",
            "Plan: \(premiumManager.isPremium ? "active" : "inactive")",
            "Account: \(supabaseManager.isAuthenticated ? "connected" : "not connected")",
            "Current device registered: \(deviceRegistry.currentDeviceIsRegistered ? "yes" : "no")",
            "Connected devices: \(deviceRegistry.devices.count)",
            "Recent paired device: \(deviceRegistry.hasRecentlySeenOtherDevice ? "yes" : "no")",
            "Account updates: \(syncCoordinator.syncStatus.rawValue)",
            "Saved-sites fingerprint: \(currentWebsitePolicyFingerprintSummary)",
            "Paired saved sites: \(pairedWebsitePolicySummary)",
            "Saved sites matched: \(websitePolicyProofIsReady ? "yes" : "no")",
            "Last website sync: \(supportReportDate(websiteSyncManager.lastSyncedAt))",
            "Current-device registry refresh: \(supportReportDate(deviceRegistry.lastRegisteredAt))",
            "Live blocking check: not finished on signed devices",
            "",
            "Privacy: this report uses device status, counts, and fingerprint prefixes. It does not include raw website domains or local app selections."
        ].joined(separator: "\n")
    }

    private var currentWebsitePolicyFingerprintSummary: String {
        let count = websiteSyncManager.blockedWebsites.count
        if count == 0 {
            return "empty policy (0 domains)"
        }

        return "\(count) domains, \(websiteSyncManager.currentPolicyFingerprintPrefix)"
    }

    private var pairedWebsitePolicySummary: String {
        if let matched = deviceRegistry.mostRecentWebsitePolicyMatchedDevice {
            return "\(matched.deviceName) matched \(devicePolicyFingerprintSummary(matched))"
        }

        if let mismatched = deviceRegistry.recentWebsitePolicyMismatchedDevices.sorted(by: { $0.lastSeenAt > $1.lastSeenAt }).first {
            return "\(mismatched.deviceName) differs with \(devicePolicyFingerprintSummary(mismatched))"
        }

        if let unknown = deviceRegistry.recentWebsitePolicyUnknownDevices.sorted(by: { $0.lastSeenAt > $1.lastSeenAt }).first {
            return "\(unknown.deviceName) has not reported a website policy fingerprint"
        }

        if let stale = deviceRegistry.mostRecentOtherDevice {
            return "\(stale.deviceName) is stale; last seen \(relativeDeviceDate(stale.lastSeenAt))"
        }

        return "no paired device reported"
    }

    private func devicePolicyFingerprintSummary(_ device: DeviceInfo) -> String {
        guard let count = device.websitePolicyDomainCount,
              let fingerprint = device.websitePolicyFingerprint else {
            return "no fingerprint"
        }

        return "\(count) domains, \(String(fingerprint.prefix(8)).uppercased())"
    }

    private var currentDevicePairingDetail: String {
        if deviceRegistry.currentDeviceIsRegistered {
            return "Saved on \(connectedDevicesCurrentDeviceNoun)."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in before saving sites."
        }

        return "Add \(connectedDevicesCurrentDeviceNoun)."
    }

    private var otherDevicePairingDetail: String {
        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "\(connectedDevicesOtherDeviceLabel) is ready."
        }

        if deviceRegistry.hasOtherDevices {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel) to refresh."
        }

        return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
    }

    private var websiteSyncPairingDetail: String {
        if websitePolicyProofIsReady {
            return "Saved sites on Mac and iPhone."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        return "Save sites for Mac and iPhone."
    }

    private var devicePlaceholderRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ProgressView()
                .controlSize(.small)
            Text("Checking \(connectedDevicesCurrentDeviceNoun)")
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.textMuted)
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func deviceRegistryRow(_ device: DeviceInfo) -> some View {
        let isCurrentDevice = device.deviceId == DeviceInfo.currentDeviceId
        let isRemoving = deviceRegistry.deviceIdBeingRemoved == device.deviceId

        return HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: device.platform == .ios ? "iphone" : "laptopcomputer")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isCurrentDevice ? DesignSystem.Colors.info : AppTheme.textSecondary)
                .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(device.deviceName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)

                    if isCurrentDevice {
                        Text(connectedDevicesCurrentDeviceNoun)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.info)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.info.opacity(0.12))
                            }
                    }
                }

                Text("\(devicePlatformLabel(device.platform))\(device.osVersion.map { " \($0)" } ?? "") - last seen \(relativeDeviceDate(device.lastSeenAt))")
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(deviceWebsitePolicyDetail(device))
                    .font(.system(size: 10))
                    .foregroundStyle(deviceWebsitePolicyColor(device))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer()

            if !isCurrentDevice {
                Button {
                    devicePendingRemoval = device
                } label: {
                    Image(systemName: isRemoving ? "hourglass" : "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.destructive)
                        .frame(width: 24, height: 24)
                        .background {
                            Circle()
                                .fill(DesignSystem.Colors.destructive.opacity(0.12))
                        }
                }
                .buttonStyle(.plain)
                .disabled(isRemoving)
                .accessibilityLabel("Remove \(device.deviceName)")
            }
        }
        .padding(.vertical, 3)
    }

    private var deviceRemovalTitle: String {
        guard let device = devicePendingRemoval else {
            return "Remove device?"
        }

        return "Remove \(device.deviceName)?"
    }

    private var deviceRemovalMessage: String {
        guard let device = devicePendingRemoval else {
            return "\(connectedDevicesCurrentDeviceNoun) will be removed from your connected-device list."
        }

        return "ReFocus will remove \(device.deviceName) from this account's connected-device list. The app on that device can register again after signing in."
    }

    private var deviceRemovalConfirmationBinding: Binding<Bool> {
        Binding(
            get: { devicePendingRemoval != nil },
            set: { isPresented in
                if !isPresented {
                    devicePendingRemoval = nil
                }
            }
        )
    }

    private func removeConnectedDevice(_ device: DeviceInfo) async {
        defer { devicePendingRemoval = nil }
        try? await deviceRegistry.removeDevice(device)
    }

    private func deleteCurrentAccount() async {
        guard !isDeletingAccount else { return }

        isDeletingAccount = true
        accountDeletionError = nil
        defer { isDeletingAccount = false }

        do {
            await syncCoordinator.unsubscribeAll()
            try await supabaseManager.deleteAccount()
            deviceRegistry.clearLocalState()
        } catch {
            accountDeletionError = error.localizedDescription
        }
    }

    private func devicePlatformLabel(_ platform: DeviceInfo.Platform) -> String {
        switch platform {
        case .ios:
            return "iOS"
        case .macos:
            return "macOS"
        }
    }

    private func deviceWebsitePolicyDetail(_ device: DeviceInfo) -> String {
        guard device.hasWebsitePolicySnapshot else {
            return "Open ReFocus to refresh."
        }

        if device.deviceId != DeviceInfo.currentDeviceId && deviceRegistry.websitePolicyMatches(device) {
            return "Saved on Mac and iPhone."
        }

        if device.deviceId != DeviceInfo.currentDeviceId && deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus to refresh."
        }

        return "Saved on \(connectedDevicesCurrentDeviceNoun)."
    }

    private func deviceWebsitePolicyColor(_ device: DeviceInfo) -> Color {
        guard device.hasWebsitePolicySnapshot else {
            return AppTheme.warning
        }

        if device.deviceId != DeviceInfo.currentDeviceId && deviceRegistry.websitePolicyMatches(device) {
            return DesignSystem.Colors.info
        }

        if device.deviceId != DeviceInfo.currentDeviceId && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return DesignSystem.Colors.warning
        }

        return AppTheme.textMuted
    }

    private func relativeDeviceDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private var syncStatusIcon: String {
        if !premiumManager.isPremium { return ReFocusIconography.Premium.deviceSync }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if hasPolicySyncFailure { return ReFocusIconography.Website.syncMismatch }
        if hasPolicySyncPending { return ReFocusIconography.Website.syncPending }
        if syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if websitePolicyProofIsReady { return ReFocusIconography.Website.platformPrepared }
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Premium.deviceSync }
        if syncCoordinator.syncStatus == .synced { return ReFocusIconography.Premium.deviceSync }
        if supabaseManager.isAuthenticated { return ReFocusIconography.Website.syncResolving }
        if premiumManager.isPremium { return ReFocusIconography.Premium.deviceSync }
        return ReFocusIconography.Premium.deviceSync
    }

    private var syncStatusTitle: String {
        if !premiumManager.isPremium { return "Saved sites" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update Mac and iPhone" }
        if hasPolicySyncFailure { return "Retry" }
        if hasPolicySyncPending { return "Saving sites" }
        if syncCoordinator.syncStatus == .error { return "Retry" }
        if websitePolicyProofIsReady { return "Saved sites" }
        if syncCoordinator.syncStatus == .synced && deviceRegistry.hasRecentlySeenOtherDevice { return "Mac and iPhone" }
        if syncCoordinator.syncStatus == .synced { return "\(connectedDevicesCurrentDeviceLabel) is saved" }
        if supabaseManager.isAuthenticated { return "Saving \(connectedDevicesCurrentDeviceLabel)" }
        if premiumManager.isPremium { return "Sign in" }
        return "Saved sites"
    }

    private var syncStatusSubtitle: String {
        if !premiumManager.isPremium { return "Yearly plan for saved sites on Mac and iPhone." }

        if let lastPolicyReconciledAt = websiteSyncManager.lastPolicyReconciledAt {
            return "Sites saved \(relativeDeviceDate(lastPolicyReconciledAt))."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return connectedDevicesKeepCurrentListDetail
        }

        if hasPolicySyncFailure {
            return "Saved here. Retry for \(connectedDevicesOtherDeviceLabel)."
        }

        if hasPolicySyncPending {
            return "Saving \(policySyncIssueSummary)."
        }

        if syncCoordinator.syncStatus == .error {
            return "Saved here. Retry for Mac and iPhone."
        }

        if websitePolicyProofIsReady {
            return "Saved sites on Mac and iPhone."
        }

        if deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if syncCoordinator.syncStatus == .synced {
            return "Open ReFocus on \(connectedDevicesOtherDeviceLabel)."
        }

        if supabaseManager.isAuthenticated {
            return "Saving \(connectedDevicesCurrentDeviceNoun)."
        }

        if premiumManager.isPremium {
            return "Sign in once. Saved sites on Mac and iPhone."
        }

        return "Yearly plan for saved sites on Mac and iPhone."
    }

    private var syncStatusColor: Color {
        if !premiumManager.isPremium { return AppTheme.textMuted }
        if hasPolicySyncFailure { return AppTheme.warning }
        if hasPolicySyncPending { return setupAccentColor }
        if syncCoordinator.syncStatus == .error { return AppTheme.warning }
        if websitePolicyProofIsReady { return AppTheme.success }
        if syncCoordinator.syncStatus == .synced { return setupAccentColor }
        if supabaseManager.isAuthenticated { return setupAccentColor }
        if premiumManager.isPremium { return setupAccentColor }
        return AppTheme.textMuted
    }

    // MARK: - Experience Section

    private var experienceSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Experience")
                .sectionHeader()

            VStack(spacing: DesignSystem.Spacing.xs) {
                // Minimal Mode
                SettingRow(
                    icon: localPreferences.isMinimalModeEnabled ? "leaf.fill" : "leaf",
                    iconColor: accent,
                    title: "Minimal Mode",
                    subtitle: localPreferences.isMinimalModeEnabled
                        ? "Calm by default"
                        : "Progress details enabled"
                ) {
                    Toggle("", isOn: $localPreferences.isMinimalModeEnabled)
                        .tint(accent)
                        .labelsHidden()
                }
            }
        }
    }

    // MARK: - Accountability Section

    private var socialSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Accountability")
                .sectionHeader()

            settingsListGroup {
                NavigationLink {
                    FriendsView()
                } label: {
                    settingsPlainRow(
                        icon: "person.2",
                        iconColor: DesignSystem.Colors.textSecondary,
                        title: "Trusted people",
                        subtitle: "Private shared progress"
                    ) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .buttonStyle(.plain)

                settingsListDivider

                NavigationLink {
                    FamilyPlanView()
                } label: {
                    settingsPlainRow(
                        icon: "lock.shield",
                        iconColor: DesignSystem.Colors.textSecondary,
                        title: "Family locks",
                        subtitle: "Consent-based help"
                    ) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Notifications Section

    private var notificationsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Notifications")
                .sectionHeader()

            VStack(spacing: DesignSystem.Spacing.xs) {
                // Notification permission status
                SettingRow(
                    icon: "bell.badge",
                    iconColor: accent,
                    title: "Push Notifications",
                    subtitle: notificationManager.isAuthorized ? "Enabled" : "Schedule and session alerts"
                ) {
                    if notificationManager.isAuthorized {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.success)
                    } else {
                        Button("Enable") {
                            Task {
                                try? await notificationManager.requestAuthorization()
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }

            }
        }
        .padding(.bottom, 180)
    }

    #if os(iOS)
    // MARK: - Focus Sync Section (iOS)

    private var focusSyncSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("System Focus")
                .sectionHeader()

            VStack(spacing: DesignSystem.Spacing.xs) {
                // System Focus Status
                SettingRow(
                    icon: "moon.fill",
                    iconColor: DesignSystem.Colors.accentMuted,
                    title: "System Focus",
                    subtitle: systemFocusManager.focusStatusSubtitle
                ) {
                    Circle()
                        .fill(systemFocusManager.isSystemFocusActive ? DesignSystem.Colors.brand : Color.gray.opacity(0.3))
                        .frame(width: 10, height: 10)
                }

                // Sync with System Focus toggle
                SettingRow(
                    icon: "arrow.triangle.2.circlepath",
                    iconColor: accent,
                    title: "Auto-block with Focus",
                    subtitle: "Start blocking when system Focus activates"
                ) {
                    Toggle("", isOn: Binding(
                        get: { systemFocusManager.isSyncWithSystemFocusEnabled },
                        set: { systemFocusManager.setSyncWithSystemFocus($0) }
                    ))
                    .labelsHidden()
                    .tint(accent)
                }

                // Focus Filter info
                Text("Use Apple Focus to start ReFocus automatically.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.top, DesignSystem.Spacing.xs)
            }
        }
    }

    // MARK: - Blocking Section (iOS)

    private var blockingSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Blocking")
                .sectionHeader()

            VStack(spacing: DesignSystem.Spacing.xs) {
                // Screen Time
                SettingRow(
                    icon: "hourglass",
                    iconColor: accent,
                    title: "Screen Time",
                    subtitle: blockEnforcementManager.isScreenTimeAuthorized ? "Authorized" : "Required for app blocking"
                ) {
                    if blockEnforcementManager.isScreenTimeAuthorized {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.success)
                    } else {
                        Button("Authorize") {
                            Task {
                                try? await blockEnforcementManager.requestScreenTimeAuthorization()
                            }
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background {
                            Capsule()
                                .fill(accent)
                        }
                    }
                }

                // Safari Blocker
                SettingRow(
                    icon: "safari",
                    iconColor: accent,
                    title: "Safari Blocker",
                    subtitle: contentBlocker.isEnabled ? "Enabled" : "Enable in Safari Settings"
                ) {
                    if contentBlocker.isEnabled {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.success)
                    } else {
                        Button("Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background {
                            Capsule()
                                .fill(accent)
                    }
                }
            }
        }
    }
        .onAppear {
            blockEnforcementManager.checkScreenTimeAuthorization()
            contentBlocker.checkBlockerStatus()
        }
    }
    #endif

    #if os(macOS)
    // MARK: - Network Extension (macOS)

    private var networkExtensionSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Blocking")
                .sectionHeader()

            VStack(spacing: DesignSystem.Spacing.xs) {
                // Accessibility Permission (for app blocking)
                SettingRow(
                    icon: "hand.raised.fill",
                    iconColor: accent,
                    title: "Accessibility",
                    subtitle: macAppBlocker.hasAccessibilityPermission
                        ? "App blocking enabled"
                        : "Required to block apps"
                ) {
                    if macAppBlocker.hasAccessibilityPermission {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.success)
                    } else {
                        Button("Grant access") {
                            macAppBlocker.requestAccessibilityPermission()
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background {
                            Capsule()
                                .fill(accent)
                        }
                    }
                }

                // Network Extension (for website blocking)
                SettingRow(
                    icon: "network",
                    iconColor: accent,
                    title: "Website blocking",
                    subtitle: NetworkExtensionManager.shared.status
                ) {
                    if NetworkExtensionManager.shared.isEnabled {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.success)
                    }
                }

                // Info text
                if !macAppBlocker.hasAccessibilityPermission {
                    Text("Grant Accessibility permission to allow ReFocus to close blocked apps during focus sessions.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                        .padding(.horizontal, DesignSystem.Spacing.md)
                        .padding(.top, DesignSystem.Spacing.xs)
                }
            }
        }
        .onAppear {
            macAppBlocker.checkAccessibilityPermission()
        }
    }
    #endif

    // MARK: - About Section

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("About")
                .sectionHeader()

            VStack(spacing: 0) {
                HStack {
                    Text("Version")
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(DesignSystem.Spacing.md)

                Divider()
                    .background(AppTheme.border)

                Link(destination: URL(string: "https://github.com/yourcompany/refocus")!) {
                    HStack {
                        Text("Source Code")
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .padding(DesignSystem.Spacing.md)
            }
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.cardBackground)
            }
        }
    }
}

// MARK: - Settings Card Modifier

extension View {
    func settingsCard() -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.cardBackground)
            }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environmentObject(SupabaseManager.shared)
    .environmentObject(WebsiteSyncManager.shared)
    .environmentObject(BlockEnforcementManager.shared)
}
