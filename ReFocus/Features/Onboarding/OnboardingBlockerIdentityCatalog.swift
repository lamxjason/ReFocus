import SwiftUI

/// Quiet featured identities. Tap writes a site through `addWebsite`, not a pack.
struct OnboardingBlockerIdentityCatalog: View {
    let existingDomains: [String]
    let onAdd: (BlockerIdentity) -> Void

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 112), spacing: DesignSystem.Spacing.xs)],
            spacing: DesignSystem.Spacing.xs
        ) {
            ForEach(OnboardingSiteAddPlanner.featuredIdentities) { identity in
                identityChip(identity)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func identityChip(_ identity: BlockerIdentity) -> some View {
        let saved = OnboardingSiteAddPlanner.isIdentitySaved(
            identity,
            existingDomains: existingDomains
        )

        return Button {
            onAdd(identity)
        } label: {
            HStack(spacing: DesignSystem.Spacing.xxs) {
                if let domain = identity.domains.first {
                    WebsiteFavicon(domain: domain, size: 16, style: .bare)
                }
                Text(identity.displayName)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(
                        saved
                            ? DesignSystem.Colors.textPrimary
                            : DesignSystem.Colors.textSecondary
                    )
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(saved)
        .accessibilityLabel(identity.displayName)
        .accessibilityValue(saved ? OnboardingSiteAddPlanner.savedDetail : "")
        .accessibilityHint("Saves this site for Focus")
    }
}
