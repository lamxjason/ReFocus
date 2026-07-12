import SwiftUI

// MARK: - Cohesive Color System
// Design Philosophy:
// 1. One product action color; mode color is metadata, not app chrome
// 2. Consistent paper backgrounds everywhere
// 3. Premium badge: quiet ink action, subtle, consistent
// 4. Gradients ONLY for mode selection pills when a mode explicitly owns them
// 5. Cards use subtle elevation, not color

enum AppTheme {
    // MARK: - Core Palette (Never Changes)

    /// Paper background
    static let background = DesignSystem.Colors.background

    /// Slightly elevated card background
    static let cardBackground = DesignSystem.Colors.backgroundCard

    /// More elevated surface
    static let elevatedBackground = DesignSystem.Colors.backgroundElevated

    /// Subtle border color
    static let border = DesignSystem.Colors.border

    // MARK: - Text Colors

    static let textPrimary = DesignSystem.Colors.textPrimary
    static let textSecondary = DesignSystem.Colors.textSecondary
    static let textMuted = DesignSystem.Colors.textMuted

    // MARK: - Premium Badge (Always consistent)

    static let premiumBadgeBackground = DesignSystem.Colors.accent
    static let premiumBadgeText = DesignSystem.Colors.backgroundElevated

    // MARK: - Status Colors

    static let success = DesignSystem.Colors.success
    static let warning = DesignSystem.Colors.warning
    static let error = DesignSystem.Colors.error
}

// MARK: - Mode Accent Colors

/// Each mode has one optional identity color. Global chrome stays on the product tokens.
enum ModeAccent {
    case quickFocus    // White action
    case deepWork      // Quiet steel
    case pomodoro      // Warm amber
    case zen           // Warm Stone
    case night         // Quiet steel
    case custom(Color) // User-defined

    var color: Color {
        switch self {
        case .quickFocus:
            return DesignSystem.Colors.accent
        case .deepWork:
            return Color(hex: "A9ADB8")
        case .pomodoro:
            return DesignSystem.Colors.warning
        case .zen:
            return DesignSystem.Colors.brand
        case .night:
            return Color(hex: "A9ADB8")
        case .custom(let color):
            return color
        }
    }

    /// Subtle tint for backgrounds (10% opacity)
    var tint: Color {
        color.opacity(0.1)
    }

    /// Soft background (15% opacity)
    var soft: Color {
        color.opacity(0.15)
    }

    /// Gradient for mode pills only
    var gradient: LinearGradient {
        LinearGradient(
            colors: [
                color,
                color.opacity(0.8)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - FocusMode Extension

extension FocusMode {
    /// Get the accent based on mode color
    var accent: ModeAccent {
        // Use the effectiveGradient for consistency
        return .custom(primaryColor)
    }

    /// Simple gradient from mode color (for pills only)
    var modeGradient: LinearGradient {
        // Use effectiveGradient to respect themeGradient setting
        let theme = effectiveGradient
        return LinearGradient(
            colors: [
                Color(hex: theme.primaryHex),
                Color(hex: theme.secondaryHex)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Plan Badge Component

struct PremiumBadge: View {
    var body: some View {
        Text("Plan")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(AppTheme.premiumBadgeText)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background {
                Capsule()
                    .fill(AppTheme.premiumBadgeBackground)
            }
    }
}

// MARK: - Accent-Aware Card

struct AccentCard<Content: View>: View {
    let accent: Color
    let isHighlighted: Bool
    @ViewBuilder let content: () -> Content

    init(
        accent: Color = DesignSystem.Colors.accent,
        isHighlighted: Bool = false,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.accent = accent
        self.isHighlighted = isHighlighted
        self.content = content
    }

    var body: some View {
        content()
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isHighlighted ? accent.opacity(0.1) : AppTheme.cardBackground)
            }
            .overlay {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .strokeBorder(accent.opacity(0.3), lineWidth: 1)
                }
            }
    }
}

// MARK: - Mode Pill (Gradient allowed here)

struct ModePill: View {
    let mode: FocusMode
    let isSelected: Bool
    let action: () -> Void

    private var modeColor: Color {
        mode.primaryColor
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: mode.icon)
                    .font(.system(size: 12, weight: .medium))

                Text(mode.displayName)
                    .font(.system(size: 13, weight: .semibold))

                if mode.isStrictMode {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10))
                }
            }
            .foregroundStyle(isSelected ? DesignSystem.Colors.background : AppTheme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    // Gradient only when selected
                    Capsule()
                        .fill(mode.modeGradient)
                } else {
                    // Dark pill when not selected
                    Capsule()
                        .fill(AppTheme.cardBackground)
                        .overlay {
                            Capsule()
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        }
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Frosted Button Style

struct FrostedButtonStyle: ButtonStyle {
    var isProminent: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(isProminent ? .black : .white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                if isProminent {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(.white.opacity(0.95))
                } else {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 28)
                                .stroke(.white.opacity(0.2), lineWidth: 1)
                        }
                }
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Accent Button

struct AccentButton: View {
    let title: String
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(accent)
                }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Frosted Start Button

struct FrostedStartButton: View {
    let title: String
    var accentColor: Color = .white
    var isLocked: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(DesignSystem.Colors.background)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                RoundedRectangle(cornerRadius: 28)
                    .fill(DesignSystem.Colors.accent)
            }
            .shadow(color: Color.black.opacity(0.26), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isLocked ? "\(title) with strict mode enabled" : title)
        .accessibilityHint("Double tap to \(title.lowercased())")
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
            // Icon
            Image(systemName: icon)
                .font(.system(size: 16, weight: .regular))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(iconColor)
                .frame(width: 28, height: 28)

            // Text
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(AppTheme.textPrimary)

                    if showPremiumBadge {
                        PremiumBadge()
                    }
                }

                if let subtitle {
                    Text(subtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Spacer()

            trailing()
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(AppTheme.cardBackground)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(subtitle != nil ? "\(title), \(subtitle!)" : title)
    }
}

// MARK: - Legacy Gradient Support (for backward compatibility)

enum RichGradients {
    static let coral = LinearGradient(
        colors: [Color(hex: "E8ECF2"), Color(hex: "C7CDD8")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let ocean = LinearGradient(
        colors: [Color(hex: "2B2E34"), Color(hex: "687083")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let twilight = LinearGradient(
        colors: [Color(hex: "2A2A30"), Color(hex: "A9ADB8")],
        startPoint: .top,
        endPoint: .bottom
    )

    static let ink = LinearGradient(
        colors: [Color(hex: "17171C"), Color(hex: "303039")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let midnight = LinearGradient(
        colors: [Color(hex: "17171C"), Color(hex: "303039")],
        startPoint: .top,
        endPoint: .bottom
    )

    static let stone = LinearGradient(
        colors: [Color(hex: "F7F8FA"), Color(hex: "A8ADB7")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let aurora = LinearGradient(
        colors: [Color(hex: "2B2E34"), Color(hex: "7A828E")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let sunset = LinearGradient(
        colors: [Color(hex: "DDE2EA"), Color(hex: "B8BEC9")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

#Preview("Cohesive Design") {
    ZStack {
        AppTheme.background.ignoresSafeArea()

        ScrollView {
            VStack(spacing: 16) {
                // Premium Badge
                HStack {
                    Text("Plan Feature")
                        .foregroundStyle(.white)
                    PremiumBadge()
                }

                // Setting rows with consistent accent
                let accent = ModeAccent.quickFocus.color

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

                // Accent button
                AccentButton(title: "Start Focus", accent: accent) {}
                    .padding(.top, 20)
            }
            .padding()
        }
    }
}
