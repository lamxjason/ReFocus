#if os(iOS)
import FamilyControls
import SwiftUI
import UIKit

struct OnboardingFlowView: View {
    @EnvironmentObject private var blockEnforcementManager: BlockEnforcementManager
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @StateObject private var model: OnboardingModel

    @State private var pickerSelection: FamilyActivitySelection
    @State private var showingAppPicker = false
    @State private var confirmedEmptyAppSelection = false
    @State private var lastScreenTimeAuthFailed = false
    @State private var isRequestingPickerAuth = false
    @State private var isWorking = false
    @State private var newWebsite = ""
    @State private var isAddingSite = false

    let onComplete: () -> Void

    init(
        initialStep: Int = OnboardingStep.blockers.rawValue,
        onComplete: @escaping () -> Void
    ) {
        let step = OnboardingStep(rawValue: initialStep) ?? .blockers
        _model = StateObject(
            wrappedValue: OnboardingModel(initialStep: step)
        )
        _pickerSelection = State(
            initialValue: BlockEnforcementManager.shared.localAppSelection.selection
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
        .familyActivityPicker(isPresented: $showingAppPicker, selection: $pickerSelection)
        .onChange(of: pickerSelection) { _, selection in
            persistPickerSelectionIfAuthorized(selection)
        }
        .screenTimeTokenIdentityCommitGate(
            selection: pickerSelection,
            pickerIsPresented: showingAppPicker,
            mode: .persistGlobalHosts,
            savedHosts: websiteSyncManager.domains,
            persistedThisContextEmpty: !blockEnforcementManager.localAppSelection.hasSelections
        )
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            contentBlocker.checkBlockerStatus()
            blockEnforcementManager.checkScreenTimeAuthorization()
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
                selectionRow(
                    title: "iPhone apps",
                    detail: appSelectionDetail,
                    actionTitle: blockEnforcementManager.localAppSelection.hasSelections ? "Change" : "Choose",
                    leadingMark: {
                        onboardingAppSelectionMark
                    }
                ) {
                    openAppPickerRequestingAuthIfNeeded()
                }

                onboardingSitesSection
            }
        } actions: {
            primaryButton("Continue") {
                continueFromBlockers()
            }
            .disabled(!OnboardingProofStartPlanner.canContinueFromBlockers(
                hasAppTargets: hasAppTargets,
                hasWebsiteTargets: hasWebsiteTargets
            ))
            .opacity(
                OnboardingProofStartPlanner.canContinueFromBlockers(
                    hasAppTargets: hasAppTargets,
                    hasWebsiteTargets: hasWebsiteTargets
                ) ? 1 : 0.38
            )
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
                    color: appPermissionColor
                )
                statusRow(
                    title: "Websites",
                    detail: websitePermissionDetail,
                    status: websitePermissionStatus,
                    color: websitePermissionColor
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
            contentBlocker.checkBlockerStatus()
            blockEnforcementManager.checkScreenTimeAuthorization()
            finishPermissionIfReady()
        }
        .onChange(of: blockEnforcementManager.isScreenTimeAuthorized) { _, _ in
            finishPermissionIfReady()
        }
        .onChange(of: contentBlocker.isEnabled) { _, _ in
            finishPermissionIfReady()
        }
    }





    private func page<Content: View, Actions: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text(title)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(subtitle)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    content()
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.vertical, DesignSystem.Spacing.xl)
            }

            VStack(spacing: DesignSystem.Spacing.sm) {
                actions()
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.top, DesignSystem.Spacing.md)
            .padding(.bottom, DesignSystem.Spacing.xxl)
            .background(DesignSystem.Colors.background.opacity(0.96))
        }
        .refocusReadablePage(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
    }

    private var onboardingBackdrop: some View {
        DesignSystem.Colors.background.ignoresSafeArea()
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
                if isLoading { ProgressView().tint(.white) }
                Text(title)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.primary)
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(DesignSystem.Typography.captionMedium)
            .foregroundStyle(DesignSystem.Colors.textMuted)
            .buttonStyle(.plain)
            .frame(minHeight: 44)
    }

    private func selectionRow<LeadingMark: View>(
        title: String,
        detail: String,
        actionTitle: String,
        @ViewBuilder leadingMark: () -> LeadingMark,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            leadingMark()
                .frame(width: 36, height: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            Spacer()
            Button(actionTitle, action: action)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    @ViewBuilder
    private var onboardingAppSelectionMark: some View {
        if blockEnforcementManager.localAppSelection.hasSelections {
            ReFocusScreenTimeTargetIcon(
                selection: blockEnforcementManager.localAppSelection.selection,
                size: 34,
                tint: DesignSystem.Colors.brand
            )
        } else {
            ReFocusTargetMark(
                kind: .apps,
                size: 34,
                tint: DesignSystem.Colors.textSecondary
            )
        }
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
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .submitLabel(.done)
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
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: DesignSystem.Spacing.sm)
            Text(status)
                .font(DesignSystem.Typography.metricLabel)
                .foregroundStyle(color)
        }
    }

    private var appSelectionDetail: String {
        if lastScreenTimeAuthFailed,
           let failed = ScreenTimeSettingsCopyPolicy.failedAuthorizationCaption(
            blockEnforcementManager.screenTimeAuthorizationState
           ) {
            return failed
        }
        return ScreenTimePickerRowCopyPolicy.detail(
            tokenCount: blockEnforcementManager.localAppSelection.totalCount,
            confirmedEmpty: confirmedEmptyAppSelection,
            authorization: blockEnforcementManager.screenTimeAuthorizationState
        )
    }


    private var permissionTitle: String {
        if hasAppTargets && !blockEnforcementManager.isScreenTimeAuthorized { return "Allow app blocking" }
        return "Turn on Safari blocking"
    }

    private var permissionSubtitle: String {
        if hasAppTargets && !blockEnforcementManager.isScreenTimeAuthorized {
            return "You selected apps first. Apple now asks whether ReFocus may shield them during Focus."
        }
        return "You selected websites first. Enable the ReFocus Safari extension in Settings."
    }

    private var permissionPrimaryTitle: String {
        if let title = ScreenTimePermissionCardCopyPolicy.primaryTitle(
            needsScreenTime: hasAppTargets,
            authorization: blockEnforcementManager.screenTimeAuthorizationState
        ) {
            return title
        }
        return "Open Safari settings"
    }

    private var appPermissionDetail: String {
        guard hasAppTargets else { return "No apps selected." }
        return ScreenTimePermissionCardCopyPolicy.detail(
            needsScreenTime: true,
            authorization: blockEnforcementManager.screenTimeAuthorizationState,
            lastAuthFailed: lastScreenTimeAuthFailed
        ) ?? "No apps selected."
    }

    private var appPermissionStatus: String {
        guard hasAppTargets else { return "Not selected" }
        return ScreenTimePermissionCardCopyPolicy.status(
            needsScreenTime: true,
            authorization: blockEnforcementManager.screenTimeAuthorizationState,
            lastAuthFailed: lastScreenTimeAuthFailed
        ) ?? "Needed"
    }

    private var appPermissionColor: Color {
        hasAppTargets && !blockEnforcementManager.isScreenTimeAuthorized
            ? DesignSystem.Colors.warning
            : DesignSystem.Colors.textSecondary
    }

    private var websitePermissionDetail: String {
        guard hasWebsiteTargets else { return "No websites selected." }
        return contentBlocker.isEnabled
            ? "The ReFocus Safari extension is on."
            : "Settings > Apps > Safari > Extensions."
    }

    private var websitePermissionStatus: String {
        guard hasWebsiteTargets else { return "Not selected" }
        return contentBlocker.isEnabled ? "On" : "Needed"
    }

    private var websitePermissionColor: Color {
        hasWebsiteTargets && !contentBlocker.isEnabled
            ? DesignSystem.Colors.warning
            : DesignSystem.Colors.textSecondary
    }






    private var hasAppTargets: Bool {
        blockEnforcementManager.localAppSelection.hasSelections
    }

    private var hasWebsiteTargets: Bool {
        !websiteSyncManager.blockedWebsites.isEmpty
    }

    private var showsPermissionContinueToFocus: Bool {
        OnboardingProofStartPlanner.showsPermissionContinueToFocus(
            hasAppTargets: hasAppTargets,
            appsAuthorized: blockEnforcementManager.isScreenTimeAuthorized,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: contentBlocker.isEnabled
        )
    }

    private func move(to step: OnboardingStep) {
        if accessibilityReduceMotion {
            model.go(to: step)
        } else {
            withAnimation(ReFocusMotion.navigation) {
                model.go(to: step)
            }
        }
    }

    private func persistPickerSelectionIfAuthorized(_ selection: FamilyActivitySelection) {
        let count = selection.applicationTokens.count
            + selection.categoryTokens.count
            + selection.webDomainTokens.count
        confirmedEmptyAppSelection = count == 0
        guard blockEnforcementManager.screenTimeAuthorizationState == .approved else {
            return
        }
        blockEnforcementManager.updateAppSelection(
            LocalAppSelection(selection: selection, lastModified: Date())
        )
    }

    private func openAppPickerRequestingAuthIfNeeded() {
        blockEnforcementManager.checkScreenTimeAuthorization()
        switch ScreenTimePickerPresentationPolicy.decision(
            for: blockEnforcementManager.screenTimeAuthorizationState
        ) {
        case .presentPicker:
            lastScreenTimeAuthFailed = false
            showingAppPicker = true
        case .showDeniedRepair:
            lastScreenTimeAuthFailed = true
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        case .requestAuthorizationThenPresent:
            guard !isRequestingPickerAuth else { return }
            isRequestingPickerAuth = true
            lastScreenTimeAuthFailed = false
            Task { @MainActor in
                defer { isRequestingPickerAuth = false }
                do {
                    try await blockEnforcementManager.requestScreenTimeAuthorization()
                    if blockEnforcementManager.screenTimeAuthorizationState == .approved {
                        showingAppPicker = true
                    } else {
                        lastScreenTimeAuthFailed = true
                    }
                } catch {
                    lastScreenTimeAuthFailed = true
                }
            }
        }
    }

    private func runPermissionPrimaryAction() {
        if hasAppTargets && !blockEnforcementManager.isScreenTimeAuthorized {
            isWorking = true
            Task { @MainActor in
                defer { isWorking = false }
                blockEnforcementManager.checkScreenTimeAuthorization()
                if blockEnforcementManager.screenTimeAuthorizationState == .denied {
                    lastScreenTimeAuthFailed = true
                    if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        _ = await UIApplication.shared.open(settingsURL)
                    }
                    return
                }
                do {
                    try await blockEnforcementManager.requestScreenTimeAuthorization()
                    lastScreenTimeAuthFailed = blockEnforcementManager.screenTimeAuthorizationState != .approved
                } catch {
                    lastScreenTimeAuthFailed = true
                }
            }
            return
        }

        if hasWebsiteTargets && !contentBlocker.isEnabled {
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
            return
        }

        finishFirstRun()
    }

    private func continueFromBlockers() {
        if OnboardingProofStartPlanner.needsPermissionStep(
            hasAppTargets: hasAppTargets,
            appsAuthorized: blockEnforcementManager.isScreenTimeAuthorized,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: contentBlocker.isEnabled
        ) {
            move(to: .permission)
            return
        }
        finishFirstRun()
    }

    private func finishFirstRun() {
        onComplete()
    }

    private func finishPermissionIfReady() {
        guard model.step == .permission else { return }
        if OnboardingProofStartPlanner.shouldFinishPermission(
            hasAppTargets: hasAppTargets,
            appsAuthorized: blockEnforcementManager.isScreenTimeAuthorized,
            hasWebsiteTargets: hasWebsiteTargets,
            websitesEnabled: contentBlocker.isEnabled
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
