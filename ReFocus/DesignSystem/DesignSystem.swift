import SwiftUI

// MARK: - Design Tokens

/// ReFocus Design System
/// Quiet, focused, and ownable - a blocker that feels simple before it feels technical.
/// Paper, ink actions, and quiet steel attention states. Red is reserved for destructive moments.
enum DesignSystem {

    // MARK: - Colors (Paper Mode)

    enum Colors {
        // Backgrounds - neutral paper, deliberately not green, olive, cream, or slate.
        static let background = Color(hex: "F6F7FB")
        static let backgroundElevated = Color(hex: "FFFFFF")
        static let backgroundCard = Color(hex: "FFFFFF")
        static let backgroundCardHover = Color(hex: "EEF1F6")
        static let backgroundSubtle = Color(hex: "ECEFF5")

        // Product accents - ink is action/selection, steel is reserved for sync/proof.
        // Color stays rare so the app feels like one calm consumer product.
        static let brand = Color(hex: "101114")
        static let accent = Color(hex: "101114")
        static let accentMuted = Color(hex: "687083")
        static let accentSubtle = accent.opacity(0.10)
        static let info = Color(hex: "626874")

        // Signature signals for custom marks and proof states.
        // pearSignal/tideSignal stay as compatibility names for older call sites.
        static let pearSignal = brand
        static let tideSignal = info
        static let sunSignal = Color(hex: "6F7480")
        static let roseSignal = Color(hex: "8E4D5A")
        static let inkLine = Color(hex: "DDE2EA")

        // Legacy signal aliases kept neutral so old call sites cannot reintroduce mixed-color chrome.
        static let signalBlue = brand
        static let signalCoral = textSecondary
        static let signalAqua = brand
        static let signalLilac = backgroundSubtle

        // Status indicators - neutral by design so screens do not become multicolor dashboards.
        // Warning/caution is steel, not amber; error/destructive is a restrained rose.
        static let positive = brand
        static let caution = sunSignal
        static let negative = roseSignal

        // Legacy aliases for compatibility
        static let success = positive
        static let warning = caution
        static let error = negative
        static let destructive = negative

        // Text - Precise hierarchy
        static let textPrimary = Color(hex: "101114")
        static let textSecondary = Color(hex: "5C6270")
        static let textTertiary = Color(hex: "8A92A1")
        static let textMuted = Color(hex: "AEB4C0")

        // Borders - Subtle definition
        static let border = Color(hex: "DDE2EA")
        static let borderSubtle = Color(hex: "E8ECF2")
        static let borderFocused = accent.opacity(0.36)

        // Gradients - Used sparingly
        static let subtleGradient = LinearGradient(
            colors: [Color(hex: "FFFFFF"), Color(hex: "F6F7FB")],
            startPoint: .top,
            endPoint: .bottom
        )

        // Timer ring - Clean, professional
        static let timerRingBackground = Color(hex: "D8DEE8")
        static let timerRingProgress = brand

        // Soft glow for depth (use sparingly)
        static let softGlow = accent.opacity(0.06)

        // For mode colors (user customizable)
        static func modeAccent(_ hex: String) -> Color {
            Color(hex: hex)
        }

