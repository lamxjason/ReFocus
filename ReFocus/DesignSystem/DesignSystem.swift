import SwiftUI

// MARK: - Design Tokens

/// ReFocus Design System
/// Quiet, focused, and ownable — a blocker that feels like a calm place.
/// Dark calm shell, light actions, quiet steel attention states.
/// Red is reserved for destructive moments.
enum DesignSystem {

    // MARK: - Colors (Dark Calm Shell)

    enum Colors {
        // Backgrounds — near-black atmosphere, charcoal glass surfaces.
        static let background = Color(hex: "0B0C0F")
        static let backgroundElevated = Color(hex: "16171C")
        static let backgroundCard = Color(hex: "1C1D22")
        static let backgroundCardHover = Color(hex: "262830")
        static let backgroundSubtle = Color(hex: "121318")

        // Product accents — soft light action on dark (one product action color).
        // Steel stays reserved for sync/proof; color stays rare.
        static let brand = Color(hex: "F2F3F7")
        static let accent = Color(hex: "F2F3F7")
        static let accentMuted = Color(hex: "9AA1AE")
        static let accentSubtle = accent.opacity(0.12)
        static let info = Color(hex: "8B919E")

        // Signature signals for custom marks and proof states.
        static let sunSignal = Color(hex: "8A909C")
        static let roseSignal = Color(hex: "C47884")
        // Status indicators — neutral by design.
        static let positive = brand
        static let caution = sunSignal
        static let negative = roseSignal

        // Legacy aliases for compatibility
        static let success = positive
        static let warning = caution
        static let destructive = negative

        // Text — Precise hierarchy on dark
        static let textPrimary = Color(hex: "F2F3F7")
        static let textSecondary = Color(hex: "9AA1AE")
        static let textTertiary = Color(hex: "8B919E")
        static let textMuted = Color(hex: "848A94")

        // Borders — Subtle definition on charcoal
        static let border = Color(hex: "2E3038")
        static let borderSubtle = Color(hex: "23252C")

        // Timer ring
        static let timerRingBackground = Color(hex: "2A2C34")

        // Legacy compatibility
        static let accentSoft = accentSubtle
    }

    // MARK: - Spacing (8pt Grid - Generous)

    enum Spacing {
        static let xxxs: CGFloat = 2
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        static let xxxl: CGFloat = 64
    }

    // MARK: - Corner Radius

    enum Radius {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let full: CGFloat = 9999
    }

    // MARK: - Typography (Calm editorial moments + Opal-clear UI sans)

    enum Typography {
        // Tokens scale with Dynamic Type.
        static let displayTitle = Font.system(.title, design: .serif).weight(.semibold)
        static let displayHeadline = Font.system(.title2, design: .serif).weight(.semibold)

        static var timerLarge: Font { scaled(size: 96, weight: .ultraLight, design: .default, relativeTo: .largeTitle) }
        static var timerSmall: Font { scaled(size: 44, weight: .ultraLight, design: .default, relativeTo: .title) }

        static let title = Font.system(.title).weight(.semibold)
        static let headline = Font.system(.title3).weight(.semibold)
        static let subheadline = Font.system(.body).weight(.medium)

        static var body: Font { scaled(size: 15, weight: .regular, design: .default, relativeTo: .body) }
        static var bodyMedium: Font { scaled(size: 15, weight: .medium, design: .default, relativeTo: .body) }
        static var callout: Font { scaled(size: 14, weight: .regular, design: .default, relativeTo: .callout) }
        static let caption = Font.system(.caption)
        static let captionMedium = Font.system(.caption).weight(.medium)

        static var metric: Font { scaled(size: 32, weight: .medium, design: .monospaced, relativeTo: .title) }
        static var metricSmall: Font { scaled(size: 20, weight: .medium, design: .monospaced, relativeTo: .title3) }
        static let metricLabel = Font.system(.caption2).weight(.medium)

        static let label = Font.system(.caption2).weight(.semibold)

        static var button: Font { scaled(size: 15, weight: .semibold, design: .default, relativeTo: .body) }
        static let buttonSmall = Font.system(.footnote).weight(.semibold)

