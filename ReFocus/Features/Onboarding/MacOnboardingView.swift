#if os(macOS)
import SwiftUI

struct MacOnboardingView: View {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    @StateObject private var model: OnboardingModel

    @State private var isWorking = false
    @State private var newWebsite = ""
    @State private var isAddingSite = false

    let onComplete: (MacContentView.MacSection) -> Void

    init(
        initialStep: Int = OnboardingStep.blockers.rawValue,
        onComplete: @escaping (MacContentView.MacSection) -> Void
    ) {
        let step = OnboardingStep(rawValue: initialStep) ?? .blockers
        _model = StateObject(
            wrappedValue: OnboardingModel(initialStep: step)
        )
        self.onComplete = onComplete
    }

    var body: some View {
        ZStack {
            onboardingBackdrop

            VStack(spacing: 0) {
                stepContent
                    .id(model.step)
                    .transition(stepTransition)
            }
        }
        .interactiveDismissDisabled()
        .animation(
            ReFocusMotion.animation(
                ReFocusMotion.navigation,
                reduceMotion: accessibilityReduceMotion
            ),
            value: model.step
        )
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, model.step == .permission else { return }
            macAppBlocker.checkAccessibilityPermission()
            finishPermissionIfReady()
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch model.step {
        case .blockers:
            blockersStep
        case .permission:
            permissionStep
        }
    }


    private var blockersStep: some View {
        page(
            title: "Choose what pulls you away",
            subtitle: OnboardingSiteAddPlanner.subtitle
        ) {
            VStack(spacing: DesignSystem.Spacing.sm) {
                currentAppRow
                onboardingSitesSection
            }
        } actions: {
            primaryButton("Continue") { continueFromBlockers() }
                .disabled(!canContinueFromMacBlockers)
                .opacity(canContinueFromMacBlockers ? 1 : 0.38)
        }
    }

