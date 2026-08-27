import SwiftUI

#if os(macOS)
struct MacWebsitesView: View {
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject var supabaseManager: SupabaseManager
    @EnvironmentObject var blockEnforcementManager: BlockEnforcementManager
    @StateObject private var networkManager = NetworkExtensionManager.shared
    @StateObject private var timerSyncManager = TimerSyncManager.shared
    @StateObject private var enforcementReceiptManager = EnforcementReceiptManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @State private var newWebsite = ""
    @State private var lastAddFeedback: String?
    @State private var isAdding = false
    @State private var isSyncRetrying = false
    @State private var isCloudPolicyResolving = false
    @State private var showingPaywall = false
    @State private var showingSyncSignIn = false
    @State private var recentlyAdded: UUID?
    @State private var pendingManualWebsiteID = UUID()
    @State private var recentlyAddedManualWebsiteDomain: String? = MacWebsitesView.qaManualWebsiteHandoffDomain
    @State private var websitePolicyConflictReportCopiedAt: Date?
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
                .padding(.bottom, DesignSystem.Spacing.lg)
                .frame(maxWidth: 760, alignment: .topLeading)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .navigationTitle("Saved sites")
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

    private var macWebsiteTrySiteMayOpen: Bool {
        FocusHeroHonestyPlanner.websiteTrySiteMayOpen(
            timerActive: timerSyncManager.timerState?.isActive == true,
            websiteReceiptActive: isCurrentWebsiteProtectionVerified,
            websitePipeReady: FocusHeroHonestyPlanner.websitePipeMaySayBlocking(
                filterEnabled: networkManager.isEnabled,
                blockingIsActive: networkManager.policyBlockingIsActive,
                savedHosts: networkManager.savedPolicyHosts,
                displayedHosts: Set(
                    displayedWebsites
                        .map { BlockedWebsite.normalizeDomain($0.domain) }
                        .filter { !$0.isEmpty }
                )
            )
        )
    }

    private var macWebsiteLayerMaySayBlocking: Bool {
        let timerActive = timerSyncManager.timerState?.isActive == true
        let displayedHosts = Set(
            displayedWebsites
                .map { BlockedWebsite.normalizeDomain($0.domain) }
                .filter { !$0.isEmpty }
        )
        return FocusHeroHonestyPlanner.websiteLayerMaySayBlocking(
            timerActive: timerActive,
            websiteReceiptActive: isCurrentWebsiteProtectionVerified,
            websitePipeReady: FocusHeroHonestyPlanner.websitePipeMaySayBlocking(
                filterEnabled: networkManager.isEnabled,
                blockingIsActive: networkManager.policyBlockingIsActive,
                savedHosts: networkManager.savedPolicyHosts,
                displayedHosts: displayedHosts
            )
        )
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
        return true
    }

    private var shouldShowWebsitePolicyConflictResolutionCard: Bool {
        displayedWebsiteCount > 0 &&
            networkManager.isEnabled &&
            deviceRegistry.hasRecentWebsitePolicyMismatch
    }

    private var websiteInteriorSurface: WebsiteInteriorHonestyPlanner.Surface {
        WebsiteInteriorHonestyPlanner.surface(
            hasSites: displayedWebsiteCount > 0,
            isSimulator: false,
            isMac: true,
            safariEnabled: true,
            macFilterEnabled: networkManager.isEnabled,
            macNeedsSignedBuild: macBlockingNeedsSignedBuild,
            sessionReceiptActive: macWebsiteLayerMaySayBlocking
        )
    }

