import SwiftUI

// MARK: - Cohesive Color System
// Design Philosophy:
// 1. One product action color; mode color is metadata, not app chrome
// 2. Consistent dark calm shell everywhere
// 3. Premium badge: quiet light action, subtle, consistent
// 4. Mode pills use focusGlassCard + product tokens (no mode-owned chrome)
// 5. Cards use subtle elevation, not color

enum AppTheme {
    // MARK: - Core Palette (Never Changes)

    /// More elevated surface
    static let elevatedBackground = DesignSystem.Colors.backgroundElevated

    // MARK: - Text Colors

    static let textPrimary = DesignSystem.Colors.textPrimary
    static let textSecondary = DesignSystem.Colors.textSecondary
    static let textMuted = DesignSystem.Colors.textMuted

    // MARK: - Status Colors

    static let success = DesignSystem.Colors.success
    static let warning = DesignSystem.Colors.warning
}

// MARK: - Plan Badge Component

struct PremiumBadge: View {
    var body: some View {
        Text("Plan")
            .font(DesignSystem.Typography.metricLabel)
            .foregroundStyle(DesignSystem.Colors.background)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background {
                Capsule()
                    .fill(DesignSystem.Colors.accent.opacity(0.92))
            }
    }
}

// MARK: - Frosted Button Style

struct FrostedButtonStyle: ButtonStyle {
    var isProminent: Bool = true
    /// Optional label tint for quiet secondary actions (e.g. calm “Leave early”).
    var labelColor: Color? = nil
    /// Optional quiet edge for secondary actions (e.g. rose “Leave early”).
    var borderColor: Color? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let secondaryBorder = borderColor
            ?? (pressed ? DesignSystem.Colors.border : DesignSystem.Colors.borderSubtle)

        configuration.label
            .font(DesignSystem.Typography.button)
            .foregroundStyle(
                labelColor
                    ?? (isProminent
                        ? DesignSystem.Colors.background
                        : DesignSystem.Colors.textPrimary)
            )
            .frame(maxWidth: .infinity)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .background {
                if isProminent {
                    Capsule(style: .continuous)
                        .fill(
                            DesignSystem.Colors.textPrimary.opacity(
                                pressed
                                    ? DesignSystem.Interaction.pressFillDim
                                    : 0.95
                            )
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    pressed
                                        ? DesignSystem.Interaction.pressEdgeHighlight
                                        : DesignSystem.Interaction.idleEdgeHighlight,
                                    lineWidth: 1
                                )
                        }
                } else {
                    Capsule(style: .continuous)
                        .fill(
                            reduceTransparency
                                ? AnyShapeStyle(DesignSystem.Colors.backgroundCard)
                                : AnyShapeStyle(.ultraThinMaterial)
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .fill(
                                    DesignSystem.Colors.backgroundCard.opacity(
                                        pressed ? 0.42 : 0.55
                                    )
                                )
                        }
                        .overlay {
                            Capsule(style: .continuous)
                                .fill(
                                    (labelColor ?? .clear).opacity(pressed ? 0.06 : 0.10)
                                )
                        }
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(secondaryBorder, lineWidth: 1)
                        }
                }
            }
            .shadow(
                color: pressed
                    ? DesignSystem.Interaction.pressDepthShadow
                    : DesignSystem.Interaction.idleDepthShadow.opacity(isProminent ? 1 : 0.45),
                radius: pressed
                    ? DesignSystem.Interaction.pressShadowRadius
                    : (isProminent ? DesignSystem.Interaction.idleShadowRadius : 8),
                x: 0,
                y: pressed
                    ? DesignSystem.Interaction.pressShadowY
                    : (isProminent ? DesignSystem.Interaction.idleShadowY : 3)
            )
            .scaleEffect(
                pressed && !reduceMotion
                    ? DesignSystem.Interaction.pressScale
                    : 1.0
            )
            .opacity(pressed ? DesignSystem.Interaction.pressOpacity : 1.0)
            .animation(
                ReFocusMotion.animation(ReFocusMotion.press, reduceMotion: reduceMotion),
                value: pressed
            )
    }
}

