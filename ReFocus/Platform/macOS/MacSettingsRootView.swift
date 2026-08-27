#if os(macOS)
import SwiftUI

/// macOS Settings scene / sidebar chrome for shared `SettingsView`.
struct MacSettingsRootView: View {
    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            SettingsView()
        }
        .frame(minWidth: 540, idealWidth: 680, minHeight: 580, idealHeight: 760)
        .tint(DesignSystem.Colors.accent)
        .preferredColorScheme(.dark)
    }
}
#endif
