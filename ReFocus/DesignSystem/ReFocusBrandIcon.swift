import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
#endif

struct ReFocusBrandIcon: View {
    enum Style {
        case aperture
        case sync
        case protection
        case proof
    }

    var size: CGFloat = 72
    var style: Style = .aperture

    var body: some View {
        brandGlyph
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var brandGlyph: some View {
        Image(systemName: symbolName)
            .font(.system(size: symbolSize, weight: symbolWeight))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(symbolColor)
    }

    private var symbolName: String {
        switch style {
        case .aperture:
            return "timer"
        case .sync:
            return "macbook.and.iphone"
        case .protection:
            return "shield"
        case .proof:
            return "checkmark.circle"
        }
    }

    private var symbolSize: CGFloat {
        switch style {
        case .sync:
            return size * 0.36
        case .aperture, .protection, .proof:
            return size * 0.40
        }
    }

    private var symbolWeight: Font.Weight {
        switch style {
        case .aperture, .sync, .protection:
            return .medium
        case .proof:
            return .semibold
        }
    }

    private var symbolColor: Color {
        switch style {
        case .aperture, .sync, .protection, .proof:
            return DesignSystem.Colors.brand
        }
    }
}

struct ReFocusHeroObject: View {
    var size: CGFloat = 124
    var isActive: Bool = false