        static func scaled(
            size: CGFloat,
            weight: Font.Weight,
            design: Font.Design,
            relativeTo textStyle: Font.TextStyle
        ) -> Font {
            ScaledSystemFont.font(size: size, weight: weight, design: design, relativeTo: textStyle)
        }
    }

    // MARK: - Animation (Subtle, Professional)

    enum Animation {
        static let quick = ReFocusMotion.press
        static let standard = ReFocusMotion.smallState
        static let spring = ReFocusMotion.sheetSpring
        static let springSubtle = ReFocusMotion.sheetSpring
    }

    // MARK: - Sizes

    enum Sizes {
        static let buttonHeight: CGFloat = 52
        static let buttonHeightSmall: CGFloat = 40
        static let primaryActionWidth: CGFloat = 248
        static let instrumentMaxWidth: CGFloat = 480
        static let iconSize: CGFloat = 20
        static let iconSizeSmall: CGFloat = 16
        static let timerRingStroke: CGFloat = 4

        // iOS regular-width composition
        static let iOSReadableMaxWidth: CGFloat = 760
        static let iOSFocusedMaxWidth: CGFloat = 620
    }

    // MARK: - Interaction (calm press / idle craft)

    /// Shared press and elevation tokens for frosted / primary / start-instrument actions.
    /// Keep feedback quiet — no bounce, no media-play cues.
    enum Interaction {
        static let pressScale: CGFloat = 0.97
        static let pressOpacity: Double = 0.94
        static let pressFillDim: Double = 0.82

        static let idleShadowRadius: CGFloat = 16
        static let idleShadowY: CGFloat = 8
        static let pressShadowRadius: CGFloat = 8
        static let pressShadowY: CGFloat = 3

        static let idleDepthShadow = Color.black.opacity(0.32)
        static let pressDepthShadow = Color.black.opacity(0.16)
        static let idleEdgeHighlight = Colors.background.opacity(0.16)
        static let pressEdgeHighlight = Colors.background.opacity(0.06)
    }
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Professional Button Styles

struct PrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignSystem.Typography.button)
            .foregroundStyle(DesignSystem.Colors.background)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isEnabled ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
            }
            .opacity(configuration.isPressed ? DesignSystem.Interaction.pressOpacity : 1.0)
            .scaleEffect(
                configuration.isPressed && !reduceMotion
                    ? DesignSystem.Interaction.pressScale
                    : 1.0
            )
            .animation(
                ReFocusMotion.animation(ReFocusMotion.press, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignSystem.Typography.button)
            .foregroundStyle(DesignSystem.Colors.textPrimary)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundCard)
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                    }
            }
            .opacity(configuration.isPressed ? DesignSystem.Interaction.pressOpacity : 1.0)
            .scaleEffect(
                configuration.isPressed && !reduceMotion
                    ? DesignSystem.Interaction.pressScale
                    : 1.0
            )
            .animation(
                ReFocusMotion.animation(ReFocusMotion.press, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}

struct ColoredPrimaryButtonStyle: ButtonStyle {
    let color: Color
    var isEnabled: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignSystem.Typography.button)
            .foregroundStyle(DesignSystem.Colors.background)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isEnabled ? color : color.opacity(0.4))
            }
            .opacity(configuration.isPressed ? DesignSystem.Interaction.pressOpacity : 1.0)
            .scaleEffect(
                configuration.isPressed && !reduceMotion
                    ? DesignSystem.Interaction.pressScale
                    : 1.0
            )
            .animation(
                ReFocusMotion.animation(ReFocusMotion.press, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}

/// Quiet press for the live start instrument. Idle and active share this.
/// Chrome stays on the label. Press scale is the interaction token.
struct FocusPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion
                    ? DesignSystem.Interaction.pressScale
                    : 1
            )
            .animation(
                ReFocusMotion.animation(ReFocusMotion.press, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}

// MARK: - Button Style Extensions

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

// MARK: - Responsive Layout Helpers

extension View {
    func refocusReadablePage(
        maxWidth: CGFloat = DesignSystem.Sizes.iOSReadableMaxWidth
    ) -> some View {
        self
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}