// MARK: - Frosted Start Button

struct FrostedStartButton: View {
    let title: String
    var accentColor: Color = DesignSystem.Colors.accent
    var isLocked: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: isLocked ? "lock.fill" : ReFocusIconography.Tab.focus)
                    .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .accessibilityHidden(true)
                Text(title)
                    .font(DesignSystem.Typography.button)
            }
        }
        .buttonStyle(FrostedStartButtonStyle())
        .accessibilityLabel(isLocked ? "\(title) with strict mode enabled" : title)
        .accessibilityHint("Double tap to \(title.lowercased())")
    }
}

/// Paper (`F2F3F7`) start chrome with ink label — Opal/Calm primary action on dark.
private struct FrostedStartButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        // Always paper fill so Start Focus stays ink-on-paper.
        let paper = DesignSystem.Colors.brand
        let ink = DesignSystem.Colors.background

        configuration.label
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .background {
                Capsule(style: .continuous)
                    .fill(
                        paper.opacity(
                            pressed
                                ? DesignSystem.Interaction.pressFillDim
                                : 1
                        )
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                pressed
                                    ? DesignSystem.Interaction.pressEdgeHighlight
                                    : DesignSystem.Interaction.idleEdgeHighlight,
                                lineWidth: 1
                            )
                    }
            }
            .shadow(
                color: pressed
                    ? DesignSystem.Interaction.pressDepthShadow
                    : DesignSystem.Interaction.idleDepthShadow,
                radius: pressed
                    ? DesignSystem.Interaction.pressShadowRadius
                    : DesignSystem.Interaction.idleShadowRadius,
                x: 0,
                y: pressed
                    ? DesignSystem.Interaction.pressShadowY
                    : DesignSystem.Interaction.idleShadowY
            )
            .shadow(
                color: paper.opacity(pressed ? 0.08 : 0.18),
                radius: pressed ? 6 : 12,
                x: 0,
                y: pressed ? 2 : 4
            )
            .scaleEffect(
                pressed && !reduceMotion
                    ? DesignSystem.Interaction.pressScale
                    : 1.0
            )
            .opacity(pressed ? DesignSystem.Interaction.pressOpacity : 1.0)
            .animation(
                ReFocusMotion.animation(ReFocusMotion.press, reduceMotion: reduceMotion),
                value: pressed
            )
    }
}

// MARK: - Setting Row

struct SettingRow<Content: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    var subtitle: String? = nil
    var showPremiumBadge: Bool = false
    @ViewBuilder let trailing: () -> Content

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .regular))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(iconColor)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    if showPremiumBadge {
                        PremiumBadge()
                    }
                }

                if let subtitle {
                    Text(subtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            trailing()
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(subtitle != nil ? "\(title), \(subtitle!)" : title)
    }
}

#Preview("Cohesive Design") {
    ZStack {
        DesignSystem.Colors.background.ignoresSafeArea()

        ScrollView {
            VStack(spacing: 16) {
                // Premium Badge
                HStack {
                    Text("Plan Feature")
                        .foregroundStyle(.white)
                    PremiumBadge()
                }

                // Setting rows with consistent accent
                let accent = DesignSystem.Colors.accent

                SettingRow(
                    icon: "lock.fill",
                    iconColor: accent,
                    title: "Session Lock",
                    subtitle: "Lock sessions with paid exit",
                    showPremiumBadge: true
                ) {
                    Toggle("", isOn: .constant(true))
                        .tint(accent)
                }

                SettingRow(
                    icon: "shield",
                    iconColor: accent,
                    title: "Regret Prevention",
                    subtitle: "Auto-block during vulnerable hours"
                ) {
                    Toggle("", isOn: .constant(false))
                        .tint(accent)
                }
            }
            .padding()
        }
    }
}
