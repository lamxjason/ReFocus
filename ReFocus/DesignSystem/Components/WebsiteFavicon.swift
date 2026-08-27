import SwiftUI

#if os(macOS)
import AppKit
#endif

/// Website favicon that fetches real icons with a calm website fallback.
struct WebsiteFavicon: View {
    let domain: String
    var size: CGFloat = 32
    /// Use bare style when the site icon should read like the object itself.
    var style: FaviconStyle = .standard

    enum FaviconStyle {
        case standard   // For list rows - clean object icon
        case compact    // For stacked previews - clean object icon
        case bare       // For brand/app-like previews - no extra frame
    }

    private var faviconURL: URL? {
        // Use Google's favicon service for reliable icons
        URL(string: "https://www.google.com/s2/favicons?domain=\(domain)&sz=128")
    }

    var body: some View {
        AsyncImage(url: faviconURL) { phase in
            switch phase {
            case .success(let image):
                if style == .bare {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
                } else if style == .compact {
                    // Compact favicons should read like object icons, not framed badges.
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: max(6, size * 0.24), style: .continuous))
                } else {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
                }

            case .failure, .empty:
                WebsiteBrandFallbackIcon(domain: domain, size: size, style: style)

            @unknown default:
                EmptyView()
            }
        }
        .frame(width: size, height: size)
    }
}

private struct WebsiteBrandFallbackIcon: View {
    let domain: String
    let size: CGFloat
    let style: WebsiteFavicon.FaviconStyle

    private var brand: WebsiteBrandFallback? {
        WebsiteBrandFallback.matching(domain: domain)
    }

    private var cornerRadius: CGFloat {
        switch style {
        case .compact:
            return max(6, size * 0.24)
        case .standard, .bare:
            return size * 0.22
        }
    }

