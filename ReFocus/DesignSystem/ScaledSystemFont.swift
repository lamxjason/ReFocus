import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Scales a designed system size against a Dynamic Type text style.
enum ScaledSystemFont {
    static func font(
        size: CGFloat,
        weight: Font.Weight,
        design: Font.Design,
        relativeTo textStyle: Font.TextStyle
    ) -> Font {
#if canImport(UIKit)
        let metrics = UIFontMetrics(forTextStyle: uiTextStyle(textStyle))
        let base = UIFont.systemFont(ofSize: size, weight: uiWeight(weight))
        let descriptor = base.fontDescriptor.withDesign(uiDesign(design)) ?? base.fontDescriptor
        return Font(metrics.scaledFont(for: UIFont(descriptor: descriptor, size: size)))
#elseif canImport(AppKit)
        let preferred = NSFont.preferredFont(forTextStyle: nsTextStyle(textStyle))
        let scale = preferred.pointSize / defaultPointSize(for: textStyle)
        let scaledSize = max(1, size * scale)
        let base = NSFont.systemFont(ofSize: scaledSize, weight: nsWeight(weight))
        if let designed = base.fontDescriptor.withDesign(nsDesign(design)),
           let font = NSFont(descriptor: designed, size: scaledSize) {
            return Font(font)
        }
        return Font(base)
#else
        return Font.system(textStyle, design: design).weight(weight)
#endif
    }

#if canImport(UIKit)
    private static func uiTextStyle(_ style: Font.TextStyle) -> UIFont.TextStyle {
        switch style {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .body: return .body
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }

    private static func uiWeight(_ weight: Font.Weight) -> UIFont.Weight {
        switch weight {
        case .ultraLight: return .ultraLight
        case .thin: return .thin
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case .black: return .black
        default: return .regular
        }
    }

    private static func uiDesign(_ design: Font.Design) -> UIFontDescriptor.SystemDesign {
        switch design {
        case .serif: return .serif
        case .rounded: return .rounded
        case .monospaced: return .monospaced
        default: return .default
        }
    }
#endif

#if canImport(AppKit)
    private static func nsTextStyle(_ style: Font.TextStyle) -> NSFont.TextStyle {
        switch style {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .body: return .body
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }

    private static func nsWeight(_ weight: Font.Weight) -> NSFont.Weight {
        switch weight {
        case .ultraLight: return .ultraLight
        case .thin: return .thin
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case .black: return .black
        default: return .regular
        }
    }

    private static func nsDesign(_ design: Font.Design) -> NSFontDescriptor.SystemDesign {
        switch design {
        case .serif: return .serif
        case .rounded: return .rounded
        case .monospaced: return .monospaced
        default: return .default
        }
    }

    private static func defaultPointSize(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline: return 17
        case .subheadline: return 15
        case .body: return 17
        case .callout: return 16
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        default: return 17
        }
    }
#endif
}
