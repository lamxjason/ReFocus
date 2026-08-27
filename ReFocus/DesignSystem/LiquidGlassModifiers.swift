import SwiftUI

// MARK: - Dark Glass View Modifiers

/// Charcoal glass matching FocusSessionView hero cards — material + quiet border.
struct FocusGlassCard: ViewModifier {
    var cornerRadius: CGFloat
    var elevated: Bool
    var selected: Bool
    var shadowRadius: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        reduceTransparency
                            ? AnyShapeStyle(DesignSystem.Colors.backgroundCard)
                            : AnyShapeStyle(.ultraThinMaterial)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                (elevated || selected
                                    ? DesignSystem.Colors.backgroundCardHover
                                    : DesignSystem.Colors.backgroundCard)
                                .opacity(reduceTransparency ? 1 : 0.78)
                            )
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        contrast == .increased
                            ? AnyShapeStyle(DesignSystem.Colors.textSecondary)
                            : AnyShapeStyle(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(selected ? 0.16 : 0.10),
                                        selected
                                            ? DesignSystem.Colors.accent.opacity(0.34)
                                            : DesignSystem.Colors.borderSubtle
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            ),
                        lineWidth: contrast == .increased ? 2 : (selected ? 1.5 : 1)
                    )
            }
            .shadow(
                color: Color.black.opacity(shadowRadius > 0 ? 0.28 : 0),
                radius: shadowRadius,
                x: 0,
                y: shadowRadius > 0 ? 12 : 0
            )
    }
}

// MARK: - View Extensions

extension View {
    /// Focus-session charcoal glass (material + borderSubtle / selected accent edge).
    func focusGlassCard(
        cornerRadius: CGFloat = DesignSystem.Radius.lg,
        elevated: Bool = false,
        selected: Bool = false,
        shadowRadius: CGFloat = 0
    ) -> some View {
        modifier(
            FocusGlassCard(
                cornerRadius: cornerRadius,
                elevated: elevated,
                selected: selected,
                shadowRadius: shadowRadius
            )
        )
    }

    /// Section header styling
    func sectionHeader() -> some View {
        self
            .font(DesignSystem.Typography.captionMedium)
            .foregroundStyle(DesignSystem.Colors.textTertiary)
            .textCase(.uppercase)
            .tracking(1)
    }
}
