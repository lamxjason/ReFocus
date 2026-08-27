import SwiftUI

/// Featured identities the other device can actually enforce.
/// Selecting one writes sites (and Mac bundle IDs). It does not claim
/// iPhone Screen Time applied a token.
struct BlockerIdentityCatalogSection: View {
    let savedDomains: Set<String>
    let onToggle: (BlockerIdentity, Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Across devices")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text("Sites sync. iPhone apps still need Screen Time.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(BlockerIdentityCatalog.featured) { identity in
                identityRow(identity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Across devices")
    }

    private func identityRow(_ identity: BlockerIdentity) -> some View {
        let selected = isSelected(identity)
        return Button {
            onToggle(identity, !selected)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                WebsiteFavicon(
                    domain: identity.domains.first ?? identity.id,
                    size: 28,
                    style: .bare
                )
                Text(identity.displayName)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Spacer(minLength: DesignSystem.Spacing.sm)
                Text(selected ? "Saved" : "Add")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(identity.displayName)
        .accessibilityValue(selected ? "Saved" : "Add")
        .accessibilityHint("Saves matching sites on every device")
    }

    private func isSelected(_ identity: BlockerIdentity) -> Bool {
        identity.domains.contains { domain in
            savedDomains.contains(WebsiteDomainMatcher.normalize(domain))
        }
    }
}

enum BlockerIdentityCatalogActions {
    @MainActor
    static func apply(
        _ identity: BlockerIdentity,
        selected: Bool,
        websites: WebsiteSyncManager
    ) async {
        if selected {
            for domain in identity.domains {
                _ = try? await websites.addWebsite(domain)
            }
            #if os(macOS)
            for bundleId in identity.macBundleIds {
                MacAppBlocker.shared.addBlockedApp(
                    BlockedMacApp(bundleId: bundleId, name: identity.displayName)
                )
            }
            #endif
        } else {
            for domain in identity.domains {
                try? await websites.removeWebsite(domain: domain)
            }
        }
    }
}
