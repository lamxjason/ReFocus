import SwiftUI

#if os(macOS)
struct MacWebsitesView: View {
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var networkManager = NetworkExtensionManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @State private var newWebsite = ""
    @State private var searchText = ""
    @State private var isAdding = false
    @State private var isSyncRetrying = false
    @State private var isCloudPolicyResolving = false
    @State private var syncRetryError: String?
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var recentlyAdded: UUID?
    @State private var pendingManualWebsiteID = UUID()
    @State private var recentlyAddedManualWebsiteDomain: String? = MacWebsitesView.qaManualWebsiteHandoffDomain
    @State private var addingPresetPackID: String?
    @State private var recentlyAppliedPresetPack: WebsitePresetPack?
    @State private var recentlyAppliedPresetDomainCount = 0
    @State private var restoringPolicySnapshotID: UUID?
    @State private var policySnapshotRestoreMessage: String?
    @State private var websitePolicyProofReportCopiedAt: Date?
    @State private var websitePolicyConflictReportCopiedAt: Date?
    @State private var websiteSyncReceiptCopiedAt: Date?
    @State private var isTurningOnMacBlocking = false
    @State private var macSignedBuildFixCopiedAt: Date?
    @FocusState private var isInputFocused: Bool

    private static var qaManualWebsiteHandoffDomain: String? {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--refocus-qa-website-manual-handoff") ? "youtube.com" : nil
        #else
        return nil
        #endif
    }

    var filteredWebsites: [BlockedWebsite] {
        if searchText.isEmpty {
            return displayedWebsites
        }
        return displayedWebsites.filter {
            $0.domain.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    websiteCommandHeader
                        .padding(.horizontal, DesignSystem.Spacing.lg)
                        .padding(.top, DesignSystem.Spacing.lg)

                    addWebsiteSection
                        .padding(.horizontal, DesignSystem.Spacing.lg)
                        .padding(.top, DesignSystem.Spacing.md)

                    if displayedWebsiteCount > 0 {
                        websiteBlockingTestRow
                            .padding(.horizontal, DesignSystem.Spacing.lg)
                            .padding(.top, DesignSystem.Spacing.md)
                            .padding(.bottom, DesignSystem.Spacing.sm)
                    }

                    if displayedWebsiteCount == 0 {
                        emptyState
                            .padding(.top, DesignSystem.Spacing.lg)

                        if shouldShowEmptyPremiumSyncPrompt {
                            emptyPremiumSyncPrompt
                                .padding(.horizontal, DesignSystem.Spacing.lg)
                                .padding(.top, DesignSystem.Spacing.md)
                        }
                    } else {
                        if recentlyAppliedPresetPack != nil {
                            presetAppliedHandoffCard
                                .padding(.horizontal, DesignSystem.Spacing.lg)
                                .padding(.bottom, DesignSystem.Spacing.sm)
                        }

                        websiteList
                            .padding(.top, DesignSystem.Spacing.sm)
                            .padding(.bottom, DesignSystem.Spacing.lg)

                        if shouldShowStarterListsWithSavedSites {
                            websitePresetPacksSection
                                .padding(.horizontal, DesignSystem.Spacing.lg)
                                .padding(.bottom, DesignSystem.Spacing.sm)
                        }
                    }

                    if shouldShowWebsitePolicyConflictResolutionCard {
                        websitePolicyConflictResolutionCard
                            .padding(.horizontal, DesignSystem.Spacing.lg)
                            .padding(.top, DesignSystem.Spacing.md)
                    }

                }
                .padding(.bottom, DesignSystem.Spacing.lg)
                .frame(maxWidth: 760, alignment: .topLeading)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .navigationTitle("Distracting sites")
        .onAppear {
            // Auto-focus input field
            Task { @MainActor in
                await networkManager.loadFilterConfiguration()
                try? await Task.sleep(for: .milliseconds(300))
                isInputFocused = true
            }
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
    }

    private var websiteCommandHeader: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Distracting sites")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Text(websiteCommandSubtitle)
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.md)