        // Legacy compatibility
        static let accentSoft = accentSubtle
        static let accentGlow = accent.opacity(0.3)
        static let accentGradient = LinearGradient(
            colors: [Color(hex: "101114"), Color(hex: "343842")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        static let timerRingGlow = accent.opacity(0.18)

        static let focusSurfaceGradient = LinearGradient(
            colors: [
                Color(hex: "FFFFFF"),
                Color(hex: "F7F8FA")
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let linkedDeviceGradient = LinearGradient(
            colors: [
                Color(hex: "FFFFFF"),
                Color(hex: "F7F8FA")
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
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
        static let section: CGFloat = 40  // Between major sections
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

    // MARK: - Typography (Modern, Neutral Sans-Serif)

    enum Typography {
        // Timer - Precise, authoritative numbers
        static let timerLarge = Font.system(size: 72, weight: .light, design: .default)
        static let timerMedium = Font.system(size: 56, weight: .light, design: .default)
        static let timerSmall = Font.system(size: 40, weight: .light, design: .default)

        // Headings - Clear hierarchy
        static let title = Font.system(size: 28, weight: .semibold, design: .default)
        static let headline = Font.system(size: 20, weight: .semibold, design: .default)
        static let subheadline = Font.system(size: 17, weight: .medium, design: .default)

        // Body - Clean, readable
        static let body = Font.system(size: 15, weight: .regular, design: .default)
        static let bodyMedium = Font.system(size: 15, weight: .medium, design: .default)
        static let callout = Font.system(size: 14, weight: .regular, design: .default)
        static let caption = Font.system(size: 12, weight: .regular, design: .default)
        static let captionMedium = Font.system(size: 12, weight: .medium, design: .default)

        // Numbers - Monospace for precision
        static let metric = Font.system(size: 32, weight: .medium, design: .monospaced)
        static let metricSmall = Font.system(size: 20, weight: .medium, design: .monospaced)
        static let metricLabel = Font.system(size: 11, weight: .medium, design: .default)

        // Labels - Uppercase tracking
        static let label = Font.system(size: 11, weight: .semibold, design: .default)

        // Button
        static let button = Font.system(size: 15, weight: .semibold, design: .default)
        static let buttonSmall = Font.system(size: 13, weight: .semibold, design: .default)
    }

    // MARK: - Animation (Subtle, Professional)

    enum Animation {
        static let quick = SwiftUI.Animation.easeOut(duration: 0.12)
        static let standard = SwiftUI.Animation.easeInOut(duration: 0.20)
        static let smooth = SwiftUI.Animation.easeInOut(duration: 0.30)
        static let spring = SwiftUI.Animation.spring(response: 0.30, dampingFraction: 0.85)
        static let springSubtle = SwiftUI.Animation.spring(response: 0.25, dampingFraction: 0.90)
    }

    // MARK: - Sizes

    enum Sizes {
        static let buttonHeight: CGFloat = 52
        static let buttonHeightSmall: CGFloat = 40
        static let buttonHeightCompact: CGFloat = 36
        static let iconSize: CGFloat = 20
        static let iconSizeSmall: CGFloat = 16
        static let timerRingSize: CGFloat = 260
        static let timerRingStroke: CGFloat = 4

        // iOS regular-width composition
        static let iOSReadableMaxWidth: CGFloat = 760
        static let iOSFocusedMaxWidth: CGFloat = 620

        // macOS specific
        static let sidebarWidth: CGFloat = 220
        static let macMinWidth: CGFloat = 900
        static let macMinHeight: CGFloat = 600
    }

    // MARK: - Effects

    enum Effects {
        static let accentGlow = Colors.accent.opacity(0.3)
        static let softGlow = Colors.softGlow

        static func glow(color: Color = Colors.accent, radius: CGFloat = 20) -> some View {
            EmptyView()
        }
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

    /// Extract hue component from color (0.0 - 1.0)
    var hueComponent: Double {
        #if os(iOS)
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(self).getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        return Double(hue)
        #elseif os(macOS)
        let nsColor = NSColor(self).usingColorSpace(.deviceRGB) ?? NSColor(self)
        return Double(nsColor.hueComponent)
        #else
        return 0.5
        #endif
    }
}

// MARK: - Professional Button Styles

struct PrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true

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
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(DesignSystem.Animation.quick, value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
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
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(DesignSystem.Animation.quick, value: configuration.isPressed)
    }
}

struct ColoredPrimaryButtonStyle: ButtonStyle {
    let color: Color
    var isEnabled: Bool = true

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
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(DesignSystem.Animation.quick, value: configuration.isPressed)
    }
}

struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignSystem.Typography.button)
            .foregroundStyle(DesignSystem.Colors.negative)
            .frame(height: DesignSystem.Sizes.buttonHeight)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.negative.opacity(0.12))
            }
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(DesignSystem.Animation.quick, value: configuration.isPressed)
    }
}

// MARK: - Button Style Extensions

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

extension ButtonStyle where Self == DestructiveButtonStyle {
    static var destructive: DestructiveButtonStyle { DestructiveButtonStyle() }
}

// MARK: - Cross-Device Setup

struct ReFocusTogetherSetupStep {
    let title: String
    let detail: String
    let status: String
    let icon: String
    let websiteDomains: [String]
    let color: Color
    let action: (() -> Void)?