    var body: some View {
        if let brand {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(brand.backgroundColor)
                .frame(width: size, height: size)
                .overlay {
                    brand.mark
                        .font(.system(size: brand.markSize(for: size), weight: .black, design: .rounded))
                        .symbolRenderingMode(.monochrome)
                        .foregroundStyle(brand.foregroundColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .accessibilityHidden(true)
        } else {
            WebsiteDomainInitialIcon(domain: domain, size: size, cornerRadius: cornerRadius)
        }
    }
}

private struct WebsiteDomainInitialIcon: View {
    let domain: String
    let size: CGFloat
    let cornerRadius: CGFloat

    private var initials: String {
        let host = WebsiteDomainNormalizer.host(from: domain)
        let source = host.split(separator: ".").first.map(String.init) ?? host
        return source.first.map { String($0).uppercased() } ?? ""
    }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(DesignSystem.Colors.backgroundSubtle)
            .frame(width: size, height: size)
            .overlay {
                Text(initials.isEmpty ? "?" : initials)
                    .font(.system(size: max(12, size * 0.42), weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .accessibilityHidden(true)
    }
}

private struct WebsiteBrandFallback {
    let hosts: [String]
    let mark: WebsiteBrandMark
    let backgroundColor: Color
    let foregroundColor: Color
    let sizeMultiplier: CGFloat

    static func matching(domain: String) -> WebsiteBrandFallback? {
        let host = WebsiteDomainNormalizer.host(from: domain)

        return presets.first { preset in
            preset.hosts.contains { knownHost in
                host == knownHost || host.hasSuffix(".\(knownHost)")
            }
        }
    }

    func markSize(for size: CGFloat) -> CGFloat {
        max(12, size * sizeMultiplier)
    }

    private static let presets: [WebsiteBrandFallback] = [
        WebsiteBrandFallback(
            hosts: ["tinder.com"],
            mark: .symbol("flame.fill"),
            backgroundColor: Color(red: 1.0, green: 0.27, blue: 0.35),
            foregroundColor: .white,
            sizeMultiplier: 0.50
        ),
        WebsiteBrandFallback(
            hosts: ["bumble.com", "bumble.app"],
            mark: .text("b"),
            backgroundColor: Color(red: 1.0, green: 0.80, blue: 0.0),
            foregroundColor: Color(red: 0.08, green: 0.08, blue: 0.07),
            sizeMultiplier: 0.56
        ),
        WebsiteBrandFallback(
            hosts: ["hinge.co", "hinge.com"],
            mark: .text("H"),
            backgroundColor: Color(red: 0.73, green: 0.33, blue: 0.77),
            foregroundColor: .white,
            sizeMultiplier: 0.54
        ),
        WebsiteBrandFallback(
            hosts: ["snapchat.com"],
            mark: .text("S"),
            backgroundColor: Color(red: 1.0, green: 0.95, blue: 0.0),
            foregroundColor: Color(red: 0.08, green: 0.08, blue: 0.07),
            sizeMultiplier: 0.52
        ),
        WebsiteBrandFallback(
            hosts: ["youtube.com", "youtu.be"],
            mark: .symbol("play.rectangle.fill"),
            backgroundColor: Color(red: 1.0, green: 0.0, blue: 0.0),
            foregroundColor: .white,
            sizeMultiplier: 0.48
        ),
        WebsiteBrandFallback(
            hosts: ["instagram.com", "threads.net"],
            mark: .symbol("camera.fill"),
            backgroundColor: Color(red: 0.88, green: 0.19, blue: 0.43),
            foregroundColor: .white,
            sizeMultiplier: 0.46
        ),
        WebsiteBrandFallback(
            hosts: ["reddit.com"],
            mark: .symbol("bubble.left.and.bubble.right.fill"),
            backgroundColor: Color(red: 1.0, green: 0.27, blue: 0.0),
            foregroundColor: .white,
            sizeMultiplier: 0.44
        ),
        WebsiteBrandFallback(
            hosts: ["discord.com", "discord.gg"],
            mark: .symbol("gamecontroller.fill"),
            backgroundColor: Color(red: 0.35, green: 0.39, blue: 0.95),
            foregroundColor: .white,
            sizeMultiplier: 0.46
        ),
        WebsiteBrandFallback(
            hosts: ["twitch.tv"],
            mark: .text("T"),
            backgroundColor: Color(red: 0.45, green: 0.24, blue: 0.91),
            foregroundColor: .white,
            sizeMultiplier: 0.54
        ),
        WebsiteBrandFallback(
            hosts: ["tiktok.com"],
            mark: .symbol("music.note"),
            backgroundColor: Color(red: 0.02, green: 0.02, blue: 0.03),
            foregroundColor: .white,
            sizeMultiplier: 0.50
        ),
        WebsiteBrandFallback(
            hosts: ["x.com", "twitter.com"],
            mark: .text("X"),
            backgroundColor: Color(red: 0.02, green: 0.02, blue: 0.03),
            foregroundColor: .white,
            sizeMultiplier: 0.48
        ),
        WebsiteBrandFallback(
            hosts: ["facebook.com", "fb.com"],
            mark: .text("f"),
            backgroundColor: Color(red: 0.09, green: 0.47, blue: 0.95),
            foregroundColor: .white,
            sizeMultiplier: 0.54
        ),
        WebsiteBrandFallback(
            hosts: ["linkedin.com"],
            mark: .text("in"),
            backgroundColor: Color(red: 0.02, green: 0.36, blue: 0.62),
            foregroundColor: .white,
            sizeMultiplier: 0.44
        ),
        WebsiteBrandFallback(
            hosts: ["pinterest.com"],
            mark: .text("P"),
            backgroundColor: Color(red: 0.90, green: 0.03, blue: 0.12),
            foregroundColor: .white,
            sizeMultiplier: 0.54
        ),
        WebsiteBrandFallback(
            hosts: ["whatsapp.com"],
            mark: .symbol("phone.bubble.fill"),
            backgroundColor: Color(red: 0.07, green: 0.75, blue: 0.33),
            foregroundColor: .white,
            sizeMultiplier: 0.44
        ),
        WebsiteBrandFallback(
            hosts: ["telegram.org", "t.me"],
            mark: .symbol("paperplane.fill"),
            backgroundColor: Color(red: 0.17, green: 0.64, blue: 0.88),
            foregroundColor: .white,
            sizeMultiplier: 0.44
        ),
        WebsiteBrandFallback(
            hosts: ["spotify.com"],
            mark: .symbol("waveform"),
            backgroundColor: Color(red: 0.12, green: 0.84, blue: 0.38),
            foregroundColor: Color(red: 0.04, green: 0.06, blue: 0.05),
            sizeMultiplier: 0.46
        ),
        WebsiteBrandFallback(
            hosts: ["netflix.com"],
            mark: .text("N"),
            backgroundColor: Color(red: 0.03, green: 0.03, blue: 0.03),
            foregroundColor: Color(red: 0.90, green: 0.02, blue: 0.06),
            sizeMultiplier: 0.54
        ),
        WebsiteBrandFallback(
            hosts: ["amazon.com"],
            mark: .symbol("cart.fill"),
            backgroundColor: Color(red: 1.0, green: 0.60, blue: 0.0),
            foregroundColor: Color(red: 0.06, green: 0.07, blue: 0.09),
            sizeMultiplier: 0.42
        )
    ]
}

private enum WebsiteDomainNormalizer {
    static func host(from domain: String) -> String {
        let normalizedDomain = domain
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .split(separator: "/")
            .first
            .map(String.init) ?? domain.lowercased()

        return normalizedDomain.hasPrefix("www.")
            ? String(normalizedDomain.dropFirst(4))
            : normalizedDomain
    }
}

private enum WebsiteBrandMark: View {
    case symbol(String)
    case text(String)

    @ViewBuilder
    var body: some View {
        switch self {
        case .symbol(let name):
            Image(systemName: name)
        case .text(let value):
            Text(value)
        }
    }
}

#if os(macOS)
struct MacAppInitialTile: View {
    let name: String
    var size: CGFloat = 32
    var tint: Color = DesignSystem.Colors.textSecondary

    private var initials: String {
        let parts = name
            .split { character in
                character.isWhitespace || character == "-" || character == "_" || character == "."
            }
            .compactMap(\.first)

        let value = String(parts.prefix(2)).trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { return value.uppercased() }

        return String(name.prefix(1)).uppercased()
    }

    var body: some View {
        Text(initials.isEmpty ? "?" : initials)
            .font(.system(size: max(11, size * 0.34), weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.68)
            .padding(.horizontal, size * 0.10)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Mac app icon that prefers the app's real identity mark over a generic glyph.
struct MacAppIcon: View {
    let app: BlockedMacApp
    var size: CGFloat = 32
    var cornerRadius: CGFloat? = nil
    var fallbackTint: Color = DesignSystem.Colors.textSecondary

    private var resolvedIcon: NSImage? {
        if let iconData = app.iconData,
           let nsImage = NSImage(data: iconData) {
            return nsImage
        }

        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleId) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }

        if let runningApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == app.bundleId }),
           let icon = runningApp.icon {
            return icon
        }

        return nil
    }

    var body: some View {
        Group {
            if let resolvedIcon {
                Image(nsImage: resolvedIcon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size, height: size)
            } else {
                MacAppInitialTile(
                    name: app.name,
                    size: size,
                    tint: fallbackTint
                )
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(app.name)
    }
}

struct MacAppIconStack: View {
    let apps: [BlockedMacApp]
    var maxVisible: Int = 3
    var size: CGFloat = 28
    var spacing: CGFloat = -8
    var cornerRadius: CGFloat? = nil
    var showsExtraCount: Bool = true

    private var visibleApps: [BlockedMacApp] {
        Array(apps.prefix(maxVisible))
    }

    private var extraCount: Int {
        max(0, apps.count - visibleApps.count)
    }

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(Array(visibleApps.enumerated()), id: \.element.id) { index, app in
                MacAppIcon(app: app, size: size, cornerRadius: cornerRadius)
                    .zIndex(Double(maxVisible - index))
            }

            if extraCount > 0 {
                if showsExtraCount {
                    Text("+\(extraCount)")
                        .font(.system(size: max(9, size * 0.31), weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.horizontal, 4)
                        .frame(height: size)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
#endif

/// Compact row/hero preview for saved website targets.
struct WebsiteFaviconStack: View {
    let domains: [String]
    var maxVisible: Int = 3
    var size: CGFloat = 30
    var spacing: CGFloat = -7
    var style: WebsiteFavicon.FaviconStyle = .standard
    var showsExtraCount: Bool = true

    private var visibleDomains: [String] {
        Array(
            domains
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .prefix(maxVisible)
        )
    }

    private var extraCount: Int {
        max(0, domains.count - visibleDomains.count)
    }

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(Array(visibleDomains.enumerated()), id: \.offset) { index, domain in
                WebsiteFavicon(domain: domain, size: size, style: style)
                    .zIndex(Double(maxVisible - index))
            }

            if extraCount > 0 {
                if showsExtraCount {
                    Text("+\(extraCount)")
                        .font(.system(size: max(9, size * 0.31), weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.horizontal, 4)
                        .frame(height: size)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Summary preview for object rows: one recognizable site icon, optional count metadata.
struct WebsiteFaviconObjectPreview: View {
    let domains: [String]
    var size: CGFloat = 30
    var style: WebsiteFavicon.FaviconStyle = .bare
    var showsOverflowCount: Bool = false

    private var cleanDomains: [String] {
        domains
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var overflowCount: Int {
        max(0, cleanDomains.count - 1)
    }

    var body: some View {
        HStack(spacing: max(4, size * 0.14)) {
            if let firstDomain = cleanDomains.first {
                WebsiteFavicon(domain: firstDomain, size: size, style: style)
            } else {
                ReFocusTargetMark(kind: .websites, size: size, tint: DesignSystem.Colors.textTertiary)
            }

            if showsOverflowCount && overflowCount > 0 {
                Text("+\(overflowCount)")
                    .font(.system(size: max(10, size * 0.34), weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview("Favicons") {
    ZStack {
        DesignSystem.Colors.background.ignoresSafeArea()

        VStack(spacing: DesignSystem.Spacing.md) {
            HStack(spacing: DesignSystem.Spacing.md) {
                WebsiteFavicon(domain: "youtube.com")
                WebsiteFavicon(domain: "instagram.com")
                WebsiteFavicon(domain: "youtube.com")
                WebsiteFavicon(domain: "reddit.com")
            }

            HStack(spacing: DesignSystem.Spacing.md) {
                WebsiteFavicon(domain: "facebook.com", size: 24)
                WebsiteFavicon(domain: "tiktok.com", size: 24)
                WebsiteFavicon(domain: "netflix.com", size: 24)
                WebsiteFavicon(domain: "amazon.com", size: 24)
            }
        }
    }
}
