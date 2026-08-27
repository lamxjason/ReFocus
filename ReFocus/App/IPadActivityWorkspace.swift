import SwiftUI

#if os(iOS)
struct IPadActivityWorkspace: View {
    @Binding var selectedDestination: AppDestination
    let onSelectFocus: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var singleColumn: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        GeometryReader { geometry in
            let useSingleColumn = singleColumn || geometry.size.width < 820

            Group {
                if useSingleColumn {
                    focusRecord
                } else {
                    HStack(alignment: .top, spacing: DesignSystem.Spacing.xl) {
                        focusRecord
                            .layoutPriority(1)

                        recordContext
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

    private var focusRecord: some View {
        NavigationStack {
            StatsView()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl, style: .continuous)
        )
    }

    private var recordContext: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                Text("Your focus record")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Focused time and completed sessions stay readable without scores, levels, or competition. Protected only when blocking was confirmed.")
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                routeButton(
                    title: "Start Focus",
                    detail: "Return to the existing focus controls",
                    symbol: "timer"
                ) {
                    onSelectFocus()
                }

                routeButton(
                    title: "Review blockers",
                    detail: "Check apps, sites, and protection",
                    symbol: "shield"
                ) {
                    selectedDestination = .blocks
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

    private func routeButton(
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