                if shouldShowWebsiteCountBadge {
                    websiteListCountBadge
                }
            }
        }
    }

    private var websiteProtectionStateBadge: some View {
        Text(websiteProtectionBadgeText)
            .font(.system(size: 12, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(websiteProtectionBadgeColor)
            .padding(.horizontal, 11)
            .frame(minWidth: 108, minHeight: 30)
            .background {
                Capsule(style: .continuous)
                    .fill(websiteProtectionBadgeColor.opacity(0.10))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(websiteProtectionBadgeColor.opacity(0.18), lineWidth: 1)
            }
            .accessibilityLabel("Site blocking status: \(websiteProtectionBadgeText)")
    }

    private var websiteProtectionBadgeText: String {
        if !networkManager.isEnabled { return "Saved" }
        if !blockEnforcementManager.isEnforcing { return "Saved" }
        return "Blocking"
    }

    private var shouldShowWebsiteProtectionStateBadge: Bool {
        displayedWebsiteCount > 0
    }

    private var shouldShowWebsiteLinkedDevicesCompactLine: Bool {
        guard displayedWebsiteCount > 0 else { return false }

        if websiteSyncManager.hasWebsiteSyncFailure ||
            syncCoordinator.syncStatus == .error ||
            websiteSyncManager.hasPendingWebsiteSync ||
            deviceRegistry.hasRecentWebsitePolicyMismatch {
            return true
        }

        guard premiumManager.isPremium, supabaseManager.isAuthenticated else {
            return false
        }

        return deviceRegistry.hasRecentlySeenOtherDevice || websitePolicyProofIsReady
    }

    private var websiteProtectionBadgeColor: Color {
        if networkManager.isEnabled && blockEnforcementManager.isEnforcing {
            return DesignSystem.Colors.success
        }

        if !networkManager.isEnabled {
            return DesignSystem.Colors.warning
        }

        return DesignSystem.Colors.textSecondary
    }

    private var shouldShowWebsitePolicyConflictResolutionCard: Bool {
        displayedWebsiteCount > 0 &&
            networkManager.isEnabled &&
            deviceRegistry.hasRecentWebsitePolicyMismatch
    }

    private var websiteCommandSubtitle: String {
        if displayedWebsiteCount == 0 { return "Add sites to block." }

        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return savedWebsiteMacSetupDetail
            }

            if displayedWebsiteCount == 1, let domain = firstTestDomain {
                return "\(domain) is saved. Turn on Mac to block it."
            }

            return "Saved. Turn on Mac to block."
        }

        if blockEnforcementManager.isEnforcing {
            return "Blocking during Focus."
        }

        if !premiumManager.isPremium {
            return "Add more sites or start Focus."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in to use saved sites on iPhone."
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Saved here. Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Saving sites."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady {
            return "Open ReFocus on iPhone."
        }

        return "Saved. Focus is off."
    }

    private var savedWebsiteBrowserOpenDetail: String {
        if displayedWebsiteCount == 1, let domain = firstTestDomain {
            return "\(domain) is in your list. Chrome will still open it."
        }

        return "Sites are saved. Chrome will still open them."
    }

    private var savedWebsiteMacSetupDetail: String {
        if displayedWebsiteCount == 1, let domain = firstTestDomain {
            return "\(domain) is saved. Set up Mac to block it."
        }

        return "Sites are saved. Set up Mac to block them."
    }

    private var displayedWebsiteCount: Int {
        displayedWebsites.count
    }

    private var displayedWebsites: [BlockedWebsite] {
        let savedWebsites = websiteSyncManager.blockedWebsites
        guard let recentDomain = recentlyAddedManualWebsiteDomain?.lowercased() else {
            return savedWebsites
        }

        let recentAlreadySaved = savedWebsites.contains {
            $0.domain.lowercased() == recentDomain
        }

        guard !recentAlreadySaved else { return savedWebsites }

        let pendingWebsite = BlockedWebsite(
            id: pendingManualWebsiteID,
            userId: supabaseManager.currentUserId ?? UUID(uuidString: "11111111-2222-4333-8444-555555555555")!,
            domain: recentDomain
        )

        return [pendingWebsite] + savedWebsites
    }

    private var websiteListCountBadge: some View {
        Text("\(displayedWebsiteCount) \(displayedWebsiteCount == 1 ? "site" : "sites")")
            .font(.system(size: 12, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(DesignSystem.Colors.textSecondary)
            .padding(.horizontal, 11)
            .frame(height: 30)
        .background {
            Capsule(style: .continuous)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
        .accessibilityLabel("\(displayedWebsiteCount) saved sites")
    }

    private var shouldShowWebsiteCountBadge: Bool {
        displayedWebsiteCount > 1
    }

    private func policyChip(text: String, color: Color) -> some View {
        Text(text)
            .font(DesignSystem.Typography.captionMedium)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background { Capsule().fill(color.opacity(0.09)) }
            .overlay { Capsule().strokeBorder(color.opacity(0.16), lineWidth: 1) }
    }

    // MARK: - Network Extension Notice

    private var networkExtensionNotice: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : ReFocusIconography.Website.syncMismatch)
                .font(.system(size: 16))
                .foregroundStyle(networkManager.isEnabled ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.accent)

            VStack(alignment: .leading, spacing: 2) {
                Text(networkManager.isEnabled ? "Mac is on" : macBlockingSetupTitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(networkManager.isEnabled
                     ? "Saved sites block during Focus."
                     : macBlockingSetupDetail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer()

            if !networkManager.isEnabled {
                Button {
                    Task {
                        await turnOnMacWebsiteBlocking()
                    }
                } label: {
                    Text(macBlockingSetupActionTitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
                .disabled(isTurningOnMacBlocking)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var macBlockingSetupTitle: String {
        if macBlockingNeedsSignedBuild { return "Set up Mac" }
        return "Turn on Mac"
    }

    private var macBlockingSetupDetail: String {
        if !networkManager.hasRequiredBlockingEntitlements { return macSignedBuildFixDetail }

        if macBlockingNeedsSignedBuild {
            return macSignedBuildFixDetail
        }

        return networkManager.systemFilterIsEnabled
            ? "Let macOS use ReFocus for saved sites."
            : "Turn on Mac to block sites."
    }

    private var macBlockingSetupActionTitle: String {
        if macBlockingNeedsSignedBuild { return "Set up Mac" }
        return isTurningOnMacBlocking ? "Turning on" : "Turn on Mac"
    }

    // MARK: - Protection Check

    private var firstTestDomain: String? {
        displayedWebsites.first?.domain
    }

    private func protectionTestStatusChip(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
            Text(text)
                .font(.system(size: 10, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background {
            Capsule().fill(color.opacity(0.12))
        }
    }

    private func openProtectionTest(for domain: String) {
        Task { @MainActor in
            await networkManager.loadFilterConfiguration()

            guard !macBlockingNeedsSignedBuild else {
                openProtectionDiagnosticsFromPreset()
                return
            }

            guard networkManager.isEnabled else {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
                return
            }

            guard blockEnforcementManager.isEnforcing else {
                startFocusFromWebsiteSyncStatus()
                return
            }

            let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
            guard !normalizedDomain.isEmpty,
                  let url = URL(string: "https://\(normalizedDomain)") else {
                return
            }

            NSWorkspace.shared.open(url)
        }
    }

    private var websiteBlockingTestRow: some View {
        Button(action: runWebsiteBlockingTestPrimaryAction) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                websiteBlockingTestLeadingIcon

                VStack(alignment: .leading, spacing: 2) {
                    Text(websiteBlockingTestTitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(websiteBlockingTestDetail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text(websiteBlockingTestActionTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 12)
                    .frame(minWidth: 62, minHeight: 30)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.78))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(websiteBlockingTestTitle). \(websiteBlockingTestDetail). \(websiteBlockingTestActionTitle).")
    }

    @ViewBuilder
    private var websiteBlockingTestLeadingIcon: some View {
        Image(systemName: websiteBlockingTestIcon)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(websiteBlockingTestColor)
            .frame(width: 24, height: 24)
            .background {
                Circle().fill(websiteBlockingTestColor.opacity(0.12))
            }
            .accessibilityHidden(true)
    }

    private var websiteBlockingTestIcon: String {
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }
        if !networkManager.isEnabled { return ReFocusIconography.Website.networkSetup }
        if !premiumManager.isPremium { return ReFocusIconography.Website.devicePair }
        if !supabaseManager.isAuthenticated { return ReFocusIconography.Premium.accountNeeded }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.refreshPolicy }
        if websiteSyncManager.hasPendingWebsiteSync { return ReFocusIconography.Website.syncPending }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady { return ReFocusIconography.Website.devicePair }
        if !blockEnforcementManager.isEnforcing { return ReFocusIconography.Website.proofRun }
        return ReFocusIconography.Website.openDomain
    }

    private var websiteBlockingTestColor: Color {
        if networkManager.isEnabled && blockEnforcementManager.isEnforcing {
            return DesignSystem.Colors.success
        }
        if !networkManager.isEnabled {
            return DesignSystem.Colors.textSecondary
        }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error || deviceRegistry.hasRecentWebsitePolicyMismatch {
            return DesignSystem.Colors.warning
        }
        return DesignSystem.Colors.accent
    }

    private var websiteBlockingTestTitle: String {
        if displayedWebsiteCount == 0 { return "Add sites" }
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Set up Mac" }
        if !networkManager.isEnabled { return "Turn on Mac" }
        if !premiumManager.isPremium { return "Mac and iPhone" }
        if !supabaseManager.isAuthenticated { return "Sign in on Mac and iPhone" }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Saved here" }
        if websiteSyncManager.hasPendingWebsiteSync { return "Saving sites" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Open iPhone" }
        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady { return "Open iPhone" }
        if !blockEnforcementManager.isEnforcing { return "Start Focus" }
        if let domain = firstTestDomain { return "Try \(domain)" }
        return "Try a saved site"
    }

    private var websiteBlockingTestDetail: String {
        if displayedWebsiteCount == 0 {
            return "Add sites first."
        }

        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return macSignedBuildFixDetail
            }

            return "Turn on Mac to block sites."
        }

        if !premiumManager.isPremium {
            return "$99/year. Saved sites on Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple on Mac and iPhone."
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Saved here. Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Saving sites."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady {
            return "Open ReFocus on iPhone."
        }

        if !blockEnforcementManager.isEnforcing {
            return "Start when you're ready."
        }

        if firstTestDomain != nil {
            return "Open a saved site to check."
        }

        return "Open a saved site now to confirm it blocks."
    }

    private var websiteBlockingTestActionTitle: String {
        if displayedWebsiteCount == 0 { return "Add" }
        if !networkManager.hasRequiredBlockingEntitlements { return "Set up Mac" }
        if !networkManager.isEnabled { return isTurningOnMacBlocking ? "Turning on" : "Turn on Mac" }
        if !premiumManager.isPremium { return "See plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync { return "Retry" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update" }
        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady { return "Open iPhone" }
        if !blockEnforcementManager.isEnforcing { return "Start" }
        return "Try site"
    }

    private var savedWebsiteRowStatus: String {
        if !networkManager.isEnabled {
            return "Saved"
        }

        if !blockEnforcementManager.isEnforcing {
            return "Saved"
        }

        return "Blocking"
    }

    private var savedWebsiteRowActionTitle: String? {
        if !networkManager.isEnabled { return nil }
        if !blockEnforcementManager.isEnforcing { return nil }
        return "Try site"
    }

    private var savedWebsiteRowActionIcon: String {
        if macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }
        if !networkManager.isEnabled { return ReFocusIconography.Website.networkSetup }
        if !blockEnforcementManager.isEnforcing { return ReFocusIconography.Website.focusStart }
        return ReFocusIconography.Website.openDomain
    }

    private var savedWebsiteRowActionHelp: String {
        if macBlockingNeedsSignedBuild {
            return "Open Mac setup"
        }

        if !networkManager.isEnabled {
            return "Turn on Mac to block this site"
        }

        if !blockEnforcementManager.isEnforcing {
            return "Start Focus to block this site"
        }

        return "Open saved site"
    }

    private func runWebsiteBlockingTestPrimaryAction() {
        if displayedWebsiteCount == 0 {
            focusWebsiteInput()
        } else if !networkManager.isEnabled {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
        } else if !premiumManager.isPremium {
            showingPaywall = true
        } else if !supabaseManager.isAuthenticated {
            showingSyncSignIn = true
        } else if websiteSyncManager.hasWebsiteSyncFailure ||
                    syncCoordinator.syncStatus == .error ||
                    websiteSyncManager.hasPendingWebsiteSync ||
                    deviceRegistry.hasRecentWebsitePolicyMismatch ||
                    websitePolicyProofNeedsRefresh {
            Task {
                await retryWebsiteSync()
            }
        } else if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady {
            openConnectedDevicesSetup()
        } else if !blockEnforcementManager.isEnforcing {
            startFocusFromWebsiteSyncStatus()
        } else if let domain = firstTestDomain {
            openProtectionTest(for: domain)
        }
    }

    @ViewBuilder
    private var websiteTogetherNotice: some View {
        if shouldShowWebsiteTogetherNotice {
            syncStatusNotice
        }
    }

    private var shouldShowWebsiteTogetherNotice: Bool {
        if !premiumManager.isPremium { return displayedWebsiteCount > 0 }
        if !supabaseManager.isAuthenticated { return displayedWebsiteCount > 0 }
        if displayedWebsiteCount > 0 && !networkManager.isEnabled { return true }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return true }
        if websiteSyncManager.hasPendingWebsiteSync { return true }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return true }
        if displayedWebsiteCount > 0 && !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady { return true }
        return false
    }

    private var syncStatusNotice: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 3) {
                Text(websiteTogetherTitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(websiteTogetherSubtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                openWebsiteTogetherPrimaryAction()
            } label: {
                Text(websiteTogetherPrimaryActionTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                .foregroundStyle(DesignSystem.Colors.background)
                .padding(.horizontal, 12)
                .frame(minWidth: 58, minHeight: 30)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.accent)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.78))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var websiteTogetherTitle: String {
        if !premiumManager.isPremium { return "Saved sites" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if displayedWebsiteCount == 0 { return "Add sites" }
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Set up Mac" }
        if !networkManager.isEnabled { return "Turn on Mac" }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync { return "Saving" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Open iPhone" }
        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady { return "Open iPhone" }
        return "Start Focus"
    }

    private var websiteTogetherSubtitle: String {
        if !premiumManager.isPremium {
            return "Saved sites on Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in to use saved sites on iPhone."
        }

        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return macSignedBuildFixDetail
            }

            return "Turn on Mac to block sites."
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Saving sites."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        if websitePolicyProofIsReady {
            return "Saved sites on Mac and iPhone."
        }

        return displayedWebsiteCount == 0
            ? "Add sites first."
            : "Open ReFocus on iPhone."
    }

    private var otherDeviceStatusDetail: String {
        if !premiumManager.isPremium {
            return "Saved sites on Mac and iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple."
        }

        if deviceRegistry.hasRecentWebsitePolicyMatch {
            return "Saved on Mac and iPhone."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on iPhone."
        }

        if deviceRegistry.hasOtherDevices {
            return "Open ReFocus on iPhone to refresh."
        }

        return "Open ReFocus on iPhone."
    }

    private var otherDeviceStatusValue: String {
        if !premiumManager.isPremium { return "Plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if deviceRegistry.hasRecentWebsitePolicyMatch { return "Seen" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update" }
        if deviceRegistry.hasRecentlySeenOtherDevice { return "Open" }
        return "Open"
    }

    private var websiteLinkedDevicesStrip: some View {
        HStack(spacing: 8) {
            websiteLinkedDeviceStatus(
                title: "Sites",
                value: websiteSharedListValue,
                color: displayedWebsiteCount == 0 ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.brand
            ) {
                websiteSavedSitesStatusIcon
            }

            websiteLinkedDeviceStatus(
                title: "Mac",
                value: websiteBlockingScopeValue,
                icon: networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : ReFocusIconography.Website.networkSetup,
                color: networkManager.isEnabled ? DesignSystem.Colors.brand : DesignSystem.Colors.textSecondary
            )

            websiteLinkedDeviceStatus(
                title: "iPhone",
                value: otherDeviceStatusValue,
                icon: ReFocusIconography.Website.devicePair,
                color: deviceRegistry.hasRecentWebsitePolicyMatch ? DesignSystem.Colors.brand : DesignSystem.Colors.textSecondary
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Saved sites status. \(websiteSharedListValue). Mac \(websiteBlockingScopeValue). iPhone \(otherDeviceStatusValue).")
    }

    private var websiteLinkedDevicesCompactLine: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            websiteSavedSitesCompactIcon

            Text(websiteLinkedDevicesCompactText)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background {
            Capsule(style: .continuous)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var websiteLinkedDevicesCompactText: String {
        if displayedWebsiteCount == 0 {
            return "No sites yet"
        }

        if websitePolicyProofIsReady {
            return "\(websiteSharedListValue) on Mac and iPhone"
        }

        return "\(websiteSharedListValue) saved on Mac"
    }

    @ViewBuilder
    private var websiteSavedSitesStatusIcon: some View {
        if displayedWebsiteCount == 0 {
            Image(systemName: ReFocusIconography.Website.policy)
                .font(.system(size: 10, weight: .semibold))
        } else {
            WebsiteFaviconStack(
                domains: displayedWebsites.map(\.domain),
                maxVisible: 2,
                size: 16,
                spacing: -5,
                style: .compact
            )
            .frame(width: 28, height: 18, alignment: .leading)
            .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var websiteSavedSitesCompactIcon: some View {
        if displayedWebsiteCount == 0 {
            Image(systemName: ReFocusIconography.Website.policy)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        } else {
            WebsiteFaviconStack(
                domains: displayedWebsites.map(\.domain),
                maxVisible: 2,
                size: 18,
                spacing: -6,
                style: .compact
            )
            .frame(width: 30, height: 20, alignment: .leading)
            .accessibilityHidden(true)
        }
    }

    private func websiteLinkedDeviceStatus(title: String, value: String, icon: String, color: Color) -> some View {
        websiteLinkedDeviceStatus(title: title, value: value, color: color) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
        }
    }

    private func websiteLinkedDeviceStatus<Icon: View>(
        title: String,
        value: String,
        color: Color,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: 6) {
            icon()
                .frame(width: 28, height: 18, alignment: .leading)

            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)

            Text(value)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .frame(height: 28)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var websiteTogetherPrimaryActionTitle: String {
        if !premiumManager.isPremium { return "See plan" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if displayedWebsiteCount == 0 { return "Add" }
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return "Set up Mac" }
        if !networkManager.isEnabled { return isTurningOnMacBlocking ? "Turning on" : "Turn on Mac" }
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error { return "Retry" }
        if !websiteSyncManager.isConnected || websitePolicyProofNeedsRefresh { return "Retry" }
        if websitePolicyProofIsReady { return "Start Focus" }
        if !deviceRegistry.hasRecentlySeenOtherDevice { return "Open iPhone" }
        return "Start Focus"
    }

    private func focusWebsiteInput() {
        isInputFocused = true
    }

    private func openMacWebsiteProtectionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func refreshMacWebsiteProtectionStatus() {
        Task {
            await networkManager.loadFilterConfiguration()
        }
    }

    private var macWebsiteBlockingSetupDomains: Set<String> {
        var domains = websiteSyncManager.domains
        if let recentDomain = recentlyAddedManualWebsiteDomain {
            let normalizedDomain = BlockedWebsite.normalizeDomain(recentDomain)
            if !normalizedDomain.isEmpty {
                domains.insert(normalizedDomain)
            }
        }
        return domains
    }

    private func turnOnMacWebsiteBlocking(startFocusAfterSetup: Bool = false) async {
        guard !isTurningOnMacBlocking else { return }
        guard displayedWebsiteCount > 0 else {
            focusWebsiteInput()
            return
        }
        guard networkManager.hasRequiredBlockingEntitlements else {
            await networkManager.loadFilterConfiguration()
            copyMacSignedBuildFixReport()
            openProtectionDiagnosticsFromPreset()
            return
        }

        isTurningOnMacBlocking = true
        defer { isTurningOnMacBlocking = false }

        blockEnforcementManager.refreshSyncedWebsiteBlockingRules()
        let didEnable = await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)
        await networkManager.loadFilterConfiguration()

        if !didEnable || !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                copyMacSignedBuildFixReport()
                openProtectionDiagnosticsFromPreset()
            } else {
                openMacWebsiteProtectionSettings()
            }
        } else if startFocusAfterSetup {
            startFocusFromPresetHandoff()
        }
    }

    private func openWebsiteTogetherPrimaryAction() {
        if !premiumManager.isPremium {
            showingPaywall = true
        } else if !supabaseManager.isAuthenticated {
            showingSyncSignIn = true
        } else if displayedWebsiteCount == 0 {
            focusWebsiteInput()
        } else if !networkManager.isEnabled {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
        } else if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            Task {
                await retryWebsiteSync()
            }
        } else if !websiteSyncManager.isConnected || websitePolicyProofNeedsRefresh {
            Task {
                await retryWebsiteSync()
            }
        } else if !deviceRegistry.hasRecentlySeenOtherDevice {
            openConnectedDevicesSetup()
        } else {
            startFocusFromWebsiteSyncStatus()
        }
    }

    private func sharedWebsiteExplanationRow(title: String, detail: String, value: String, icon: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.brand)
                .frame(width: 26, height: 26)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                        .fill(DesignSystem.Colors.brand.opacity(0.10))
                }

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(2)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func sharedWebsiteStatusPill(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Text(value)
                .font(.system(size: 10, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background { Capsule().fill(DesignSystem.Colors.backgroundElevated) }
        .overlay { Capsule().strokeBorder(color.opacity(0.2), lineWidth: 1) }
    }

    private var syncNoticeIcon: String {
        if !premiumManager.isPremium { return ReFocusIconography.Website.devicePair }
        if websiteSyncManager.hasWebsiteSyncFailure { return ReFocusIconography.Website.syncMismatch }
        if syncCoordinator.syncStatus == .error { return ReFocusIconography.Website.syncMismatch }
        if websiteSyncManager.hasPendingWebsiteSync { return ReFocusIconography.Website.syncPending }
        if websitePolicyProofIsReady { return ReFocusIconography.Website.platformPrepared }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return ReFocusIconography.Website.syncMismatch }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return ReFocusIconography.Website.devicePair }
        if websiteSyncManager.isConnected { return ReFocusIconography.Website.syncMatched }
        if supabaseManager.isAuthenticated { return ReFocusIconography.Website.syncPending }
        return ReFocusIconography.Website.localOnly
    }

    private var syncNoticeTone: ReFocusLinkMark.Tone {
        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return .warning
        }

        return .idle
    }

    private var syncNoticeTitle: String {
        if !premiumManager.isPremium { return "Mac and iPhone" }
        if websiteSyncManager.hasWebsiteSyncFailure { return "Retry" }
        if syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync { return "Saving sites" }
        if websitePolicyProofIsReady { return "Mac and iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update Mac and iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return "Open iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices { return "Open iPhone" }
        if websiteSyncManager.isConnected { return "Saved sites" }
        if supabaseManager.isAuthenticated { return "Saving sites" }
        if premiumManager.isPremium { return "Sign in" }
        return "Saved sites"
    }

    private var websiteSharedListValue: String {
        if displayedWebsiteCount == 0 { return "No sites yet" }
        return "\(displayedWebsiteCount) site\(displayedWebsiteCount == 1 ? "" : "s")"
    }

    private var websiteBlockingScopeDetail: String {
        if macBlockingNeedsSignedBuild { return macSignedBuildFixDetail }
        return networkManager.isEnabled ? "Chrome blocks during Focus." : "Turn on Mac before testing."
    }

    private var websiteBlockingScopeValue: String {
        if macBlockingNeedsSignedBuild { return "Set up Mac" }
        return networkManager.isEnabled ? "On" : "Set up"
    }

    private var syncNoticeChipTitle: String {
        if !premiumManager.isPremium { return "Plan" }
        if websiteSyncManager.hasWebsiteSyncFailure { return "Retry" }
        if syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync { return "Saving" }
        if websitePolicyProofIsReady { return "Saved" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return "Update" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return "Open" }
        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices { return "Open" }
        if websiteSyncManager.isConnected { return "Saved" }
        if supabaseManager.isAuthenticated { return "Saving" }
        if premiumManager.isPremium { return "Sign in" }
        return "Saved"
    }

    private var syncNoticeSubtitle: String {
        if !premiumManager.isPremium { return "Saved sites on Mac and iPhone." }

        if websiteSyncManager.hasWebsiteSyncFailure {
            return "Saved here. Retry for iPhone."
        }

        if syncCoordinator.syncStatus == .error {
            return "Saved here. Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Saving sites."
        }

        if websitePolicyProofIsReady {
            return "Saved sites on Mac and iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice {
            return "Saved here. Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasOtherDevices {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.currentDeviceIsRegistered {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected {
            return "Open ReFocus on iPhone."
        }

        if supabaseManager.isAuthenticated {
            return "Saved here. Retry for iPhone."
        }

        if premiumManager.isPremium {
            return "Sign in with Apple."
        }

        return "Saved sites on Mac and iPhone."
    }

    private var syncNoticeColor: Color {
        if !premiumManager.isPremium { return DesignSystem.Colors.accent }
        if websiteSyncManager.hasWebsiteSyncFailure { return DesignSystem.Colors.warning }
        if syncCoordinator.syncStatus == .error { return DesignSystem.Colors.warning }
        if websiteSyncManager.hasPendingWebsiteSync { return DesignSystem.Colors.info }
        if websitePolicyProofIsReady { return DesignSystem.Colors.info }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return DesignSystem.Colors.info }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return DesignSystem.Colors.info }
        if websiteSyncManager.isConnected { return DesignSystem.Colors.info }
        if supabaseManager.isAuthenticated { return DesignSystem.Colors.info }
        return DesignSystem.Colors.textMuted
    }

    private var devicePairingLabel: String {
        if !premiumManager.isPremium { return "Open iPhone" }
        if deviceRegistry.hasRecentlySeenOtherDevice { return "Saved" }
        if deviceRegistry.hasOtherDevices { return "Open" }
        if deviceRegistry.currentDeviceIsRegistered { return "Mac" }
        if supabaseManager.isAuthenticated { return "Saving" }
        return "Open iPhone"
    }

    private var devicePairingColor: Color {
        if !premiumManager.isPremium { return DesignSystem.Colors.textSecondary }
        return DesignSystem.Colors.textSecondary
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

    private func relativeDeviceDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private var syncStatusErrorText: String? {
        if let syncRetryError {
            return syncRetryError
        }

        if let lastPolicyReconciledAt = websiteSyncManager.lastPolicyReconciledAt {
            return "Saved sites updated \(relativeDeviceDate(lastPolicyReconciledAt)). Open ReFocus on iPhone."
        }

        if websiteSyncManager.hasWebsiteSyncFailure {
            return websiteSyncManager.websiteSyncUserFacingErrorDetail ?? "Some site changes have not synced yet."
        }

        return nil
    }

    // MARK: - Policy Proof Report

    private var currentWebsitePolicySnapshot: WebsitePolicySnapshot {
        WebsitePolicySnapshot(domains: websiteSyncManager.domains)
    }

    private var currentWebsitePolicyFingerprintPrefix: String {
        String(currentWebsitePolicySnapshot.fingerprint.prefix(8)).uppercased()
    }

    private var latestWebsiteSyncReceipt: WebsiteSyncReceiptRecord? {
        websiteSyncManager.websiteSyncReceiptHistory.first
    }

    private var currentWebsiteSyncReceiptStatusTitle: String {
        if websitePolicyProofIsReady { return "Saved on Mac and iPhone" }
        if deviceRegistry.hasRecentWebsitePolicyMismatch { return "Open iPhone" }
        if deviceRegistry.hasRecentWebsitePolicyUnknown { return "Open iPhone" }
        if deviceRegistry.hasRecentlySeenOtherDevice { return "Open iPhone" }
        if deviceRegistry.currentDeviceIsRegistered { return "Saved on Mac" }
        return "Saved sites"
    }

    private var currentWebsiteSyncReceiptStatusDetail: String {
        if let mismatchedDevice = mostRecentWebsitePolicyMismatchedDevice {
            return "Open \(mismatchedDevice.deviceName) to update saved sites there."
        }

        if let matchedDevice = deviceRegistry.mostRecentWebsitePolicyMatchedDevice {
            return "Saved on \(matchedDevice.deviceName)."
        }

        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "Sync refreshed here. Open ReFocus on iPhone."
        }

        if deviceRegistry.currentDeviceIsRegistered {
            return "Saved on Mac. Open ReFocus on iPhone."
        }

        return "Saved here. Open ReFocus on iPhone."
    }

    private func absoluteDeviceDate(_ date: Date?) -> String {
        guard let date else { return "not recorded" }
        return ISO8601DateFormatter().string(from: date)
    }

    private var websiteSyncReceiptText: String {
        guard let receipt = latestWebsiteSyncReceipt else {
            return "ReFocus saved-sites summary\nStatus: not recorded"
        }

        return [
            "ReFocus saved-sites summary",
            "Action: \(receipt.action)",
            "Checked: \(absoluteDeviceDate(receipt.checkedAt))",
            "State: \(receipt.statusTitle)",
            "Next step: \(receipt.statusDetail)",
            "Sites: \(receipt.domainCount)",
            "Saved list: \(receipt.fingerprintPrefix)",
            "Last saved: \(absoluteDeviceDate(receipt.lastSyncedAt))",
            "Cloud: \(receipt.realtimeConnected ? "connected" : "not connected")",
            "Waiting changes: \(receipt.pendingSummary)",
            "Failed changes: \(receipt.failedSummary)",
            "Support note: \(websiteSyncManager.websiteSyncTechnicalErrorDetail ?? "none")",
            "Mac: \(receipt.currentDeviceRegistered ? "registered" : "not registered")",
            "iPhone: \(receipt.recentPairedDevice ? "seen" : "not seen")",
            "Same sites on iPhone: \(receipt.matchedPairedPolicy ? "yes" : "not yet")",
            "Blocking check: still needs a signed Mac and iPhone before claiming Safari or Network Filter blocking."
        ].joined(separator: "\n")
    }

    private var websiteSyncReceiptCopiedText: String {
        guard let websiteSyncReceiptCopiedAt else {
            return "Copy a summary if support asks."
        }

        return "Summary copied \(RelativeDateTimeFormatter().localizedString(for: websiteSyncReceiptCopiedAt, relativeTo: Date()))"
    }

    @ViewBuilder
    private var websiteSyncReceiptCard: some View {
        if let receipt = latestWebsiteSyncReceipt {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                Image(systemName: receipt.matchedPairedPolicy ? ReFocusIconography.Website.syncMatched : ReFocusIconography.Website.syncPending)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(receipt.matchedPairedPolicy ? DesignSystem.Colors.success : DesignSystem.Colors.accent)
                    .frame(width: 28, height: 28)
                    .background {
                        Circle()
                            .fill((receipt.matchedPairedPolicy ? DesignSystem.Colors.success : DesignSystem.Colors.accent).opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Mac and iPhone")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    Text(receipt.statusTitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(receipt.statusDetail)
                        .font(.system(size: 11))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Menu {
                    Button {
                        copyWebsiteSyncReceipt()
                    } label: {
                        Label("Copy summary", systemImage: ReFocusIconography.Website.receiptCopy)
                    }

                    ShareLink(item: websiteSyncReceiptText) {
                        Label("Share summary", systemImage: ReFocusIconography.Website.receiptShare)
                    }
                } label: {
                    Label("More", systemImage: ReFocusIconography.Website.moreActions)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .menuStyle(.borderlessButton)
                .help("More saved-sites help")
            }

            HStack(spacing: DesignSystem.Spacing.xs) {
                protectionTestStatusChip(
                    icon: ReFocusIconography.Website.checkedAt,
                    text: relativeDeviceDate(receipt.checkedAt),
                    color: DesignSystem.Colors.accent
                )

                protectionTestStatusChip(
                    icon: ReFocusIconography.Website.domainCount,
                    text: "\(receipt.domainCount) \(receipt.domainCount == 1 ? "site" : "sites")",
                    color: DesignSystem.Colors.textMuted
                )

                protectionTestStatusChip(
                    icon: receipt.matchedPairedPolicy ? ReFocusIconography.Website.pairedPolicyMatched : ReFocusIconography.Website.pairedPolicyPending,
                    text: receipt.matchedPairedPolicy ? "Saved" : "Check",
                    color: receipt.matchedPairedPolicy ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                )
            }

            Text(websiteSyncReceiptCopiedText)
                .font(.system(size: 10))
                .foregroundStyle(websiteSyncReceiptCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.accent.opacity(0.22), lineWidth: 1)
            }
        }
    }

    private var websitePolicyProofStatusTitle: String {
        if websitePolicyProofIsReady { return "Mac and iPhone" }
        if websiteSyncManager.hasWebsiteSyncFailure { return "Retry" }
        if syncCoordinator.syncStatus == .error { return "Retry" }
        if websiteSyncManager.hasPendingWebsiteSync { return "Saving sites" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch { return "Open iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyUnknown { return "Open iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice { return "Open iPhone" }
        if websiteSyncManager.isConnected && deviceRegistry.currentDeviceIsRegistered { return "Open iPhone" }
        if premiumManager.isPremium && !supabaseManager.isAuthenticated { return "Sign in" }
        if !premiumManager.isPremium { return "Saved sites" }
        return "Open iPhone"
    }

    private var websitePolicyProofStatusDetail: String {
        if let matchedDevice = deviceRegistry.mostRecentWebsitePolicyMatchedDevice {
            return "Saved on \(matchedDevice.deviceName)."
        }

        if websiteSyncManager.hasWebsiteSyncFailure {
            return "Retry for iPhone."
        }

        if syncCoordinator.syncStatus == .error {
            return "Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Saving sites."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentWebsitePolicyUnknown {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on iPhone."
        }

        if websiteSyncManager.isConnected && deviceRegistry.currentDeviceIsRegistered {
            return "Mac is ready. Open ReFocus on iPhone."
        }

        if premiumManager.isPremium && !supabaseManager.isAuthenticated {
            return "Sign in with Apple."
        }

        if !premiumManager.isPremium {
            return "Saved sites on Mac and iPhone."
        }

        return "Open ReFocus on iPhone."
    }

    private var websitePolicyProofColor: Color {
        websitePolicyProofIsReady ? DesignSystem.Colors.success : DesignSystem.Colors.warning
    }

    private var websitePolicyProofReportText: String {
        [
            "ReFocus Saved Sites Check",
            "State: \(websitePolicyProofStatusTitle)",
            "Next step: \(websitePolicyProofStatusDetail)",
            "Sites: \(currentWebsitePolicySnapshot.domainCount)",
            "Saved list: \(currentWebsitePolicyFingerprintPrefix)",
            "Cloud: \(websiteSyncManager.isConnected ? "connected" : "not connected")",
            "Waiting changes: \(websiteSyncManager.hasPendingWebsiteSync ? websiteSyncManager.websiteSyncIssueSummary : "none")",
            "Failed changes: \(websiteSyncManager.hasWebsiteSyncFailure ? websiteSyncManager.websiteSyncIssueSummary : "none")",
            "Support note: \(websiteSyncManager.websiteSyncTechnicalErrorDetail ?? "none")",
            "Mac: \(deviceRegistry.currentDeviceIsRegistered ? "registered" : "not registered")",
            "iPhone: \(deviceRegistry.hasRecentlySeenOtherDevice ? "seen" : "not seen")",
            "Same sites on iPhone: \(deviceRegistry.hasRecentWebsitePolicyMatch ? "yes" : "not yet")",
            "Check action: Start Focus begins a short Focus so a saved site can be checked.",
            "Raw domains: not included in this summary; ReFocus uses a private saved-list code.",
            "Blocking check: still needs a signed Mac and iPhone before claiming Safari or Network Filter blocking."
        ].joined(separator: "\n")
    }

    private var websitePolicyProofReportCopiedText: String {
        guard let websitePolicyProofReportCopiedAt else {
            return "Support summary is in More."
        }

        return "Summary copied \(RelativeDateTimeFormatter().localizedString(for: websitePolicyProofReportCopiedAt, relativeTo: Date()))"
    }

    private var websitePolicyProofReportCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                Image(systemName: websitePolicyProofIsReady ? ReFocusIconography.Website.platformPrepared : ReFocusIconography.Website.policyPending)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(websitePolicyProofColor)
                    .frame(width: 28, height: 28)
                    .background {
                        Circle().fill(websitePolicyProofColor.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Sites")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    Text(websitePolicyProofStatusTitle)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(websitePolicyProofStatusDetail)
                        .font(.system(size: 11))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                HStack(spacing: DesignSystem.Spacing.sm) {
                    Button {
                        runWebsitePolicyProofTest()
                    } label: {
                        Label("Start Focus", systemImage: ReFocusIconography.Website.proofRun)
                            .font(DesignSystem.Typography.captionMedium)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .help("Start a short Focus to check a saved site")

                    Menu {
                        Button {
                            copyWebsitePolicyProofReport()
                        } label: {
                            Label("Copy summary", systemImage: ReFocusIconography.Website.receiptCopy)
                        }

                        ShareLink(item: websitePolicyProofReportText) {
                            Label("Share summary", systemImage: ReFocusIconography.Website.receiptShare)
                        }
                    } label: {
                        Label("More", systemImage: ReFocusIconography.Website.moreActions)
                            .font(DesignSystem.Typography.captionMedium)
                    }
                    .menuStyle(.borderlessButton)
                    .help("More saved-sites help")
                }
            }

            HStack(spacing: DesignSystem.Spacing.xs) {
                protectionTestStatusChip(
                    icon: ReFocusIconography.Website.domainCount,
                    text: "\(currentWebsitePolicySnapshot.domainCount) \(currentWebsitePolicySnapshot.domainCount == 1 ? "site" : "sites")",
                    color: DesignSystem.Colors.accent
                )

                protectionTestStatusChip(
                    icon: ReFocusIconography.Website.receiptCopy,
                    text: "Names hidden",
                    color: DesignSystem.Colors.textMuted
                )

                protectionTestStatusChip(
                    icon: deviceRegistry.hasRecentWebsitePolicyMatch ? ReFocusIconography.Website.pairedPolicyMatched : ReFocusIconography.Website.pairedPolicyPending,
                    text: deviceRegistry.hasRecentWebsitePolicyMatch ? "Saved" : "Check",
                    color: deviceRegistry.hasRecentWebsitePolicyMatch ? DesignSystem.Colors.success : DesignSystem.Colors.warning
                )
            }

            Text(websitePolicyProofReportCopiedText)
                .font(.system(size: 10))
                .foregroundStyle(websitePolicyProofReportCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(websitePolicyProofColor.opacity(0.25), lineWidth: 1)
        }
    }

    // MARK: - Policy Conflict Resolution

    private var mostRecentWebsitePolicyMismatchedDevice: DeviceInfo? {
        deviceRegistry.recentWebsitePolicyMismatchedDevices.sorted { $0.lastSeenAt > $1.lastSeenAt }.first
    }

    private var mismatchedDevicePolicyFingerprintPrefix: String {
        guard let fingerprint = mostRecentWebsitePolicyMismatchedDevice?.websitePolicyFingerprint else {
            return "UNKNOWN"
        }

        return String(fingerprint.prefix(8)).uppercased()
    }

    private var cloudWebsitePolicyFingerprintPrefix: String {
        guard let fingerprint = websiteSyncManager.cloudWebsitePolicySnapshot?.fingerprint else {
            return "NOT CHECKED"
        }

        return String(fingerprint.prefix(8)).uppercased()
    }

    private var websitePolicyConflictReportText: String {
        [
            "ReFocus saved-sites mismatch",
            "State: Saved sites need updating on Mac and iPhone.",
            "Mac sites: \(currentWebsitePolicySnapshot.domainCount)",
            "Mac code: \(currentWebsitePolicyFingerprintPrefix)",
            "Account sites: \((websiteSyncManager.cloudWebsitePolicySnapshot?.domainCount).map(String.init) ?? "not checked")",
            "Account code: \(cloudWebsitePolicyFingerprintPrefix)",
            "Account checked: \(websiteSyncManager.lastCloudPolicyComparedAt.map { relativeDeviceDate($0) } ?? "not checked")",
            "Paired device: \(mostRecentWebsitePolicyMismatchedDevice?.deviceName ?? "Unknown recent paired device")",
            "Paired device sites: \(mostRecentWebsitePolicyMismatchedDevice?.websitePolicyDomainCount.map(String.init) ?? "unknown")",
            "Paired device code: \(mismatchedDevicePolicyFingerprintPrefix)",
            "Paired device last seen: \(mostRecentWebsitePolicyMismatchedDevice.map { relativeDeviceDate($0.lastSeenAt) } ?? "unknown")",
            "Update action: save the Mac sites on Mac and iPhone.",
            "Latest-sites action: save the account sites on Mac.",
            "Restore action: choose an earlier saved list before saving again.",
            "Raw domains: not included in this summary; ReFocus compares private saved-list codes.",
            "Blocking check: still needs a signed Mac and iPhone before claiming Safari or Network Filter blocking."
        ].joined(separator: "\n")
    }

    private var websitePolicyConflictCopiedText: String {
        guard let websitePolicyConflictReportCopiedAt else {
            return "Support summary is in More."
        }

        return "Summary copied \(RelativeDateTimeFormatter().localizedString(for: websitePolicyConflictReportCopiedAt, relativeTo: Date()))"
    }

    private var websitePolicyConflictResolutionCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                Image(systemName: ReFocusIconography.Website.syncMismatch)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.info)
                    .frame(width: 28, height: 28)
                    .background {
                        Circle().fill(DesignSystem.Colors.info.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Update saved sites")
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Saved sites on Mac and iPhone.")
                        .font(.system(size: 11))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    Task {
                        await retryWebsiteSync()
                    }
                } label: {
                    Label(isSyncRetrying ? "Saving" : "Update", systemImage: isSyncRetrying ? ReFocusIconography.Website.syncResolving : ReFocusIconography.Website.syncMatched)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(isSyncRetrying)

                Menu {
                    Button {
                        policySnapshotRestoreMessage = "Restore this version. Keep it after the sites look right."
                    } label: {
                        Label("Restore", systemImage: ReFocusIconography.Website.policyHistory)
                    }
                    .disabled(websiteSyncManager.websitePolicySnapshotHistory.isEmpty)

                    Button {
                        Task {
                            await compareCloudWebsitePolicy()
                        }
                    } label: {
                        Label("Check saved sites", systemImage: isCloudPolicyResolving ? ReFocusIconography.Website.syncResolving : ReFocusIconography.Website.cloudDownload)
                    }
                    .disabled(isCloudPolicyResolving)

                    Button {
                        Task {
                            await adoptCloudWebsitePolicy()
                        }
                    } label: {
                        Label("Get latest sites", systemImage: isCloudPolicyResolving ? ReFocusIconography.Website.syncResolving : ReFocusIconography.Website.syncMatched)
                    }
                    .disabled(isCloudPolicyResolving || websiteSyncManager.cloudWebsitePolicySnapshot == nil)

                    Divider()

                    Button {
                        copyWebsitePolicyConflictReport()
                    } label: {
                        Label("Copy summary", systemImage: ReFocusIconography.Website.receiptCopy)
                    }

                    ShareLink(item: websitePolicyConflictReportText) {
                        Label("Share summary", systemImage: ReFocusIconography.Website.receiptShare)
                    }
                } label: {
                    Label("More", systemImage: ReFocusIconography.Website.moreActions)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .menuStyle(.borderlessButton)
                .help("More website conflict details")
            }

            Text(websitePolicyConflictCopiedText)
                .font(.system(size: 10))
                .foregroundStyle(websitePolicyConflictReportCopiedAt == nil ? DesignSystem.Colors.textMuted : DesignSystem.Colors.success)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.info.opacity(0.24), lineWidth: 1)
        }
    }

    // MARK: - Policy Snapshot History

    private var websitePolicySnapshotHistoryCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: ReFocusIconography.Website.policyHistory)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .frame(width: 24, height: 24)
                    .background {
                        Circle().fill(DesignSystem.Colors.accent.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Saved versions")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    Text("Recent saved site lists")
                        .font(.system(size: 11))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer()

                Text("\(websiteSyncManager.websitePolicySnapshotHistory.count) saved")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            VStack(spacing: 0) {
                ForEach(websiteSyncManager.websitePolicySnapshotHistory.prefix(3)) { snapshot in
                    policySnapshotHistoryRow(snapshot)

                    if snapshot.id != websiteSyncManager.websitePolicySnapshotHistory.prefix(3).last?.id {
                        Divider()
                            .overlay(DesignSystem.Colors.border.opacity(0.6))
                    }
                }
            }
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.55))
            }

            if let policySnapshotRestoreMessage {
                Text(policySnapshotRestoreMessage)
                    .font(.system(size: 10))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func policySnapshotHistoryRow(_ snapshot: WebsitePolicySnapshotRecord) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: snapshot.reason.iconName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .frame(width: 22, height: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.reason.title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text("\(policySnapshotDomainText(snapshot.domainCount)) - \(relativeDeviceDate(snapshot.recordedAt))")
                    .font(.system(size: 10))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            if policySnapshotIsCurrent(snapshot) {
                Text("Current")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.success)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background { Capsule().fill(DesignSystem.Colors.success.opacity(0.12)) }
            } else {
                Button {
                    Task {
                        await restorePolicySnapshot(snapshot)
                    }
                } label: {
                    if restoringPolicySnapshotID == snapshot.id {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Restore", systemImage: ReFocusIconography.Website.restorePolicy)
                            .font(.system(size: 10, weight: .semibold))
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(restoringPolicySnapshotID != nil)
                .help("Restore this saved-site version")
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 8)
    }

    private func policySnapshotDomainText(_ count: Int) -> String {
        "\(count) \(count == 1 ? "site" : "sites")"
    }

    private func policySnapshotIsCurrent(_ snapshot: WebsitePolicySnapshotRecord) -> Bool {
        Set(snapshot.domains) == websiteSyncManager.domains
    }

    // MARK: - Add Website Section

    private var addWebsiteSection: some View {
        let canSubmit = !newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return HStack(spacing: 10) {
            ZStack(alignment: .leading) {
                if newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("website.com")
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .allowsHitTesting(false)
                        .zIndex(2)
                }

                TextField("website.com", text: $newWebsite)
                    .textFieldStyle(.plain)
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .focused($isInputFocused)
                    .accessibilityLabel("Site")
                    .opacity(newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.04 : 1)
                    .onSubmit {
                        addWebsiteKeepFocus()
                    }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                addWebsite()
            } label: {
                if isAdding {
                    ProgressView()
                        .controlSize(.small)
                        .tint(canSubmit ? DesignSystem.Colors.background : DesignSystem.Colors.textSecondary)
                } else {
                    Text("Add")
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(canSubmit ? DesignSystem.Colors.background : DesignSystem.Colors.textTertiary)
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background {
                Capsule(style: .continuous)
                    .fill(canSubmit ? DesignSystem.Colors.accent : DesignSystem.Colors.backgroundElevated)
            }
            .disabled(!canSubmit || isAdding)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .frame(minHeight: 56)
        .background(DesignSystem.Colors.backgroundElevated.opacity(0.94))
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(
                    isInputFocused ? DesignSystem.Colors.borderFocused : DesignSystem.Colors.borderSubtle,
                    lineWidth: 1
                )
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
    }

    // MARK: - Empty State

    private var shouldShowEmptyPremiumSyncPrompt: Bool {
        !premiumManager.isPremium && displayedWebsiteCount == 0
    }

    private var emptyPremiumSyncPrompt: some View {
        Button {
            showingPaywall = true
        } label: {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: ReFocusIconography.Website.devicePair)
                    .font(.system(size: 16, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 34, height: 34)
                    .background {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.95))
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Mac and iPhone")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.86)

                    Text("Add sites once. They appear on Mac and iPhone.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("See plan")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(width: 78, height: 32)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.accent)
                    }
                    .layoutPriority(2)
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 12)
            .frame(minHeight: 66)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.98))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mac and iPhone. Add sites once. They appear on Mac and iPhone. See plan.")
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            websitePresetPacksSection
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
    }

    private var websitePresetPacksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.sm) {
                Text("Starter lists")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("Add 5 at once")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            VStack(spacing: 0) {
                ForEach(WebsitePresetPack.starterPacks) { preset in
                    presetPackCard(preset)

                    if preset.id != WebsitePresetPack.starterPacks.last?.id {
                        Divider()
                            .overlay(DesignSystem.Colors.borderSubtle)
                    }
                }
            }
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.42))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
            }
        }
    }

    private var shouldShowStarterListsWithSavedSites: Bool {
        displayedWebsiteCount > 0 && displayedWebsiteCount < 5
    }

    private func presetPackCard(_ preset: WebsitePresetPack) -> some View {
        let missingDomains = missingDomains(for: preset)
        let isAddingThisPack = addingPresetPackID == preset.id

        return HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 26)
                .frame(width: 62, height: 30, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(preset.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("\(preset.domains.count) sites")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            Spacer(minLength: DesignSystem.Spacing.md)

            Button {
                addPresetPack(preset)
            } label: {
                if isAddingThisPack {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text(missingDomains.isEmpty ? "Added" : "Add")
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(missingDomains.isEmpty ? DesignSystem.Colors.textTertiary : DesignSystem.Colors.background)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background {
                Capsule(style: .continuous)
                    .fill(missingDomains.isEmpty ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.brand)
            }
            .disabled(missingDomains.isEmpty || addingPresetPackID != nil || isAdding)
            .help(missingDomains.isEmpty ? "\(preset.title) is already in the policy" : "Add \(missingDomains.count) domains from \(preset.title)")
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
    }

    private func websiteSetupProofChip(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background {
            Capsule().fill(color.opacity(0.12))
        }
    }

    // MARK: - Manual Website Added Handoff

    private func manualWebsiteHandoffTitle(for domain: String) -> String {
        if !networkManager.isEnabled {
            return "\(domain) saved"
        }

        if blockEnforcementManager.isEnforcing {
            return "\(domain) is blocking"
        }

        return "\(domain) added"
    }

    private var manualWebsiteAddedHandoffCard: some View {
        let domain = recentlyAddedManualWebsiteDomain ?? "Website"

        return VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(manualWebsiteHandoffTitle(for: domain))
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text(manualWebsiteHandoffDetail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Button {
                    recentlyAddedManualWebsiteDomain = nil
                } label: {
                    Image(systemName: ReFocusIconography.Website.dismiss)
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .help("Dismiss site saved handoff")
            }

        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    // MARK: - Preset Applied Handoff

    private var presetAppliedHandoffCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                ReFocusPresetPackMark(
                    packID: recentlyAppliedPresetPack?.id ?? "deep-work",
                    domains: recentlyAppliedPresetPack?.domains ?? [],
                    size: 30
                )
                    .frame(width: 64, height: 34, alignment: .leading)

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(recentlyAppliedPresetPack?.title ?? "Pack") is saved")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text(presetHandoffDetail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Button {
                    recentlyAppliedPresetPack = nil
                } label: {
                    Image(systemName: ReFocusIconography.Website.dismiss)
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .help("Dismiss preset handoff")
            }

        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var manualWebsiteHandoffDetail: String {
        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return macSignedBuildFixDetail
            }

            return "Turn on Mac first."
        }

        if blockEnforcementManager.isEnforcing {
            return "Blocking now during Focus."
        }

        if !premiumManager.isPremium {
            return "Added here. See plan for iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Added here. Sign in for iPhone."
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Added here. Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Added here. Still saving."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Added here. Open ReFocus on iPhone."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady {
            return "Added here. Open iPhone."
        }

        return "Added. Focus is off."
    }

    private var presetHandoffDetail: String {
        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return "Starter sites saved. Turn on Mac."
            }

            return "Starter sites saved. Turn on Mac first."
        }

        if blockEnforcementManager.isEnforcing {
            return "Starter sites are blocking during Focus."
        }

        if !premiumManager.isPremium {
            return "Starter sites saved here. See plan for iPhone."
        }

        if !supabaseManager.isAuthenticated {
            return "Starter sites saved here. Sign in for iPhone."
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Starter sites saved here. Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Starter sites saved here. Still saving."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Starter sites saved here. Open ReFocus on iPhone."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice && !websitePolicyProofIsReady {
            return "Starter sites saved here. Open iPhone."
        }

        return "\(recentlyAppliedPresetDomainCount) sites saved. Focus is off."
    }

    private var macBlockingNeedsSignedBuild: Bool {
        networkManager.activationFailureNeedsSignedBuild
    }

    private var macSignedBuildFixDetail: String {
        if macSignedBuildFixCopiedAt != nil {
            return "Steps copied. Chrome still opens."
        }

        return "Chrome still opens."
    }

    private var savedWebsiteListSubtitle: String {
        if !premiumManager.isPremium {
            return ""
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in to use saved sites on iPhone."
        }

        if websitePolicyProofIsReady {
            return "Saved on Mac and iPhone."
        }

        if websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error {
            return "Saved here. Retry for iPhone."
        }

        if websiteSyncManager.hasPendingWebsiteSync {
            return "Saving sites."
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return "Open ReFocus on iPhone."
        }

        return ""
    }

    // MARK: - Website List

    private var websiteList: some View {
        LazyVStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Sites")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                if !savedWebsiteListSubtitle.isEmpty {
                    Text(savedWebsiteListSubtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.bottom, 2)

            ForEach(filteredWebsites) { website in
                MacWebsiteRowView(
                    website: website,
                    isNew: recentlyAdded == website.id,
                    statusText: savedWebsiteRowStatus,
                    proofActionTitle: savedWebsiteRowActionTitle,
                    proofActionIcon: savedWebsiteRowActionIcon,
                    proofActionHelp: savedWebsiteRowActionHelp,
                    onTest: {
                        openProtectionTest(for: website.domain)
                    }
                ) {
                    withAnimation(.easeOut(duration: 0.25)) {
                        deleteWebsite(website)
                    }
                }
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.8).combined(with: .opacity),
                    removal: .scale(scale: 0.8).combined(with: .opacity)
                ))
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: websiteSyncManager.blockedWebsites.count)
    }

    // MARK: - Actions

    private func addWebsite() {
        addWebsite(from: newWebsite, shouldKeepFocus: true)
    }

    private func addWebsite(from input: String, shouldKeepFocus: Bool) {
        let domain = cleanDomain(input)
        guard !domain.isEmpty else {
            if input == newWebsite { newWebsite = "" }
            return
        }

        // Check for duplicates
        guard !websiteSyncManager.blockedWebsites.contains(where: { $0.domain == domain }) else {
            if input == newWebsite { newWebsite = "" }
            return
        }

        isAdding = true

        // Clear input but keep focus
        if input == newWebsite { newWebsite = "" }

        // Restore focus
        if shouldKeepFocus {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(50))
                isInputFocused = true
            }
        }

        Task {
            let addedWebsite = try? await websiteSyncManager.addWebsite(domain)

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                recentlyAdded = addedWebsite?.id
                recentlyAddedManualWebsiteDomain = addedWebsite?.domain
                recentlyAppliedPresetPack = nil
            }

            isAdding = false

            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
        }
    }

    private func addWebsiteKeepFocus() {
        let domain = cleanDomain(newWebsite)
        guard !domain.isEmpty else {
            newWebsite = ""
            isInputFocused = true
            return
        }

        // Check for duplicates
        guard !websiteSyncManager.blockedWebsites.contains(where: { $0.domain == domain }) else {
            newWebsite = ""
            isInputFocused = true
            return
        }

        // Clear and refocus
        newWebsite = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isInputFocused = true
        }

        Task {
            let addedWebsite = try? await websiteSyncManager.addWebsite(domain)

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                recentlyAdded = addedWebsite?.id
                recentlyAddedManualWebsiteDomain = addedWebsite?.domain
                recentlyAppliedPresetPack = nil
            }

            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
        }
    }

    private func addPresetPack(_ preset: WebsitePresetPack) {
        let domainsToAdd = missingDomains(for: preset)
        guard !domainsToAdd.isEmpty else { return }

        addingPresetPackID = preset.id

        Task {
            var newestWebsiteID: UUID?

            for domain in domainsToAdd {
                let addedWebsite = try? await websiteSyncManager.addWebsite(domain)
                newestWebsiteID = addedWebsite?.id ?? newestWebsiteID
            }

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                recentlyAdded = newestWebsiteID
                recentlyAddedManualWebsiteDomain = nil
                recentlyAppliedPresetPack = preset
                recentlyAppliedPresetDomainCount = domainsToAdd.count
            }

            addingPresetPackID = nil

            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
        }
    }

    private func missingDomains(for preset: WebsitePresetPack) -> [String] {
        let existingDomains = Set(websiteSyncManager.blockedWebsites.map(\.domain))
        return preset.domains.filter { domain in
            !existingDomains.contains(BlockedWebsite.normalizeDomain(domain))
        }
    }

    private func cleanDomain(_ input: String) -> String {
        input.trimmingCharacters(in: .whitespaces)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private func deleteWebsite(_ website: BlockedWebsite) {
        if recentlyAddedManualWebsiteDomain == website.domain {
            recentlyAddedManualWebsiteDomain = nil
        }

        // Use local storage method for immediate feedback
        websiteSyncManager.removeWebsiteLocal(website)

        // Try to sync if authenticated
        if supabaseManager.isAuthenticated {
            Task {
                try? await websiteSyncManager.removeWebsite(website)
            }
        }
    }

    private func retryWebsiteSync() async {
        guard supabaseManager.isAuthenticated else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        let receiptAction = deviceRegistry.hasRecentWebsitePolicyMismatch ? "Update saved sites" : (syncCoordinator.syncStatus == .error ? "Retry" : "Check now")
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

    private func restorePolicySnapshot(_ snapshot: WebsitePolicySnapshotRecord) async {
        guard restoringPolicySnapshotID == nil else { return }
        restoringPolicySnapshotID = snapshot.id
        policySnapshotRestoreMessage = nil
        defer { restoringPolicySnapshotID = nil }

        do {
            try await websiteSyncManager.restoreWebsitePolicySnapshot(snapshot)
            recordWebsiteSyncReceipt(action: "Restore From History")
            policySnapshotRestoreMessage = "Restored \(policySnapshotDomainText(snapshot.domainCount)) from saved history."
        } catch {
            policySnapshotRestoreMessage = error.localizedDescription
        }
    }

    private func recordWebsiteSyncReceipt(action: String) {
        websiteSyncManager.recordWebsiteSyncReceipt(
            action: action,
            statusTitle: currentWebsiteSyncReceiptStatusTitle,
            statusDetail: currentWebsiteSyncReceiptStatusDetail,
            currentDeviceRegistered: deviceRegistry.currentDeviceIsRegistered,
            recentPairedDevice: deviceRegistry.hasRecentlySeenOtherDevice,
            matchedPairedPolicy: deviceRegistry.hasRecentWebsitePolicyMatch
        )
        websiteSyncReceiptCopiedAt = nil
    }

    private func copyWebsitePolicyProofReport() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(websitePolicyProofReportText, forType: .string)
        websitePolicyProofReportCopiedAt = Date()
    }

    private func copyWebsiteSyncReceipt() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(websiteSyncReceiptText, forType: .string)
        websiteSyncReceiptCopiedAt = Date()
    }

    private func copyWebsitePolicyConflictReport() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(websitePolicyConflictReportText, forType: .string)
        websitePolicyConflictReportCopiedAt = Date()
    }

    private var macSignedBuildFixReport: String {
        [
            "ReFocus Mac Blocking Setup",
            "Generated: \(ISO8601DateFormatter().string(from: Date()))",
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

    private func copyMacSignedBuildFixReport() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(macSignedBuildFixReport, forType: .string)
        macSignedBuildFixCopiedAt = Date()
    }

    private func compareCloudWebsitePolicy() async {
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }
        guard supabaseManager.isAuthenticated else {
            showingSyncSignIn = true
            return
        }
        guard !isCloudPolicyResolving else { return }

        isCloudPolicyResolving = true
        defer { isCloudPolicyResolving = false }

        do {
            let snapshot = try await websiteSyncManager.compareCloudWebsitePolicy()
            policySnapshotRestoreMessage = "Account sites checked: \(snapshot.domainCount) \(snapshot.domainCount == 1 ? "site" : "sites")."
        } catch {
            syncRetryError = error.localizedDescription
        }
    }

    private func adoptCloudWebsitePolicy() async {
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }
        guard supabaseManager.isAuthenticated else {
            showingSyncSignIn = true
            return
        }
        guard !isCloudPolicyResolving else { return }

        isCloudPolicyResolving = true
        defer { isCloudPolicyResolving = false }

        do {
            try await websiteSyncManager.adoptCloudWebsitePolicy()
            recordWebsiteSyncReceipt(action: "Get latest sites")
            policySnapshotRestoreMessage = "Latest sites saved on Mac."
            syncRetryError = nil
        } catch {
            syncRetryError = error.localizedDescription
        }
    }

    private func runWebsitePolicyProofTest() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "focus",
                ReFocusDeepLinkKey.screen: "runtime-proof-test"
            ]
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

    private func startFocusFromWebsiteSyncStatus() {
        guard networkManager.isEnabled else {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
            return
        }

        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "focus",
                ReFocusDeepLinkKey.screen: "start-session"
            ]
        )
    }

    private func startFocusFromPresetHandoff() {
        guard networkManager.isEnabled else {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
            return
        }

        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "focus",
                ReFocusDeepLinkKey.screen: "start-session"
            ]
        )
    }

    private func openProtectionDiagnosticsFromPreset() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "settings",
                ReFocusDeepLinkKey.screen: "protection-diagnostics"
            ]
        )
    }

}

