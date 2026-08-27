import SwiftUI

#if os(iOS)
struct IPadBlocksWorkspace: View {
    @Binding var blocksPath: NavigationPath
    @EnvironmentObject var websiteSyncManager: WebsiteSyncManager

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var singleColumn: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        GeometryReader { geometry in
            let useSingleColumn = singleColumn || geometry.size.width < 820

            Group {
                if useSingleColumn {
                    protectionOverview
                } else {
                    HStack(alignment: .top, spacing: DesignSystem.Spacing.xl) {
                        protectionOverview
                            .layoutPriority(1)

                        targetSetup
                            .frame(minWidth: 252, idealWidth: 276, maxWidth: 304)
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

    private var protectionOverview: some View {
        NavigationStack(path: $blocksPath) {
            BlocksOverviewView()
                .navigationDestination(for: BlocksRoute.self) { route in
                    switch route {
                    case .apps:
                        AppSelectionView()
                    case .websites:
                        WebsiteListView()
                    }
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl, style: .continuous)
        )
    }

    private var targetSetup: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                Text("Choose")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(BlockerIdentityHonestyPlanner.iPadBlocksPairDetail(
                    domains: Array(websiteSyncManager.domains)
                ))
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                setupButton(
                    title: "Apps and categories",
                    detail: "Choose locally with Screen Time",
                    symbol: "square.grid.2x2"
                ) {
                    blocksPath = NavigationPath()
                    blocksPath.append(BlocksRoute.apps)
                }

                setupButton(
                    title: "Saved sites",
                    detail: "Review the domains used across devices",
                    symbol: "safari"
                ) {
                    blocksPath = NavigationPath()
                    blocksPath.append(BlocksRoute.websites)
                }

            }

            Text("App selections stay on this iPad. Saved sites use the existing sync and Safari setup.")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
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

    private func setupButton(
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

}
#endif
