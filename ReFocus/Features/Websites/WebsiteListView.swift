import SwiftUI

struct WebsiteListView: View {
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    #if os(iOS)
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    #elseif os(macOS)
    @StateObject private var networkManager = NetworkExtensionManager.shared
    #endif
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var timerSyncManager = TimerSyncManager.shared
    @StateObject private var enforcementReceiptManager = EnforcementReceiptManager.shared
    @State private var newWebsite = ""
    @State private var lastAddFeedback: String?
    @State private var isAdding = false
    @State private var isSyncRetrying = false
    @State private var isCloudPolicyResolving = false
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var recentlyAdded: UUID?
    @State private var pendingManualWebsiteID = UUID()
    @State private var recentlyAddedManualWebsiteDomain: String? = WebsiteListView.qaManualWebsiteHandoffDomain
    @State private var websitePolicyConflictReportCopiedAt: Date?
    @State private var isTurningOnMacBlocking = false
    #if os(macOS)
    @State private var macSignedBuildFixCopiedAt: Date?
    #endif
    @State private var showingSimulatorBlockingAlert = false
    @FocusState private var isInputFocused: Bool

    private static var qaManualWebsiteHandoffDomain: String? {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--refocus-qa-website-manual-handoff") ? "youtube.com" : nil
        #else
        return nil
        #endif
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    websiteCommandHeader
                        .padding(.horizontal, DesignSystem.Spacing.lg)
                        .padding(.top, commandHeaderTopPadding)

                    addWebsiteSection
                        .padding(.horizontal, DesignSystem.Spacing.lg)
                        .padding(.top, DesignSystem.Spacing.md)

                    if displayedWebsiteCount > 0 {
                        websiteList
                            .padding(.top, DesignSystem.Spacing.sm)
                            .padding(.bottom, DesignSystem.Spacing.lg)
                    }

                    if shouldShowWebsitePolicyConflictResolutionCard {
                        websitePolicyConflictResolutionCard
                            .padding(.horizontal, DesignSystem.Spacing.lg)
                            .padding(.top, DesignSystem.Spacing.md)
                    }

                }
                .padding(.bottom, bottomContentPadding)
                .refocusReadablePage()
            }
            .safeAreaInset(edge: .bottom) {
                Color.clear
                    .frame(height: tabBarClearanceInset)
                    .allowsHitTesting(false)
            }
        }
        .navigationTitle("")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            contentBlocker.checkBlockerStatus()
        }
        #else
        .onAppear {
            // Auto-focus input field for immediate typing
            Task { @MainActor in
                await networkManager.loadFilterConfiguration()
                try? await Task.sleep(for: .milliseconds(300))
                isInputFocused = true
            }
        }
        #endif
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .sheet(isPresented: $showingSyncSignIn) {
            SyncSignInSheet()
        }
        .alert("Start Focus", isPresented: $showingSimulatorBlockingAlert) {
            Button("Got it", role: .cancel) {}
        } message: {
            Text("Start Focus when ready. Blocking starts on iPhone or in the signed Mac app.")
        }
    }

    private var commandHeaderTopPadding: CGFloat {
        #if os(iOS)
        return 16
        #else
        return DesignSystem.Spacing.sm
        #endif
    }

    private var bottomContentPadding: CGFloat {
        #if os(iOS)
        return 190
        #else
        return DesignSystem.Spacing.lg
        #endif
    }

    private var tabBarClearanceInset: CGFloat {
        #if os(iOS)
        return 96
        #else
        return 0
        #endif
    }

    private var websiteCommandHeader: some View {
        // Slim Opal/Calm editor header — spacing: 5 locked by WebsiteCommandHeaderCard contract.
        VStack(alignment: .leading, spacing: 5) {
            Text(WebsiteInteriorHonestyPlanner.title)
                .font(DesignSystem.Typography.timerSmall)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Text(websiteCommandSubtitle)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, DesignSystem.Spacing.xxs)
    }

    private var shouldShowWebsitePolicyConflictResolutionCard: Bool {
        displayedWebsiteCount > 0 &&
            platformProtectionIsReady &&
            deviceRegistry.hasRecentWebsitePolicyMismatch
    }

    private var websiteInteriorSurface: WebsiteInteriorHonestyPlanner.Surface {
        WebsiteInteriorHonestyPlanner.surface(
            hasSites: displayedWebsiteCount > 0,
            isSimulator: isIOSSimulatorBuild,
            isMac: {
                #if os(macOS)
                return true
                #else
                return false
                #endif
            }(),
            safariEnabled: {
                #if os(iOS)
                return contentBlocker.isEnabled
                #else
                return true
                #endif
            }(),
            macFilterEnabled: {
                #if os(macOS)
                return networkManager.isEnabled
                #else
                return true
                #endif
            }(),
            macNeedsSignedBuild: {
                #if os(macOS)
                return macBlockingNeedsSignedBuild
                #else
                return false
                #endif
            }(),
            sessionReceiptActive: isCurrentWebsiteProtectionVerified
        )
    }

    private var websiteCommandSubtitle: String {
        if displayedWebsiteCount == 0 {
            return WebsiteInteriorHonestyPlanner.subtitle(.empty)
        }

        #if os(iOS)
        if isIOSSimulatorBuild { return savedWebsiteBrowserOpenDetail }
        if !contentBlocker.isEnabled { return savedWebsiteBrowserOpenDetail }
        #elseif os(macOS)
        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild { return macSignedBuildFixDetail }
            return WebsiteInteriorHonestyPlanner.subtitle(.macFilterOff)
        }
        #endif

        return WebsiteInteriorHonestyPlanner.subtitle(websiteInteriorSurface)
    }

    private var savedWebsiteBrowserOpenDetail: String {
        let browserName = "Chrome"

        if displayedWebsiteCount == 1, let domain = firstTestDomain {
            return "\(domain) is in your list. \(browserName) will still open it."
        }

        return "Sites are saved. \(browserName) will still open them."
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

    private var isIOSSimulatorBuild: Bool {
        #if os(iOS) && targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    // MARK: - Protection Check

    private var firstTestDomain: String? {
        displayedWebsites.first?.domain
    }

    private var platformProtectionIsReady: Bool {
        #if os(iOS)
        if isIOSSimulatorBuild {
            return false
        }

        return contentBlocker.isEnabled
        #elseif os(macOS)
        return networkManager.isEnabled
        #else
        return false
        #endif
    }

    private var isCurrentWebsiteProtectionVerified: Bool {
        guard let timerState = timerSyncManager.timerState,
              timerState.isActive,
              let snapshot = enforcementReceiptManager.localSnapshot,
              snapshot.sessionId == timerState.sessionId,
              snapshot.websiteCount > 0,
              snapshot.websiteEnforcementState == .active else {
            return false
        }

        let displayedPolicy = WebsitePolicySnapshot(domains: Set(displayedWebsites.map(\.domain)))
        let now = Date()
        guard snapshot.websitePolicyFingerprint == displayedPolicy.fingerprint,
              snapshot.verifiedAt >= now.addingTimeInterval(-150),
              snapshot.verifiedAt <= now.addingTimeInterval(30) else {
            return false
        }

        return true
    }

    #if os(macOS)
    private var macBlockingNeedsSignedBuild: Bool {
        networkManager.activationFailureNeedsSignedBuild
    }

    private var macSignedBuildFixDetail: String {
        if macSignedBuildFixCopiedAt != nil {
            return "Steps copied. Chrome still opens."
        }

        return "Chrome still opens."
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
    #endif

    private func openProtectionTest(for domain: String) {
        #if os(macOS)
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

            guard isCurrentWebsiteProtectionVerified else {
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
        #else
        guard platformProtectionIsReady else {
            openPlatformWebsiteProtectionSettings()
            return
        }

        guard isCurrentWebsiteProtectionVerified else {
            startFocusFromWebsiteSyncStatus()
            return
        }

        let normalizedDomain = BlockedWebsite.normalizeDomain(domain)
        guard !normalizedDomain.isEmpty,
              let url = URL(string: "https://\(normalizedDomain)") else {
            return
        }

        #if os(iOS)
        UIApplication.shared.open(url)
        #endif
        #endif
    }

    private var savedWebsiteRowStatus: String {
        WebsiteInteriorHonestyPlanner.rowStatus(websiteInteriorSurface)
    }

    private var savedWebsiteRowActionTitle: String? {
        if !platformProtectionIsReady { return nil }
        if !isCurrentWebsiteProtectionVerified { return nil }
        return "Try site"
    }

    private var savedWebsiteRowActionIcon: String {
        #if os(macOS)
        if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }
        if !networkManager.isEnabled { return ReFocusIconography.Website.networkSetup }
        #endif
        if !platformProtectionIsReady { return currentDeviceSetupIcon }
        if !isCurrentWebsiteProtectionVerified { return ReFocusIconography.Website.focusStart }
        return ReFocusIconography.Website.openDomain
    }

    private var currentDeviceSetupIcon: String {
        #if os(iOS)
        if isIOSSimulatorBuild { return ReFocusIconography.Website.devicePair }
        return contentBlocker.isEnabled ? ReFocusIconography.Website.platformPrepared : ReFocusIconography.Website.networkSetup
        #elseif os(macOS)
        return networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : ReFocusIconography.Website.networkSetup
        #else
        return ReFocusIconography.Website.platformPrepared
        #endif
    }

    private var currentDeviceShortTitle: String {
        #if os(iOS)
        if isIOSSimulatorBuild { return "This app" }
        return "iPhone"
        #elseif os(macOS)
        return "Mac"
        #else
        return "This"
        #endif
    }

    private func focusWebsiteInput() {
        isInputFocused = true
    }

    private func openPlatformWebsiteProtectionSettings() {
        #if os(iOS)
        if isIOSSimulatorBuild {
            showingSimulatorBlockingAlert = true
            return
        }

        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #elseif os(macOS)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
        }
        #endif
    }

    #if os(macOS)
    private func turnOnMacWebsiteBlocking() async {
        await turnOnMacWebsiteBlocking(startFocusAfterSetup: false)
    }

    private func turnOnMacWebsiteBlocking(startFocusAfterSetup: Bool) async {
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
        let didEnable = await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains.union(blockEnforcementManager.compiledWebsiteDomains), blockingIsActive: blockEnforcementManager.websitePolicyShouldBlock)
        await networkManager.loadFilterConfiguration()

        if !didEnable || !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                copyMacSignedBuildFixReport()
                openProtectionDiagnosticsFromPreset()
            } else {
                openPlatformWebsiteProtectionSettings()
            }
        } else if startFocusAfterSetup {
            startFocusFromWebsiteSyncStatus()
        }
    }
    #endif

    private func relativeDeviceDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private var currentWebsitePolicySnapshot: WebsitePolicySnapshot {
        WebsitePolicySnapshot(domains: websiteSyncManager.domains)
    }

    private var currentWebsitePolicyFingerprintPrefix: String {
        String(currentWebsitePolicySnapshot.fingerprint.prefix(8)).uppercased()
    }

    private func websitePolicyProofMenuLabel(_ title: String = "More") -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: ReFocusIconography.Website.moreActions)
                .font(.system(size: 11, weight: .semibold))

            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)

            Spacer(minLength: 0)
        }
        .foregroundStyle(DesignSystem.Colors.textSecondary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.76))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border.opacity(0.55), lineWidth: 1)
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
            BlockerIdentityHonestyPlanner.leftoverMismatchShareState(
                domains: Array(websiteSyncManager.domains)
            ),
            "\(currentDeviceShortTitle) sites: \(currentWebsitePolicySnapshot.domainCount)",
            "\(currentDeviceShortTitle) list: \(currentWebsitePolicyFingerprintPrefix)",
            "Account sites: \((websiteSyncManager.cloudWebsitePolicySnapshot?.domainCount).map(String.init) ?? "not checked")",
            "Account code: \(cloudWebsitePolicyFingerprintPrefix)",
            "Account checked: \(websiteSyncManager.lastCloudPolicyComparedAt.map { relativeDeviceDate($0) } ?? "not checked")",
            "Paired device: \(mostRecentWebsitePolicyMismatchedDevice?.deviceName ?? "Unknown recent paired device")",
            "Paired device sites: \(mostRecentWebsitePolicyMismatchedDevice?.websitePolicyDomainCount.map(String.init) ?? "unknown")",
            "Paired device code: \(mismatchedDevicePolicyFingerprintPrefix)",
            "Paired device last seen: \(mostRecentWebsitePolicyMismatchedDevice.map { relativeDeviceDate($0.lastSeenAt) } ?? "unknown")",
            BlockerIdentityHonestyPlanner.leftoverMismatchUpdateAction(
                domains: Array(websiteSyncManager.domains),
                currentDevicePhrase: "\(currentDeviceShortTitle)'s sites"
            ),
            "Latest-sites action: save the account sites on \(currentDeviceShortTitle).",
            "Restore action: choose an earlier saved list before saving again.",
            "Raw domains: not included in this summary; ReFocus compares private saved-list codes.",
            BlockerIdentityHonestyPlanner.leftoverMismatchBlockingCheck(
                domains: Array(websiteSyncManager.domains)
            )
        ].joined(separator: "\n")
    }

    private var websitePolicyConflictCopiedText: String? {
        guard let websitePolicyConflictReportCopiedAt else {
            return nil
        }

        return "Summary copied \(RelativeDateTimeFormatter().localizedString(for: websitePolicyConflictReportCopiedAt, relativeTo: Date()))"
    }

    private var websitePolicyConflictResolutionCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: ReFocusIconography.Website.syncMismatch)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.info)
                    .frame(width: 26, height: 26)
                    .background {
                        Circle().fill(DesignSystem.Colors.info.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Update saved sites")
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("These lists don't match.")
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
                    policyConflictActionLabel(
                        isSyncRetrying ? "Saving" : "Update",
                        icon: isSyncRetrying ? ReFocusIconography.Website.syncResolving : ReFocusIconography.Website.syncMatched
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSyncRetrying)
                .accessibilityLabel(
                    BlockerIdentityHonestyPlanner.leftoverMismatchUpdateAccessibility(
                        domains: Array(websiteSyncManager.domains)
                    )
                )

                Menu {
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
                    websitePolicyProofMenuLabel()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("More saved-sites actions")
            }

            if let websitePolicyConflictCopiedText {
                Text(websitePolicyConflictCopiedText)
                    .font(.system(size: 10))
                    .foregroundStyle(DesignSystem.Colors.success)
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
                .strokeBorder(DesignSystem.Colors.info.opacity(0.24), lineWidth: 1)
        }
    }

    private func policyConflictActionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))

            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.66)

            Spacer(minLength: 0)
        }
        .foregroundStyle(DesignSystem.Colors.info)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.info.opacity(0.10))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.info.opacity(0.22), lineWidth: 1)
        }
    }

    // MARK: - Add Website Section

    private var addWebsiteSection: some View {
        let canSubmit = !newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return VStack(alignment: .leading, spacing: 6) {
        HStack(spacing: 10) {
            TextField(
                "Website",
                text: $newWebsite,
                prompt: Text("website.com")
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            )
                .textFieldStyle(.plain)
                .font(DesignSystem.Typography.body)
                .autocorrectionDisabled()
                .focused($isInputFocused)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .submitLabel(.next)
                #endif
                .foregroundStyle(AppTheme.textPrimary)
                .onSubmit {
                    addWebsiteKeepFocus()
                }

            Button {
                addWebsite()
            } label: {
                if isAdding {
                    ProgressView()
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

        if let lastAddFeedback {
            Text(lastAddFeedback)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .accessibilityLabel(lastAddFeedback)
        }
        }
        .frame(minHeight: 56)
        .background(DesignSystem.Colors.backgroundElevated.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous))
    }

    // MARK: - Website List

    private var websiteList: some View {
        LazyVStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Sites")
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.bottom, 2)

            ForEach(displayedWebsites) { website in
                WebsiteRowView(
                    website: website,
                    isNew: recentlyAdded == website.id,
                    statusText: savedWebsiteRowStatus,
                    proofActionTitle: savedWebsiteRowActionTitle,
                    proofActionIcon: savedWebsiteRowActionIcon,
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

    @discardableResult
    private func presentExistingWebsiteFeedback(for domain: String) -> Bool {
        let intent = WebsiteSyncMutationPlanner.addIntent(
            for: domain,
            existingWebsites: websiteSyncManager.blockedWebsites,
            canUsePremiumSync: false
        )
        guard let caption = WebsiteAddFeedbackPolicy.caption(for: intent) else {
            return false
        }
        lastAddFeedback = caption
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            if lastAddFeedback == caption {
                lastAddFeedback = nil
            }
        }
        return true
    }

    private func addWebsite() {
        let domain = newWebsite.trimmingCharacters(in: .whitespaces)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !domain.isEmpty else {
            newWebsite = ""
            return
        }

        if presentExistingWebsiteFeedback(for: domain) {
            newWebsite = ""
            return
        }

        isAdding = true

        // Clear input while keeping the field ready for the next domain.
        newWebsite = ""

        // Also try direct refocus as backup
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            isInputFocused = true
        }

        Task {
            let addedWebsite = try? await websiteSyncManager.addWebsite(domain)

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                recentlyAdded = addedWebsite?.id
                recentlyAddedManualWebsiteDomain = addedWebsite?.domain
            }

            isAdding = false

            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
        }
    }

    /// Add website and immediately restore focus for continuous adding
    private func addWebsiteKeepFocus() {
        let domain = newWebsite.trimmingCharacters(in: .whitespaces)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !domain.isEmpty else {
            newWebsite = ""
            // Keep focus even if empty
            isInputFocused = true
            return
        }

        if presentExistingWebsiteFeedback(for: domain) {
            newWebsite = ""
            isInputFocused = true
            return
        }

        // Clear input and restore focus after SwiftUI finishes dismissing
        newWebsite = ""

        // Restore focus with delay - onSubmit dismisses keyboard AFTER this function returns
        // so we need to wait for that dismissal to complete, then refocus
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isInputFocused = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.isInputFocused = true
        }

        Task {
            let addedWebsite = try? await websiteSyncManager.addWebsite(domain)

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                recentlyAdded = addedWebsite?.id
                recentlyAddedManualWebsiteDomain = addedWebsite?.domain
            }

            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
        }
    }

    private func deleteWebsite(_ website: BlockedWebsite) {
        if recentlyAddedManualWebsiteDomain == website.domain {
            recentlyAddedManualWebsiteDomain = nil
        }

        // Use local method for immediate feedback
        websiteSyncManager.removeWebsiteLocal(website)

        // Also try to sync in background
        Task {
            try? await websiteSyncManager.removeWebsite(website)
        }
    }

    private func retryWebsiteSync() async {
        guard supabaseManager.isAuthenticated else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        isSyncRetrying = true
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
        } catch {
        }
    }

    private func copyWebsitePolicyConflictReport() {
        copyToPasteboard(websitePolicyConflictReportText)
        websitePolicyConflictReportCopiedAt = Date()
    }

    #if os(macOS)
    private var macSignedBuildFixReport: String {
        [
            "ReFocus Mac Blocking Setup",
            "Generated: \(ISO8601DateFormatter().string(from: Date()))",
            "Status: Chrome still opens.",
            "Sites are saved. Blocking is not.",
            "",
            "What this means:",
            "ReFocus can save and sync your sites. Mac cannot stop Chrome until the signed filter setup passes.",
            "Next action: Set up Mac to block it.",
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
        copyToPasteboard(macSignedBuildFixReport)
        macSignedBuildFixCopiedAt = Date()
    }
    #endif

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

        _ = try? await websiteSyncManager.compareCloudWebsitePolicy()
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
        } catch {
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

    private func startFocusFromWebsiteSyncStatus() {
        #if os(macOS)
        guard networkManager.isEnabled else {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
            return
        }
        #endif

        ReFocusNavigationQueue.enqueue(tab: "focus", screen: "start-session")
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

struct WebsiteRowView: View {
    let website: BlockedWebsite
    var isNew: Bool = false
    let statusText: String
    let proofActionTitle: String?
    let proofActionIcon: String
    let onTest: () -> Void
    let onDelete: () -> Void

    @State private var showingDeleteConfirm = false

    var body: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
            WebsiteFavicon(domain: website.domain, size: 40)
                .overlay(alignment: .topTrailing) {
                    if isNew {
                        Circle()
                            .fill(DesignSystem.Colors.accent)
                            .frame(width: 8, height: 8)
                            .offset(x: 2, y: -2)
                    }
                }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                    Text(website.domain)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Menu {
                        if let proofActionTitle {
                            Button {
                                onTest()
                            } label: {
                                Label(proofActionTitle, systemImage: proofActionIcon)
                            }
                        }

                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Label("Remove", systemImage: ReFocusIconography.Website.removeDomain)
                        }
                    } label: {
                        Image(systemName: ReFocusIconography.Website.moreActions)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                            .frame(width: 34, height: 34)
                            .background {
                                Circle()
                                    .fill(DesignSystem.Colors.backgroundElevated)
                            }
                    }
                    .accessibilityLabel("Site actions for \(website.domain)")
                }

                Text(statusText)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }
            .layoutPriority(1)
        }
        .padding(.vertical, DesignSystem.Spacing.md)
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            elevated: isNew,
            shadowRadius: isNew ? 12 : 0
        )
        .confirmationDialog("Remove \(website.domain)?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

#Preview {
    NavigationStack {
        WebsiteListView()
    }
    .environmentObject(WebsiteSyncManager.shared)
    .environmentObject(SupabaseManager.shared)
}