// MARK: - Website Row

struct MacWebsiteRowView: View {
    let website: BlockedWebsite
    var isNew: Bool = false
    let statusText: String
    let proofActionTitle: String?
    let proofActionIcon: String
    let proofActionHelp: String
    let onTest: () -> Void
    let onDelete: () -> Void

    @State private var showingDeleteConfirm = false
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            WebsiteFavicon(domain: website.domain, size: 40)
                .overlay(alignment: .topTrailing) {
                    if isNew {
                        Circle()
                            .fill(DesignSystem.Colors.accent)
                            .frame(width: 8, height: 8)
                            .offset(x: 2, y: -2)
                    }
                }

            // Domain info
            VStack(alignment: .leading, spacing: 2) {
                Text(website.domain)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(statusText)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                    Text("Added \(website.createdAt.formatted(date: .abbreviated, time: .omitted))")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
                .lineLimit(1)
            }
            .layoutPriority(1)

            Spacer()

            if let proofActionTitle {
                Button {
                    onTest()
                } label: {
                    Label(proofActionTitle, systemImage: proofActionIcon)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help(proofActionHelp)
                .accessibilityLabel("\(proofActionTitle) for \(website.domain)")
            }

            // Delete button
            Button {
                showingDeleteConfirm = true
            } label: {
                Image(systemName: ReFocusIconography.Website.removeDomain)
                    .font(.system(size: 20))
                    .foregroundStyle(isHovered ? DesignSystem.Colors.destructive : DesignSystem.Colors.textMuted)
            }
            .buttonStyle(.plain)
            .opacity(isHovered ? 1 : 0.6)
            .accessibilityLabel("Remove \(website.domain)")
            .accessibilityHint("Removes this site from the synced block list")
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .confirmationDialog("Remove \(website.domain)?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

#Preview {
    MacWebsitesView()
        .environmentObject(WebsiteSyncManager.shared)
        .environmentObject(SupabaseManager.shared)
        .frame(width: 600, height: 500)
}
#endif