    init(
        title: String,
        detail: String,
        status: String,
        icon: String,
        websiteDomains: [String] = [],
        color: Color = DesignSystem.Colors.accent,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.detail = detail
        self.status = status
        self.icon = icon
        self.websiteDomains = websiteDomains
        self.color = color
        self.action = action
    }
}

struct ReFocusTogetherSetupCard: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let steps: [ReFocusTogetherSetupStep]
    let primaryTitle: String
    let primaryIcon: String
    let footnote: String?
    let maxWidth: CGFloat?
    let primaryAction: () -> Void

    init(
        eyebrow: String = "How it works",
        title: String = "Mac and iPhone",
        subtitle: String,
        steps: [ReFocusTogetherSetupStep],
        primaryTitle: String,
        primaryIcon: String = "arrow.right",
        footnote: String? = "App blocking stays separate on each device.",
        maxWidth: CGFloat? = nil,
        primaryAction: @escaping () -> Void
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.steps = steps
        self.primaryTitle = primaryTitle
        self.primaryIcon = primaryIcon
        self.footnote = footnote
        self.maxWidth = maxWidth
        self.primaryAction = primaryAction
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            ViewThatFits(in: .horizontal) {
                headerRow

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    headerTitle
                    primaryButton
                }
            }

            if !steps.isEmpty {
                stepsList
            }

            if let footnote {
                Text(footnote)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .frame(maxWidth: maxWidth ?? .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            headerTitle

            Spacer(minLength: DesignSystem.Spacing.md)

            primaryButton
                .frame(maxWidth: 190)
        }
    }

    private var headerTitle: some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            ReFocusLinkMark(size: 30, tone: .idle)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .layoutPriority(1)
        }
    }

    private var primaryButton: some View {
        Button(action: primaryAction) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Text(primaryTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Image(systemName: primaryIcon)
                    .font(.system(size: 12, weight: .bold))
            }
            .foregroundStyle(DesignSystem.Colors.background)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .frame(height: 38)
            .background {
                Capsule(style: .continuous)
                    .fill(DesignSystem.Colors.accent)
            }
        }
        .buttonStyle(.plain)
    }

    private var stepsList: some View {
        VStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                statusPill(step)

                if index < steps.count - 1 {
                    Divider()
                        .background(DesignSystem.Colors.borderSubtle)
                        .padding(.leading, 30)
                }
            }
        }
    }

    private func statusPill(_ step: ReFocusTogetherSetupStep) -> some View {
        let stepTone = step.color

        return Button(action: { step.action?() }) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                setupStepIcon(step, tone: stepTone)

                VStack(alignment: .leading, spacing: 1) {
                    Text(compactStepTitle(step.title))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(step.detail)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .layoutPriority(1)

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(step.status)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 8)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .fill(Color.clear)
            }
        }
        .buttonStyle(.plain)
        .disabled(step.action == nil)
    }

    @ViewBuilder
    private func setupStepIcon(_ step: ReFocusTogetherSetupStep, tone: Color) -> some View {
        if !step.websiteDomains.isEmpty {
            WebsiteFaviconStack(
                domains: step.websiteDomains,
                maxVisible: 2,
                size: 22,
                spacing: -7,
                style: .compact
            )
            .frame(width: 32, height: 24, alignment: .leading)
            .accessibilityHidden(true)
        } else {
            Image(systemName: step.icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tone)
                .frame(width: 18)
        }
    }

    private func compactStepTitle(_ title: String) -> String {
        if title.localizedCaseInsensitiveContains("websites") { return "Websites" }
        if title.localizedCaseInsensitiveContains("iPhone") { return "iPhone" }
        if title.localizedCaseInsensitiveContains("Mac") { return "Mac" }
        if title.localizedCaseInsensitiveContains("device") { return "Device" }
        return title
    }

    private var accessibilitySummary: String {
        let statuses = steps.map { "\($0.title): \($0.status)" }.joined(separator: ", ")
        if let footnote {
            return "\(title). \(subtitle). \(statuses). \(footnote)"
        }
        return "\(title). \(subtitle). \(statuses)"
    }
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

// MARK: - Platform Compatibility

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