    private var websiteCommandSubtitle: String {
        if displayedWebsiteCount == 0 {
            return WebsiteInteriorHonestyPlanner.subtitle(.empty)
        }

        if !networkManager.isEnabled {
            if macBlockingNeedsSignedBuild {
                return savedWebsiteMacSetupDetail
            }

            return WebsiteInteriorHonestyPlanner.subtitle(.macFilterOff)
        }

        return WebsiteInteriorHonestyPlanner.subtitle(websiteInteriorSurface)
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

    // MARK: - Protection Check

    private var firstTestDomain: String? {
        displayedWebsites.first?.domain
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

            guard macWebsiteTrySiteMayOpen else {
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

    private var savedWebsiteRowStatus: String {
        WebsiteInteriorHonestyPlanner.rowStatus(websiteInteriorSurface)
    }

    private var savedWebsiteRowActionTitle: String? {
        if !networkManager.isEnabled { return nil }
        if !macWebsiteTrySiteMayOpen { return nil }
        return "Try site"
    }

    private var savedWebsiteRowActionIcon: String {
        if macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }
        if !networkManager.isEnabled { return ReFocusIconography.Website.networkSetup }
        if !macWebsiteTrySiteMayOpen { return ReFocusIconography.Website.focusStart }
        return ReFocusIconography.Website.openDomain
    }

    private var savedWebsiteRowActionHelp: String {
        if macBlockingNeedsSignedBuild {
            return "Open Mac setup"
        }

        if !networkManager.isEnabled {
            return "Turn on Mac to block this site"
        }

        if !macWebsiteTrySiteMayOpen {
            return "Start Focus to block this site"
        }

        return "Open saved site"
    }

    private func focusWebsiteInput() {
        isInputFocused = true
    }

    private func openMacWebsiteProtectionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") {
            NSWorkspace.shared.open(url)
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
        let didEnable = await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains.union(blockEnforcementManager.compiledWebsiteDomains), blockingIsActive: blockEnforcementManager.websitePolicyShouldBlock)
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
            "Mac sites: \(currentWebsitePolicySnapshot.domainCount)",
            "Mac code: \(currentWebsitePolicyFingerprintPrefix)",
            "Account sites: \((websiteSyncManager.cloudWebsitePolicySnapshot?.domainCount).map(String.init) ?? "not checked")",
            "Account code: \(cloudWebsitePolicyFingerprintPrefix)",
            "Account checked: \(websiteSyncManager.lastCloudPolicyComparedAt.map { relativeDeviceDate($0) } ?? "not checked")",
            "Paired device: \(mostRecentWebsitePolicyMismatchedDevice?.deviceName ?? "Unknown recent paired device")",
            "Paired device sites: \(mostRecentWebsitePolicyMismatchedDevice?.websitePolicyDomainCount.map(String.init) ?? "unknown")",
            "Paired device code: \(mismatchedDevicePolicyFingerprintPrefix)",
            "Paired device last seen: \(mostRecentWebsitePolicyMismatchedDevice.map { relativeDeviceDate($0.lastSeenAt) } ?? "unknown")",
            BlockerIdentityHonestyPlanner.leftoverMismatchUpdateAction(
                domains: Array(websiteSyncManager.domains),
                currentDevicePhrase: "the Mac sites"
            ),
            "Latest-sites action: save the account sites on Mac.",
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
                    Label(isSyncRetrying ? "Saving" : "Update", systemImage: isSyncRetrying ? ReFocusIconography.Website.syncResolving : ReFocusIconography.Website.syncMatched)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(isSyncRetrying)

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
                    Label("More", systemImage: ReFocusIconography.Website.moreActions)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .menuStyle(.borderlessButton)
                .help("More website conflict details")
            }

            if let websitePolicyConflictCopiedText {
                Text(websitePolicyConflictCopiedText)
                    .font(.system(size: 10))
                    .foregroundStyle(DesignSystem.Colors.success)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.md,
            elevated: true,
            shadowRadius: 12
        )
    }

    // MARK: - Add Website Section

    private var addWebsiteSection: some View {
        let canSubmit = !newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return VStack(alignment: .leading, spacing: 6) {
        HStack(spacing: 10) {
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
        if let lastAddFeedback {
            Text(lastAddFeedback)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .accessibilityLabel(lastAddFeedback)
        }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .frame(minHeight: 56)
        .background(DesignSystem.Colors.backgroundElevated.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous))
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

    // MARK: - Website List

    private var websiteList: some View {
        // Calm list density: more row breath, quieter section label.
        LazyVStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            Text("Sites")
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.bottom, DesignSystem.Spacing.xxs)

            ForEach(displayedWebsites) { website in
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
        addWebsite(from: newWebsite, shouldKeepFocus: true)
    }

    private func addWebsite(from input: String, shouldKeepFocus: Bool) {
        let domain = cleanDomain(input)
        guard !domain.isEmpty else {
            if input == newWebsite { newWebsite = "" }
            return
        }

        if presentExistingWebsiteFeedback(for: domain) {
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

        if presentExistingWebsiteFeedback(for: domain) {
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
            }

            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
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

        // Always queue the remote tombstone. Network is gated inside
        // removeWebsite; auth must not skip a previously-synced delete.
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

    private func startFocusFromWebsiteSyncStatus() {
        guard networkManager.isEnabled else {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
            return
        }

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

    private func startFocusFromPresetHandoff() {
        guard networkManager.isEnabled else {
            Task {
                await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)
            }
            return
        }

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
        ReFocusNavigationQueue.enqueue(tab: "settings", screen: "protection-diagnostics")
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

                Text(statusText)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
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
        .padding(.vertical, DesignSystem.Spacing.md)
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            elevated: isNew || isHovered,
            shadowRadius: isNew ? 12 : (isHovered ? 8 : 0)
        )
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
