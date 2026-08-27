import SwiftUI

#if os(iOS)
enum AppDestination: Int, Hashable, CaseIterable, Identifiable {
    case focus
    case blocks
    case activity
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .focus:
            return "Focus"
        case .blocks:
            return "Blocks"
        case .activity:
            return "Activity"
        case .settings:
            return "Settings"
        }
    }

    fileprivate var symbolName: String {
        switch self {
        case .focus:
            return "timer"
        case .blocks:
            return "shield"
        case .activity:
            return "chart.bar"
        case .settings:
            return "gearshape"
        }
    }

    fileprivate var tabMark: ReFocusTabMark.Kind {
        switch self {
        case .focus:
            return .focus
        case .blocks:
            return .blocks
        case .activity:
            return .stats
        case .settings:
            return .settings
        }
    }

    fileprivate var keyEquivalent: KeyEquivalent {
        switch self {
        case .focus:
            return "1"
        case .blocks:
            return "2"
        case .activity:
            return "3"
        case .settings:
            return "4"
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
private enum IPadSimulatorWindowPreview {
    case compactHalfWidth
    case intermediateWidth

    var width: CGFloat {
        switch self {
        case .compactHalfWidth:
            return 560
        case .intermediateWidth:
            return 820
        }
    }

    var height: CGFloat {
        switch self {
        case .compactHalfWidth:
            return 760
        case .intermediateWidth:
            return 720
        }
    }

    var forcesCompactShell: Bool {
        self == .compactHalfWidth
    }

    static var launchValue: IPadSimulatorWindowPreview? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flagIndex = arguments.firstIndex(of: "--refocus-qa-window"),
              arguments.indices.contains(flagIndex + 1) else {
            return nil
        }

        switch arguments[flagIndex + 1] {
        case "compact-half":
            return .compactHalfWidth
        case "intermediate":
            return .intermediateWidth
        default:
            return nil
        }
    }
}
#endif

struct AdaptiveIOSAppShell: View {
    @Binding var selectedDestination: AppDestination
    @Binding var blocksPath: NavigationPath
    @Binding var settingsPath: NavigationPath
    @Binding var focusViewMode: String

    let onSelectFocus: () -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    @ViewBuilder
    var body: some View {
#if DEBUG && targetEnvironment(simulator)
        if let windowPreview = IPadSimulatorWindowPreview.launchValue {
            GeometryReader { geometry in
                shellContent(forcedCompact: windowPreview.forcesCompactShell)
                    .frame(
                        width: min(windowPreview.width, geometry.size.width - 48),
                        height: min(windowPreview.height, geometry.size.height - 48)
                    )
                    .background(DesignSystem.Colors.background)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: DesignSystem.Radius.xl,
                            style: .continuous
                        )
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: DesignSystem.Radius.xl,
                            style: .continuous
                        )
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.28), radius: 28, y: 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(DesignSystem.Colors.backgroundSubtle)
        } else {
            shellContent()
        }
#else
        shellContent()
#endif
    }

    @ViewBuilder
    private func shellContent(forcedCompact: Bool? = nil) -> some View {
        Group {
            if forcedCompact ?? (horizontalSizeClass == .compact) {
                compactShell
            } else {
                regularShell
            }
        }
    }

    private var compactShell: some View {
        VStack(spacing: 0) {
            compactDestination
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            ReFocusTabRail(
                selectedDestination: $selectedDestination,
                onSelect: select
            )
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.top, DesignSystem.Spacing.xs)
            .padding(.bottom, DesignSystem.Spacing.xs)
            .background(
                LinearGradient(
                    colors: [
                        DesignSystem.Colors.background.opacity(0.00),
                        DesignSystem.Colors.background.opacity(0.92),
                        DesignSystem.Colors.background,
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea(edges: .bottom)
            )
        }
    }

    private var regularShell: some View {
        NavigationSplitView {
            List {
                ForEach(AppDestination.allCases) { destination in
                    sidebarButton(destination)
                }
            }
            .scrollContentBackground(.hidden)
            .background(DesignSystem.Colors.backgroundSubtle.opacity(0.82))
            .navigationTitle("ReFocus")
            .navigationSplitViewColumnWidth(min: 220, ideal: 248, max: 284)
        } detail: {
            regularDestination
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(DesignSystem.Colors.background.opacity(0.72))
        }
        .navigationSplitViewStyle(.balanced)
    }

    @ViewBuilder
    private var compactDestination: some View {
        switch selectedDestination {
        case .focus:
            NavigationStack {
                FocusSessionView(viewModeBinding: $focusViewMode)
            }
        case .blocks:
            NavigationStack(path: $blocksPath) {
                BlocksOverviewView()
                    .navigationDestination(for: BlocksRoute.self) { route in
                        switch route {
                        case .apps:
                            AppSelectionView()
                        case .websites:
                            WebsiteListView()
                        }
                    }
            }
        case .activity:
            NavigationStack {
                StatsView()
            }
        case .settings:
            NavigationStack(path: $settingsPath) {
                SettingsView()
                    .navigationDestination(for: SettingsRoute.self) { route in
                        switch route {
                        case .friends:
                            FriendsView()
                        case .family:
                            FamilyPlanView()
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var regularDestination: some View {
        switch selectedDestination {
        case .focus:
            IPadFocusWorkspace(
                focusViewMode: $focusViewMode,
                selectedDestination: $selectedDestination
            )
        case .blocks:
            IPadBlocksWorkspace(blocksPath: $blocksPath)
        case .activity:
            IPadActivityWorkspace(
                selectedDestination: $selectedDestination,
                onSelectFocus: { select(.focus) }
            )
        case .settings:
            IPadSettingsWorkspace(settingsPath: $settingsPath)
        }
    }

    private func sidebarButton(_ destination: AppDestination) -> some View {
        Button {
            select(destination)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: destination.symbolName)
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 24)
                    .foregroundStyle(
                        selectedDestination == destination
                            ? DesignSystem.Colors.accent
                            : DesignSystem.Colors.textSecondary
                    )

                Text(destination.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("⌘\(destination.rawValue + 1)")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .background {
                if selectedDestination == destination {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.Colors.backgroundCardHover)
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                        }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .keyboardShortcut(destination.keyEquivalent, modifiers: [.command])
        .hoverEffect(.highlight)
        .accessibilityLabel(destination.title)
        .accessibilityAddTraits(
            selectedDestination == destination ? [.isSelected] : []
        )
    }

    private func select(_ destination: AppDestination) {
        if destination == .focus {
            onSelectFocus()
        }

        let update = {
            selectedDestination = destination
        }

        if accessibilityReduceMotion {
            update()
        } else {
            withAnimation(DesignSystem.Animation.spring) {
                update()
            }
        }
    }
}

private struct ReFocusTabRail: View {
    @Binding var selectedDestination: AppDestination
    var onSelect: (AppDestination) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xxs) {
            ForEach(AppDestination.allCases) { destination in
                Button {
                    if accessibilityReduceMotion {
                        onSelect(destination)
                    } else {
                        withAnimation(DesignSystem.Animation.spring) {
                            onSelect(destination)
                        }
                    }
                } label: {
                    tabLabel(for: destination)
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .keyboardShortcut(destination.keyEquivalent, modifiers: [.command])
                .accessibilityLabel(destination.title)
                .accessibilityAddTraits(
                    selectedDestination == destination ? [.isSelected] : []
                )
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.xs)
        .padding(.vertical, 6)
        .background {
            Capsule(style: .continuous)
                .fill(DesignSystem.Colors.backgroundCard)
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(DesignSystem.Colors.borderSubtle, lineWidth: 0.8)
                }
        }
        .shadow(color: Color.black.opacity(0.26), radius: 14, x: 0, y: 8)
    }

    private func tabLabel(for destination: AppDestination) -> some View {
        let isSelected = selectedDestination == destination

        return VStack(spacing: 3) {
            ReFocusTabMark(kind: destination.tabMark, isSelected: isSelected, size: 23)

            Text(destination.title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                .fontWeight(isSelected ? .semibold : .medium)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .foregroundStyle(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 50)
        .padding(.horizontal, 6)
        .contentShape(Capsule(style: .continuous))
    }
}
#endif