    var body: some View {
        Image(systemName: "timer")
            .font(.system(size: max(18, size * 0.38), weight: .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(isActive ? DesignSystem.Colors.brand : DesignSystem.Colors.textSecondary)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct ReFocusLinkMark: View {
    enum Tone {
        case idle
        case synced
        case warning
    }

    enum Kind {
        case websiteList
        case devices
        case iphone
        case mac
    }

    var size: CGFloat = 48
    var tone: Tone = .idle
    var kind: Kind = .websiteList

    var body: some View {
        glyph
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        switch kind {
        case .websiteList:
            Image(systemName: symbolName)
                .font(.system(size: symbolSize, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(primary)
        case .devices, .iphone, .mac:
            Image(systemName: symbolName)
                .font(.system(size: symbolSize, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(primary)
        }
    }

    private var symbolName: String {
        switch kind {
        case .websiteList:
            return "globe"
        case .devices:
            return "macbook.and.iphone"
        case .iphone:
            return "iphone"
        case .mac:
            return "laptopcomputer"
        }
    }

    private var symbolSize: CGFloat {
        switch kind {
        case .websiteList:
            return size * 0.38
        case .devices:
            return size * 0.34
        case .iphone:
            return size * 0.46
        case .mac:
            return size * 0.44
        }
    }

    private var primary: Color {
        switch tone {
        case .idle:
            return DesignSystem.Colors.textSecondary
        case .synced:
            return DesignSystem.Colors.brand
        case .warning:
            return DesignSystem.Colors.warning
        }
    }

}

struct ReFocusSharedListObject: View {
    var size: CGFloat = 112
    var tone: ReFocusLinkMark.Tone = .idle

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(surfaceFill)
                .frame(width: size, height: size * 0.78)
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: max(1, size * 0.012))
                }
                .shadow(color: Color.black.opacity(0.08), radius: size * 0.11, y: size * 0.05)

            VStack(spacing: size * 0.09) {
                deviceRow
                listRows
            }
            .frame(width: size * 0.66)

            statusDot
                .offset(x: size * 0.31, y: size * 0.24)
        }
        .frame(width: size, height: size * 0.90)
        .accessibilityHidden(true)
    }

    private var surfaceFill: LinearGradient {
        LinearGradient(
            colors: [
                DesignSystem.Colors.backgroundElevated,
                DesignSystem.Colors.backgroundSubtle
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var deviceRow: some View {
        HStack(spacing: size * 0.08) {
            deviceSymbol("iphone")

            Capsule()
                .fill(DesignSystem.Colors.border)
                .frame(width: size * 0.16, height: max(1.5, size * 0.016))

            deviceSymbol("laptopcomputer")
        }
    }

    private var listRows: some View {
        VStack(alignment: .leading, spacing: size * 0.055) {
            Capsule()
                .fill(DesignSystem.Colors.textPrimary)
                .frame(width: size * 0.28, height: max(2, size * 0.026))

            ForEach(0..<3, id: \.self) { index in
                HStack(spacing: size * 0.045) {
                    Circle()
                        .fill(index == 0 ? statusColor : DesignSystem.Colors.border)
                        .frame(width: size * 0.035, height: size * 0.035)

                    Capsule()
                        .fill(DesignSystem.Colors.border)
                        .frame(width: size * CGFloat(0.28 + Double(index) * 0.045), height: max(2, size * 0.022))
                }
            }
        }
        .padding(size * 0.10)
        .frame(width: size * 0.62, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private var statusDot: some View {
        Circle()
            .fill(statusColor)
            .frame(width: size * 0.14, height: size * 0.14)
            .overlay {
                Circle()
                    .strokeBorder(DesignSystem.Colors.backgroundElevated, lineWidth: max(1, size * 0.018))
            }
    }

    private var statusColor: Color {
        switch tone {
        case .idle:
            return DesignSystem.Colors.textTertiary
        case .synced:
            return DesignSystem.Colors.brand
        case .warning:
            return DesignSystem.Colors.warning
        }
    }

    private func deviceSymbol(_ symbol: String) -> some View {
        RoundedRectangle(cornerRadius: size * 0.09, style: .continuous)
            .fill(DesignSystem.Colors.backgroundSubtle)
            .frame(width: size * 0.22, height: size * 0.22)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.10, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
    }
}

struct ReFocusSharedListGlyph: View {
    var size: CGFloat = 28
    var tone: ReFocusLinkMark.Tone = .idle

    var body: some View {
        Image(systemName: "globe")
            .font(.system(size: size * 0.44, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(primary)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var primary: Color {
        switch tone {
        case .idle:
            return DesignSystem.Colors.textSecondary
        case .synced:
            return DesignSystem.Colors.brand
        case .warning:
            return DesignSystem.Colors.warning
        }
    }

}

struct ReFocusTargetMark: View {
    enum Kind {
        case apps
        case websites
        case blocklist
    }

    var kind: Kind
    var size: CGFloat = 42
    var tint: Color = DesignSystem.Colors.accent

    var body: some View {
        icon
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var icon: some View {
        switch kind {
        case .apps:
            appsGlyph
        case .websites:
            websitesGlyph
        case .blocklist:
            blocklistGlyph
        }
    }

    private var appsGlyph: some View {
        targetSymbol
    }

    private var websitesGlyph: some View {
        targetSymbol
    }

    private var blocklistGlyph: some View {
        targetSymbol
    }

    private var targetSymbol: some View {
        Image(systemName: symbolName)
            .font(.system(size: size * symbolScale, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(tint)
    }

    private var symbolName: String {
        switch kind {
        case .apps:
            return "square.grid.2x2"
        case .websites:
            return "globe"
        case .blocklist:
            return "shield"
        }
    }

    private var symbolScale: CGFloat {
        switch kind {
        case .apps, .websites:
            return 0.40
        case .blocklist:
            return 0.42
        }
    }
}

struct ReFocusTargetSummaryMark: View {
    var kind: ReFocusTargetMark.Kind
    var count: Int = 0
    var size: CGFloat = 34
    var tint: Color = DesignSystem.Colors.accent

    private var resolvedCount: Int {
        max(0, count)
    }

    private var badgeText: String {
        resolvedCount > 99 ? "99+" : "\(resolvedCount)"
    }

    private var badgeSize: CGFloat {
        max(15, size * 0.46)
    }

    private var symbolName: String {
        switch kind {
        case .apps:
            return "square.grid.2x2"
        case .websites:
            return "globe"
        case .blocklist:
            return "shield"
        }
    }

    var body: some View {
        HStack(spacing: max(3, size * 0.10)) {
            Image(systemName: symbolName)
                .font(.system(size: size * 0.46, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(tint)
                .frame(width: size, height: size)

            if resolvedCount > 0 {
                Text(badgeText)
                    .font(.system(size: max(8, size * 0.24), weight: .bold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, badgeText.count > 2 ? 3 : 0)
                    .frame(minWidth: badgeSize, minHeight: badgeSize)
            }
        }
        .frame(width: size + (resolvedCount > 0 ? badgeSize + max(3, size * 0.10) : 0), height: size)
        .accessibilityHidden(true)
    }
}

struct ReFocusPresetPackMark: View {
    enum Kind {
        case deepWork
        case socialReset
        case entertainment
        case newsShopping
    }

    var packID: String
    var domains: [String] = []
    var size: CGFloat = 32

    private var kind: Kind {
        switch packID {
        case "social-reset":
            return .socialReset
        case "entertainment-lockdown":
            return .entertainment
        case "news-shopping-guard":
            return .newsShopping
        default:
            return .deepWork
        }
    }

    private var primary: Color {
        DesignSystem.Colors.textPrimary
    }

    var body: some View {
        packGlyph
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var packGlyph: some View {
        Image(systemName: symbolName)
            .font(.system(size: size * 0.44, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(primary)
    }

    private var symbolName: String {
        switch kind {
        case .deepWork:
            return "timer"
        case .socialReset:
            return "bubble.left"
        case .entertainment:
            return "play.rectangle"
        case .newsShopping:
            return "newspaper"
        }
    }
}

struct ReFocusTabMark: View {
    enum Kind {
        case focus
        case blocks
        case stats
        case settings
    }

    var kind: Kind
    var isSelected: Bool
    var size: CGFloat = 30

    private var primary: Color {
        isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary
    }

    var body: some View {
        tabGlyph
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var tabGlyph: some View {
        Image(systemName: symbolName)
            .font(.system(size: size * symbolScale, weight: isSelected ? .medium : .regular))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(primary)
    }

    private var symbolName: String {
        switch kind {
        case .focus:
            return "timer"
        case .blocks:
            return "shield"
        case .stats:
            return "chart.bar"
        case .settings:
            return "slider.horizontal.3"
        }
    }

    private var symbolScale: CGFloat {
        switch kind {
        case .focus:
            return 0.46
        case .blocks:
            return 0.46
        case .stats:
            return 0.46
        case .settings:
            return 0.50
        }
    }
}

#if os(iOS)
struct ReFocusScreenTimeTargetIcon: View {
    var selection: FamilyActivitySelection
    var size: CGFloat = 34
    var tint: Color = DesignSystem.Colors.accent
    var showsCountBadge: Bool = true
    var fallbackSystemName: String = ReFocusIconography.Setup.localApps

    private var applicationTokens: [ApplicationToken] {
        Array(selection.applicationTokens)
    }

    private var categoryTokens: [ActivityCategoryToken] {
        Array(selection.categoryTokens)
    }

    private var webDomainTokens: [WebDomainToken] {
        Array(selection.webDomainTokens)
    }

    private var targetCount: Int {
        applicationTokens.count + categoryTokens.count + webDomainTokens.count
    }

    private var extraCount: Int {
        max(0, targetCount - 1)
    }

    private var badgeText: String {
        extraCount > 99 ? "+99" : "+\(extraCount)"
    }

    private var badgeSize: CGFloat {
        max(14, size * 0.40)
    }

    var body: some View {
        HStack(spacing: max(3, size * 0.10)) {
            primaryIcon

            if showsCountBadge && extraCount > 0 {
                Text(badgeText)
                    .font(.system(size: max(8, size * 0.21), weight: .bold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .padding(.horizontal, badgeText.count > 2 ? 3 : 0)
                    .frame(minWidth: badgeSize, minHeight: badgeSize)
            }
        }
        .frame(
            width: size + (showsCountBadge && extraCount > 0 ? badgeSize + max(3, size * 0.10) : 0),
            height: size
        )
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var primaryIcon: some View {
        if let token = applicationTokens.first {
            tokenIcon {
                Label(token)
                    .labelStyle(.iconOnly)
            }
        } else if let token = categoryTokens.first {
            tokenIcon {
                Label(token)
                    .labelStyle(.iconOnly)
            }
        } else if let token = webDomainTokens.first {
            tokenIcon {
                Label(token)
                    .labelStyle(.iconOnly)
            }
        } else {
            Image(systemName: fallbackSystemName)
                .font(.system(size: size * 0.40, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(tint)
                .frame(width: size, height: size)
        }
    }

    private func tokenIcon<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        // Apple's Screen Time token label already supplies the native icon shape.
        content()
            .frame(width: size, height: size)
    }
}
#endif
