import SwiftUI

#if os(iOS)
/// Wide iPad Focus rail. Lives with Focus so the workspace stays a layout adapter.
struct IPadFocusSessionContext: View {
    @Binding var focusViewMode: String
    @Binding var selectedDestination: AppDestination

    @ObservedObject private var websiteSyncManager = WebsiteSyncManager.shared
    @ObservedObject private var modeManager = FocusModeManager.shared
    @ObservedObject private var blockEnforcementManager = BlockEnforcementManager.shared
    @ObservedObject private var contentBlocker = SafariContentBlockerManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            Text("Focus")
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            VStack(spacing: DesignSystem.Spacing.xs) {
                routeButton(
                    title: "Schedule",
                    detail: "When Focus will block.",
                    symbol: "calendar"
                ) {
                    focusViewMode = FocusViewMode.timer.rawValue
                    selectedDestination = .focus
                    postNavigationRequest(
                        tab: "focus",
                        screen: FocusViewMode.schedule.rawValue.lowercased()
                    )
                }

                routeButton(
                    title: FocusStartRoutePlanner.startTitle(for: iPadStartRoute),
                    detail: FocusStartRoutePlanner.startDetail(for: iPadStartRoute)
                ) {
                    focusViewMode = FocusViewMode.timer.rawValue
                    selectedDestination = .focus
                    postNavigationRequest(tab: "focus", screen: "start-session")
                }
                .keyboardShortcut(.return, modifiers: [.command])

                if FocusStartRoutePlanner.showsSeparateBlockersDoor(for: iPadStartRoute) {
                    routeButton(
                        title: "Choose blockers",
                        detail: "Pick apps or sites first.",
                        symbol: "shield"
                    ) {
                        selectedDestination = .blocks
                    }
                }
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func routeButton(
        title: String,
        detail: String,
        symbol: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 24)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(detail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .hoverEffect(.highlight)
        .accessibilityLabel("\(title), \(detail)")
    }

    private var iPadStartRoute: FocusStartRoutePlanner.Route {
        FocusStartRoutePlanner.route(
            FocusStartRoutePlanner.Inputs(
                isTimerIdle: true,
                hasAppTargets: iPadHasAppTargets,
                hasWebsiteTargets: !websiteSyncManager.domains.isEmpty,
                screenTimeApproved: blockEnforcementManager.screenTimeAuthorizationState == .approved,
                safariEnabled: contentBlocker.isEnabled,
                isSimulator: {
                    #if targetEnvironment(simulator)
                    return true
                    #else
                    return false
                    #endif
                }(),
                isMac: false,
                macFilterEnabled: true,
                macNeedsSignedBuild: false
            )
        )
    }

    private var iPadHasAppTargets: Bool {
        if blockEnforcementManager.localAppSelection.hasSelections { return true }
        if let selection = modeManager.selectedMode?.appSelection {
            return !selection.applicationTokens.isEmpty
                || !selection.categoryTokens.isEmpty
                || !selection.webDomainTokens.isEmpty
        }
        return false
    }

    private func postNavigationRequest(tab: String, screen: String) {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: tab,
                ReFocusDeepLinkKey.screen: screen,
            ]
        )
    }
}
#endif
