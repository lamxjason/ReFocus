#if os(iOS)
import SwiftUI
import FamilyControls
import ManagedSettings

struct AppSelectionRemovalRail: View {
    let selection: FamilyActivitySelection
    let accentColor: Color
    let onClearAll: () -> Void
    let onRemoveApplication: (ApplicationToken) -> Void
    let onRemoveCategory: (ActivityCategoryToken) -> Void
    let onRemoveWebDomain: (WebDomainToken) -> Void

    private var appTokens: [ApplicationToken] {
        Array(selection.applicationTokens)
    }

    private var categoryTokens: [ActivityCategoryToken] {
        Array(selection.categoryTokens)
    }

    private var webDomainTokens: [WebDomainToken] {
        Array(selection.webDomainTokens)
    }

    private var hasTokens: Bool {
        !appTokens.isEmpty || !categoryTokens.isEmpty || !webDomainTokens.isEmpty
    }

    private var tokenCount: Int {
        appTokens.count + categoryTokens.count + webDomainTokens.count
    }

    private var selectionBreakdown: String {
        var parts: [String] = []

        if !appTokens.isEmpty {
            parts.append("\(appTokens.count) \(appTokens.count == 1 ? "app" : "apps")")
        }

        if !categoryTokens.isEmpty {
            parts.append("\(categoryTokens.count) \(categoryTokens.count == 1 ? "category" : "categories")")
        }

        if !webDomainTokens.isEmpty {
            parts.append("\(webDomainTokens.count) \(webDomainTokens.count == 1 ? "website" : "websites")")
        }

        return parts.joined(separator: ", ")
    }

    var body: some View {
        if hasTokens {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                        Text("Selected blockers")
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(selectionBreakdown)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Button(role: .destructive) {
                        onClearAll()
                    } label: {
                        Text("Clear all")
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(accentColor)
                            .padding(.horizontal, DesignSystem.Spacing.md)
                            .frame(minHeight: 44)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.9))
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Deselect all selected Screen Time targets")
                }

                VStack(alignment: .leading, spacing: 0) {
                    tokenGroup(title: "Apps", tokens: appTokens) { token in
                        appRow(token)
                    }

                    tokenGroup(title: "Categories", tokens: categoryTokens) { token in
                        categoryRow(token)
                    }

                    tokenGroup(title: "Sites", tokens: webDomainTokens) { token in
                        webDomainRow(token)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous))
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                        .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.72))
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.xl, elevated: true, shadowRadius: 16)
            .accessibilityElement(children: .contain)
        }
    }

    @ViewBuilder
    private func tokenGroup<Token: Hashable, RowContent: View>(
        title: String,
        tokens: [Token],
        @ViewBuilder rowContent: @escaping (Token) -> RowContent
    ) -> some View {
        if !tokens.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Spacer(minLength: DesignSystem.Spacing.sm)
                }
                .padding(.horizontal, DesignSystem.Spacing.md)
                .padding(.top, DesignSystem.Spacing.md)
                .padding(.bottom, DesignSystem.Spacing.xxs)

                VStack(spacing: 0) {
                    ForEach(tokens, id: \.self) { token in
                        rowContent(token)
                    }
                }
            }
        }
    }

    private func appRow(_ token: ApplicationToken) -> some View {
        tokenRow {
            ScreenTimeTokenIdentityIcon {
                Label(token)
                    .labelStyle(.iconOnly)
            }
        } title: {
            Label(token)
                .labelStyle(.titleOnly)
        } onRemove: {
            onRemoveApplication(token)
        }
        .accessibilityLabel("Deselect selected app")
        .accessibilityHint("Removes this blocker from the local Screen Time selection.")
    }

    private func categoryRow(_ token: ActivityCategoryToken) -> some View {
        tokenRow {
            ScreenTimeTokenIdentityIcon {
                Label(token)
                    .labelStyle(.iconOnly)
            }
        } title: {
            Label(token)
                .labelStyle(.titleOnly)
        } onRemove: {
            onRemoveCategory(token)
        }
        .accessibilityLabel("Deselect selected category")
        .accessibilityHint("Removes this blocker from the local Screen Time selection.")
    }

    private func webDomainRow(_ token: WebDomainToken) -> some View {
        tokenRow {
            ScreenTimeTokenIdentityIcon {
                Label(token)
                    .labelStyle(.iconOnly)
            }
        } title: {
            Label(token)
                .labelStyle(.titleOnly)
        } onRemove: {
            onRemoveWebDomain(token)
        }
        .accessibilityLabel("Deselect selected website")
        .accessibilityHint("Removes this blocker from the local Screen Time selection.")
    }

    private func tokenRow<IconContent: View, TitleContent: View>(
        @ViewBuilder icon: () -> IconContent,
        @ViewBuilder title: () -> TitleContent,
        onRemove: @escaping () -> Void
    ) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            icon()
                .frame(width: 36, height: 36)

            title()
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(role: .destructive) {
                onRemove()
            } label: {
                Image(systemName: ReFocusIconography.AppSelection.removeTarget)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .frame(width: 44, height: 44, alignment: .center)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Deselect")
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(DesignSystem.Colors.borderSubtle.opacity(0.58))
                .frame(height: 0.5)
                .padding(.leading, 58)
        }
    }
}

private struct ScreenTimeTokenIdentityIcon<Content: View>: View {
    var size: CGFloat = 32
    @ViewBuilder var content: () -> Content

    var body: some View {
        // FamilyControls labels already draw real app/category/site artwork.
        content()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
#endif
