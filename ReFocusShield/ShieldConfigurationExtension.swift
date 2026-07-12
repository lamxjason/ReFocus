import FamilyControls
import ManagedSettings
import ManagedSettingsUI
import SwiftUI
import UIKit

/// Provides custom shield configuration for blocked apps and websites.
/// Keeps the blocked object visible first, with plain copy around it.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    private static let titleColor = UIColor.white
    private static let subtitleColor = UIColor(white: 0.72, alpha: 1.0)
    private static let backgroundColor = UIColor(red: 0.05, green: 0.05, blue: 0.06, alpha: 1.0)
    private static let primaryButtonBackgroundColor = UIColor(white: 0.96, alpha: 1.0)
    private static let primaryButtonTextColor = UIColor(red: 0.04, green: 0.04, blue: 0.05, alpha: 1.0)
    private static let shieldSubtitleText = "Available after this session."
    private static let primaryActionText = "Back to Focus"

    // MARK: - App Shield Configuration

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        let appName = application.localizedDisplayName ?? "This app"

        return createShieldConfiguration(
            title: .init(text: "\(appName) is blocked", color: Self.titleColor),
            subtitle: shieldSubtitle(),
            icon: applicationShieldIcon(application),
            primaryButtonLabel: primaryShieldButtonLabel(),
            secondaryButtonLabel: nil
        )
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        let categoryName = category.localizedDisplayName ?? "This category"

        return createShieldConfiguration(
            title: .init(text: "\(categoryName) apps are blocked", color: Self.titleColor),
            subtitle: shieldSubtitle(),
            icon: categoryShieldIcon(category),
            primaryButtonLabel: primaryShieldButtonLabel(),
            secondaryButtonLabel: nil
        )
    }

    // MARK: - Web Shield Configuration

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        let domain = webDomain.domain ?? "This website"

        return createShieldConfiguration(
            title: .init(text: "\(domain) is blocked", color: Self.titleColor),
            subtitle: shieldSubtitle(),
            icon: webDomainShieldIcon(webDomain),
            primaryButtonLabel: primaryShieldButtonLabel(),
            secondaryButtonLabel: nil
        )
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        let categoryName = category.localizedDisplayName ?? "This category"

        return createShieldConfiguration(
            title: .init(text: "\(categoryName) sites are blocked", color: Self.titleColor),
            subtitle: shieldSubtitle(),
            icon: webDomainShieldIcon(webDomain) ?? categoryShieldIcon(category),
            primaryButtonLabel: primaryShieldButtonLabel(),
            secondaryButtonLabel: nil
        )
    }

    // MARK: - Configuration Builder

    private func createShieldConfiguration(
        title: ShieldConfiguration.Label,
        subtitle: ShieldConfiguration.Label,
        icon: UIImage?,
        primaryButtonLabel: ShieldConfiguration.Label,
        secondaryButtonLabel: ShieldConfiguration.Label?
    ) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemMaterialDark,
            backgroundColor: Self.backgroundColor,
            icon: icon ?? fallbackShieldIcon(systemName: "shield"),
            title: title,
            subtitle: subtitle,
            primaryButtonLabel: primaryButtonLabel,
            primaryButtonBackgroundColor: Self.primaryButtonBackgroundColor,
            secondaryButtonLabel: secondaryButtonLabel
        )
    }

    private func shieldSubtitle() -> ShieldConfiguration.Label {
        .init(text: Self.shieldSubtitleText, color: Self.subtitleColor)
    }

    private func primaryShieldButtonLabel() -> ShieldConfiguration.Label {
        .init(text: Self.primaryActionText, color: Self.primaryButtonTextColor)
    }

    private func applicationShieldIcon(_ application: Application) -> UIImage? {
        if let token = application.token,
           let icon = renderApplicationTokenShieldIcon(token) {
            return icon
        }

        return fallbackShieldIcon(systemName: "app.fill")
    }

    private func categoryShieldIcon(_ category: ActivityCategory) -> UIImage? {
        if let token = category.token,
           let icon = renderCategoryTokenShieldIcon(token) {
            return icon
        }

        return fallbackShieldIcon(systemName: "square.grid.2x2.fill")
    }

    private func webDomainShieldIcon(_ webDomain: WebDomain) -> UIImage? {
        if let token = webDomain.token,
           let icon = renderWebDomainTokenShieldIcon(token) {
            return icon
        }

        return fallbackShieldIcon(systemName: "globe")
    }

    private func renderApplicationTokenShieldIcon(_ token: ApplicationToken) -> UIImage? {
        renderShieldIconOnMain {
            self.renderShieldIconView(
                Label(token)
                    .labelStyle(.iconOnly)
                    .scaleEffect(1.25)
            )
        }
    }

    private func renderCategoryTokenShieldIcon(_ token: ActivityCategoryToken) -> UIImage? {
        renderShieldIconOnMain {
            self.renderShieldIconView(
                Label(token)
                    .labelStyle(.iconOnly)
                    .scaleEffect(1.2)
            )
        }
    }

    private func renderWebDomainTokenShieldIcon(_ token: WebDomainToken) -> UIImage? {
        renderShieldIconOnMain {
            self.renderShieldIconView(
                Label(token)
                    .labelStyle(.iconOnly)
                    .scaleEffect(1.2)
            )
        }
    }

    private func renderShieldIconOnMain(_ render: @escaping @MainActor () -> UIImage?) -> UIImage? {
        if Thread.isMainThread {
            return MainActor.assumeIsolated {
                render()
            }
        }

        var image: UIImage?
        DispatchQueue.main.sync {
            image = MainActor.assumeIsolated {
                render()
            }
        }
        return image
    }

    @MainActor
    private func renderShieldIconView<Content: View>(_ content: Content) -> UIImage? {
        let renderer = ImageRenderer(content:
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .frame(width: 96, height: 96)
                .overlay {
                    content
                        .frame(width: 72, height: 72)
                }
        )
        renderer.scale = UIScreen.main.scale
        renderer.isOpaque = false
        return renderer.uiImage
    }

    private func fallbackShieldIcon(systemName: String) -> UIImage? {
        let configuration = UIImage.SymbolConfiguration(pointSize: 34, weight: .semibold)
        let image = UIImage(systemName: systemName, withConfiguration: configuration)
        return image?.withTintColor(.white, renderingMode: .alwaysOriginal)
    }

}
