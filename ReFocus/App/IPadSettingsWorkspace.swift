import SwiftUI

#if os(iOS)
struct IPadSettingsWorkspace: View {
    @Binding var settingsPath: NavigationPath

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var singleColumn: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        GeometryReader { geometry in
            let useSingleColumn = singleColumn || geometry.size.width < 820

            Group {
                if useSingleColumn {
                    settingsDetail
                } else {
                    HStack(alignment: .top, spacing: DesignSystem.Spacing.xl) {
                        categoryColumn
                            .frame(minWidth: 252, idealWidth: 276, maxWidth: 304)

                        settingsDetail
                            .layoutPriority(1)
                    }
                }
            }
            .padding(
                .horizontal,
                useSingleColumn ? DesignSystem.Spacing.md : DesignSystem.Spacing.xl
            )
            .padding(.vertical, DesignSystem.Spacing.lg)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(DesignSystem.Colors.background.opacity(0.55))
    }

    private var settingsDetail: some View {
        NavigationStack(path: $settingsPath) {
            SettingsView()
                .navigationDestination(for: SettingsRoute.self) { route in
                    switch route {
                    case .friends:
                        FriendsView()
                    case .family:
                        FamilyPlanView()
                    }
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl, style: .continuous)
        )
    }

    private var categoryColumn: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                Text("Settings sections")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Open the existing account, protection, and support details without stretching one long column.")
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                categoryButton(
                    title: "Overview",
                    detail: "Account, plan, and app preferences",
                    symbol: "gearshape"
                ) {
                    settingsPath = NavigationPath()
                }

                categoryButton(
                    title: "Connected devices",
                    detail: "Review saved-site sync",
                    symbol: "laptopcomputer.and.iphone"
                ) {
                    openSettingsScreen("connected-devices")
                }

                categoryButton(
                    title: "Protection help",
                    detail: "Open diagnostics and repair actions",
                    symbol: "wrench.and.screwdriver"
                ) {
                    openSettingsScreen("protection-diagnostics")
                }

                categoryButton(
                    title: "Friends",
                    detail: "Private accountability settings",
                    symbol: "person.2"
                ) {
                    openNested(SettingsRoute.friends)
                }

                categoryButton(
                    title: "Family",
                    detail: "Trusted family protection",
                    symbol: "person.3"
                ) {
                    openNested(SettingsRoute.family)
                }
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl, style: .continuous)
                .fill(DesignSystem.Colors.backgroundCard.opacity(0.92))
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.xl, style: .continuous)
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                }
        }
    }

    private func categoryButton(
        title: String,
        detail: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 24)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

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
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(DesignSystem.Colors.backgroundElevated.opacity(0.62))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .hoverEffect(.highlight)
        .accessibilityLabel("\(title), \(detail)")
    }

    private func openNested(_ route: SettingsRoute) {
        settingsPath = NavigationPath()
        settingsPath.append(route)
    }

    private func openSettingsScreen(_ screen: String) {
        settingsPath = NavigationPath()
        postNavigationRequest(tab: "settings", screen: screen)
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