    private var permissionStep: some View {
        page(
            title: permissionTitle,
            subtitle: permissionSubtitle
        ) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                statusRow(
                    title: "Apps",
                    detail: appPermissionDetail,
                    status: appPermissionStatus,
                    color: hasAppTargets && !macAppBlocker.hasAccessibilityPermission ? DesignSystem.Colors.warning : DesignSystem.Colors.textSecondary
                )
                statusRow(
                    title: "Websites",
                    detail: websitePermissionDetail,
                    status: websitePermissionStatus,
                    color: hasWebsiteTargets && !networkManager.isEnabled ? DesignSystem.Colors.warning : DesignSystem.Colors.textSecondary
                )
            }
        } actions: {
            primaryButton(permissionPrimaryTitle, isLoading: isWorking) {
                runPermissionPrimaryAction()
            }
            .disabled(isWorking)

            if showsPermissionContinueToFocus {
                secondaryButton(OnboardingProofStartPlanner.permissionContinueTitle) {
                    finishFirstRun()
                }
            }
        }
        .onAppear {
            macAppBlocker.checkAccessibilityPermission()
            Task { await networkManager.loadFilterConfiguration() }
            finishPermissionIfReady()
        }
        .onChange(of: macAppBlocker.hasAccessibilityPermission) { _, _ in
            finishPermissionIfReady()
        }
        .onChange(of: networkManager.isEnabled) { _, _ in
            finishPermissionIfReady()
        }
    }





    private func page<Content: View, Actions: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        HStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text(title)
                            .font(.system(size: 32, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(subtitle)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    content()
                }
                .padding(DesignSystem.Spacing.xl)
            }

            VStack(spacing: DesignSystem.Spacing.sm) {
                Spacer()
                actions()
            }
            .frame(width: 220)
            .padding(DesignSystem.Spacing.xl)
            .background(DesignSystem.Colors.background)
        }
    }

    private var onboardingBackdrop: some View {
        DesignSystem.Colors.background
    }

    private var stepTransition: AnyTransition {
        ReFocusMotion.transition(reduceMotion: accessibilityReduceMotion)
    }

    private func primaryButton(
        _ title: String,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.xs) {
                if isLoading { ProgressView().controlSize(.small) }
                Text(title)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.primary)
        .controlSize(.large)
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(DesignSystem.Typography.captionMedium)
            .foregroundStyle(DesignSystem.Colors.textMuted)
            .buttonStyle(.plain)
            .frame(minHeight: 44)
    }

    private var currentAppRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Group {
                if macAppBlocker.blockedApps.isEmpty {
                    ReFocusTargetMark(
                        kind: .apps,
                        size: 34,
                        tint: DesignSystem.Colors.textSecondary
                    )
                } else {
                    MacAppIconStack(
                        apps: macAppBlocker.blockedApps,
                        maxVisible: 2,
                        size: 30,
                        spacing: -8,
                        cornerRadius: 7
                    )
                }
            }
            .frame(width: 52, height: 36, alignment: .leading)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Mac apps")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(hasAppTargets ? "Saved on this Mac. Add a site so other devices can match." : "Optional — add Mac apps after onboarding")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var onboardingSitesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text(OnboardingSiteAddPlanner.sitesTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(OnboardingSiteAddPlanner.emptyLine)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            OnboardingBlockerIdentityCatalog(
                existingDomains: websiteSyncManager.blockedWebsites.map(\.domain),
                onAdd: addOnboardingIdentity
            )

            HStack(spacing: 10) {
                TextField(
                    OnboardingSiteAddPlanner.sitesTitle,
                    text: $newWebsite,
                    prompt: Text(OnboardingSiteAddPlanner.fieldPrompt)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                )
                .textFieldStyle(.plain)
                .font(DesignSystem.Typography.body)
                .onSubmit { addOnboardingSite() }

                Button(OnboardingSiteAddPlanner.addAction) {
                    addOnboardingSite()
                }
                .buttonStyle(.plain)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .disabled(isAddingSite || OnboardingSiteAddPlanner.draftToAdd(newWebsite) == nil)
                .frame(minWidth: 44, minHeight: 44)
            }

            ForEach(websiteSyncManager.blockedWebsites) { site in
                onboardingSavedSiteRow(site.domain)
            }
        }
    }

    private func onboardingSavedSiteRow(_ domain: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            WebsiteFavicon(domain: domain, size: 28, style: .bare)
            VStack(alignment: .leading, spacing: 2) {
                Text(domain)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                Text(OnboardingSiteAddPlanner.savedDetail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            Spacer(minLength: DesignSystem.Spacing.sm)
            Text(OnboardingSiteAddPlanner.rowStatus(sessionReceiptActive: false))
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
        .accessibilityLabel("\(domain). \(OnboardingSiteAddPlanner.savedDetail)")
    }

    private func statusRow(title: String, detail: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            Spacer()
            Text(status)
                .font(DesignSystem.Typography.metricLabel)
                .foregroundStyle(color)
        }
    }

    private var hasAppTargets: Bool { !macAppBlocker.blockedBundleIds.isEmpty }
    private var hasWebsiteTargets: Bool { !websiteSyncManager.blockedWebsites.isEmpty }

    private var showsPermissionContinueToFocus: Bool {
        OnboardingProofStartPlanner.showsPermissionContinueToFocus(
            hasAppTargets: hasAppTargets,
            appsAuthorized: macAppBlocker.hasAccessibilityPermission,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: networkManager.isEnabled
        )
    }

    /// Leftover persisted Mac apps are display-only. Sites are the portable identity.
    private var canContinueFromMacBlockers: Bool {
        OnboardingProofStartPlanner.canContinueFromBlockers(
            hasAppTargets: false,
            hasWebsiteTargets: hasWebsiteTargets
        )
    }


    private var permissionTitle: String {
        if hasAppTargets && !macAppBlocker.hasAccessibilityPermission { return "Allow app blocking" }
        return "Turn on website blocking"
    }

    private var permissionSubtitle: String {
        if hasAppTargets && !macAppBlocker.hasAccessibilityPermission {
            return "Apps are already selected, so ReFocus can now ask macOS for Accessibility permission."
        }
        return "Websites are already selected, so ReFocus can now ask macOS to enable its network filter."
    }

    private var permissionPrimaryTitle: String {
        if hasAppTargets && !macAppBlocker.hasAccessibilityPermission { return "Allow Accessibility" }
        return "Turn on website blocking"
    }

    private var appPermissionDetail: String {
        guard hasAppTargets else { return "No Mac apps selected." }
        return macAppBlocker.hasAccessibilityPermission ? "Accessibility permission is on." : "Permission is needed to stop selected apps."
    }

    private var appPermissionStatus: String {
        guard hasAppTargets else { return "Not selected" }
        return macAppBlocker.hasAccessibilityPermission ? "Allowed" : "Needed"
    }

    private var websitePermissionDetail: String {
        guard hasWebsiteTargets else { return "No websites selected." }
        if !networkManager.hasRequiredBlockingEntitlements {
            return "This build cannot enable the network filter. The result will say so."
        }
        return networkManager.isEnabled ? "The ReFocus network filter is on." : "macOS has not enabled the network filter yet."
    }

    private var websitePermissionStatus: String {
        guard hasWebsiteTargets else { return "Not selected" }
        return networkManager.isEnabled ? "On" : "Needed"
    }






    private func move(to step: OnboardingStep) {
        if accessibilityReduceMotion {
            model.go(to: step)
        } else {
            withAnimation(ReFocusMotion.navigation) { model.go(to: step) }
        }
    }

    private func runPermissionPrimaryAction() {
        if hasAppTargets && !macAppBlocker.hasAccessibilityPermission {
            macAppBlocker.requestAccessibilityPermission()
            return
        }

        if hasWebsiteTargets && !networkManager.isEnabled {
            isWorking = true
            let domains = Set(websiteSyncManager.blockedWebsites.map(\.domain))
            let policy = MacFilterSetupPolicyPlanner.persist(
                setupDomains: domains,
                compiledLive: BlockEnforcementManager.shared.compiledWebsiteDomains,
                liveShouldBlock: BlockEnforcementManager.shared.websitePolicyShouldBlock
            )
            Task { @MainActor in
                _ = await networkManager.enableFilterAndWait(
                    domains: policy.domains,
                    blockingIsActive: policy.blockingIsActive
                )
                isWorking = false
            }
            return
        }

        finishFirstRun()
    }

    private func continueFromBlockers() {
        if OnboardingProofStartPlanner.needsPermissionStep(
            hasAppTargets: hasAppTargets,
            appsAuthorized: macAppBlocker.hasAccessibilityPermission,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: networkManager.isEnabled
        ) {
            move(to: .permission)
            return
        }
        finishFirstRun()
    }

    private func finishFirstRun() {
        onComplete(.focus)
    }

    private func finishPermissionIfReady() {
        guard model.step == .permission else { return }
        if OnboardingProofStartPlanner.shouldFinishPermission(
            hasAppTargets: hasAppTargets,
            appsAuthorized: macAppBlocker.hasAccessibilityPermission,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: networkManager.isEnabled
        ) {
            finishFirstRun()
        }
    }



    private func addOnboardingSite() {
        guard let domain = OnboardingSiteAddPlanner.draftToAdd(newWebsite) else { return }
        addOnboardingDomain(domain, clearDraft: true)
    }

    private func addOnboardingIdentity(_ identity: BlockerIdentity) {
        guard let domain = OnboardingSiteAddPlanner.domainToAdd(identity) else { return }
        guard !OnboardingSiteAddPlanner.isIdentitySaved(
            identity,
            existingDomains: websiteSyncManager.blockedWebsites.map(\.domain)
        ) else { return }
        Task { @MainActor in
            _ = try? await websiteSyncManager.addWebsite(domain)
        }
    }

    private func addOnboardingDomain(_ domain: String, clearDraft: Bool) {
        guard !isAddingSite else { return }
        isAddingSite = true
        Task { @MainActor in
            _ = try? await websiteSyncManager.addWebsite(domain)
            if clearDraft { newWebsite = "" }
            isAddingSite = false
        }
    }
}
#endif
