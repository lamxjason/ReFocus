import SwiftUI

#if os(iOS)
struct IPadFocusWorkspace: View {
    @Binding var focusViewMode: String
    @Binding var selectedDestination: AppDestination

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var singleColumn: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        GeometryReader { geometry in
            let useSingleColumn = singleColumn || geometry.size.width < 820

            Group {
                if useSingleColumn {
                    focusJourney
                } else {
                    HStack(alignment: .top, spacing: DesignSystem.Spacing.xl) {
                        focusJourney
                            .layoutPriority(1)

                        IPadFocusSessionContext(
                            focusViewMode: $focusViewMode,
                            selectedDestination: $selectedDestination
                        )
                        .frame(minWidth: 252, idealWidth: 276, maxWidth: 304)
                        .frame(minHeight: 44)
                    }
                }
            }
            .padding(
                .horizontal,
                useSingleColumn ? DesignSystem.Spacing.md : DesignSystem.Spacing.xl
            )
            .padding(.vertical, DesignSystem.Spacing.lg)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(DesignSystem.Colors.background.opacity(0.55))
    }

    private var focusJourney: some View {
        NavigationStack {
            FocusSessionView(viewModeBinding: $focusViewMode)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl, style: .continuous)
        )
    }
}
#endif
