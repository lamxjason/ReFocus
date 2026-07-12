import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
#endif

struct FocusModesView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var modeManager = FocusModeManager.shared
    @StateObject private var modeSyncManager = FocusModeSyncManager.shared
    @State private var isAddingNew = false
    @State private var editingModeId: UUID?
    @State private var isRetryingModeSync = false
    @State private var recentlyAppliedStarterKit: FocusModeStarterKit?
    @State private var recentlyAppliedStarterModeId: UUID?

    private let initiallyAddingNew: Bool

    init(initiallyAddingNew: Bool = false) {
        self.initiallyAddingNew = initiallyAddingNew
    }

    private var editingMode: FocusMode? {
        guard let id = editingModeId else { return nil }
        return modeManager.modes.first { $0.id == id }
    }

    /// Dynamic accent color based on selected mode
    private var pageAccentColor: Color {
        DesignSystem.Colors.accent
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            // Show either the list or the editor (inline navigation, no nested sheets)
            if isAddingNew {
                // New mode editor
                FocusModeEditorView(mode: nil) { newMode in
                    modeManager.addMode(newMode)
                    isAddingNew = false
                } onCancel: {
                    isAddingNew = false
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let mode = editingMode {
                // Edit mode editor
                FocusModeEditorView(mode: mode) { updatedMode in
                    modeManager.updateMode(updatedMode)
                    editingModeId = nil
                } onDelete: {
                    modeManager.deleteMode(mode)
                    editingModeId = nil
                } onCancel: {
                    editingModeId = nil
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                // Mode list
                modesListContent
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isAddingNew)
        .animation(.easeInOut(duration: 0.25), value: editingModeId)
        .onAppear {
            if initiallyAddingNew && editingModeId == nil {
                isAddingNew = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen {
        case "new-mode", "add-mode", "mode-editor", "focus-mode-editor":
            editingModeId = nil
            isAddingNew = true
        default:
            break
        }
    }

    // MARK: - Modes List Content

    private var modesListContent: some View {
        ZStack {
            // Subtle gradient overlay based on selected mode
            LinearGradient(
                colors: [
                    pageAccentColor.opacity(0.04),
                    pageAccentColor.opacity(0.02),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Routines")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Reuse a setup.")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Button {
                        isAddingNew = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(pageAccentColor)
                            .frame(width: 38, height: 38)
                            .background {
                                Circle()
                                    .fill(DesignSystem.Colors.backgroundCard)
                            }
                            .overlay {
                                Circle()
                                    .strokeBorder(pageAccentColor.opacity(0.28), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Create focus mode")

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .frame(width: 38, height: 38)
                            .background {
                                Circle()
                                    .fill(DesignSystem.Colors.backgroundCard)
                            }
                            .overlay {
                                Circle()
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close focus modes")
                }
                .padding()

                Divider()
                    .background(DesignSystem.Colors.border)

                ScrollView {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        if recentlyAppliedStarterKit != nil {
                            starterKitAppliedHandoffCard
                        }

                        if shouldLeadWithStarterRoutines {
                            starterRoutineKitsSection
                            savedRoutinesSection
                        } else {
                            savedRoutinesSection
                            starterRoutineKitsSection
                        }

                        modeSyncStatusCard
                    }
                    .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, DesignSystem.Spacing.lg)
                    .padding(.vertical, DesignSystem.Spacing.lg)
                }
            }
        }
    }

    private var shouldLeadWithStarterRoutines: Bool {
        !modeManager.modes.isEmpty && modeManager.modes.allSatisfy { mode in
            mode.websiteDomains.isEmpty && !modeHasLocalAppTargets(mode)
        }
    }

    private func modeHasLocalAppTargets(_ mode: FocusMode) -> Bool {
        #if os(iOS)
        guard let selection = mode.appSelection else { return false }
        return !selection.applicationTokens.isEmpty ||
            !selection.categoryTokens.isEmpty ||
            !selection.webDomainTokens.isEmpty
        #else
        return false
        #endif
    }

    private var savedRoutinesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Saved")
                .sectionHeader()

            if modeManager.modes.isEmpty {
                emptyState
            } else {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(modeManager.modes) { mode in
                        FocusModeRow(
                            mode: mode,
                            isSelected: modeManager.selectedMode?.id == mode.id,
                            onSelect: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    modeManager.selectMode(mode)
                                }
                            },
                            onEdit: {
                                withAnimation {
                                    editingModeId = mode.id
                                }
                            }
                        )
                    }
                }
            }
        }
    }

    private var starterRoutineKitsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Starter routines")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

                Text("Pick one. Edit later.")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            }

            ForEach(FocusModeStarterKit.starterKits) { kit in
                starterKitCard(kit)
            }
        }
    }

    private func starterKitCard(_ kit: FocusModeStarterKit) -> some View {
        let kitColor = DesignSystem.Colors.accent
        let existingMode = existingMode(for: kit)
        let isSelectedKit = modeManager.selectedMode?.id == existingMode?.id

        return HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            RoutineTargetIconPreview(
                domains: kit.websiteDomains,
                fallbackSystemName: kit.icon,
                accentColor: kitColor,
                size: 30
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(kit.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)

                Text(starterKitMetadata(kit))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Button {
                applyStarterKit(kit)
            } label: {
                Text(starterKitActionTitle(existingMode: existingMode, isSelectedKit: isSelectedKit))
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(width: 78, height: 36)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.brand)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(starterKitActionTitle(existingMode: existingMode, isSelectedKit: isSelectedKit)) \(kit.title)")
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(isSelectedKit ? kitColor.opacity(0.55) : DesignSystem.Colors.border, lineWidth: isSelectedKit ? 1.5 : 1)
        }
    }

    private func starterKitMetadata(_ kit: FocusModeStarterKit) -> String {
        var parts = ["\(kit.durationLabel)", "\(kit.websiteDomains.count) sites"]
        if kit.isStrictMode {
            parts.append("locked")
        }
        return parts.joined(separator: " · ")
    }

    private var starterKitAppliedHandoffCard: some View {
        guard let kit = recentlyAppliedStarterKit else {
            return AnyView(EmptyView())
        }

        let kitColor = DesignSystem.Colors.accent

        return AnyView(
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.success)
                        .frame(width: 38, height: 38)
                        .background {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                .fill(DesignSystem.Colors.success.opacity(0.14))
                        }

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Routine ready")
                            .font(DesignSystem.Typography.label)
                            .foregroundStyle(DesignSystem.Colors.success)

                        Text("\(kit.title) is selected")
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(starterKitMetadata(kit).replacingOccurrences(of: " · ", with: ", "))
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Button {
                        withAnimation {
                            recentlyAppliedStarterKit = nil
                            recentlyAppliedStarterModeId = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss routine ready handoff")
                }

                HStack(spacing: DesignSystem.Spacing.sm) {
                    Button {
                        startFocusFromStarterKit()
                    } label: {
                        Label("Start Focus", systemImage: ReFocusIconography.Tab.focus)
                            .font(DesignSystem.Typography.buttonSmall)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(kitColor)

                    Button {
                        editStarterKitRoutine()
                    } label: {
                        Label("Edit Routine", systemImage: "slider.horizontal.3")
                            .font(DesignSystem.Typography.buttonSmall)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(kitColor)
                }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(kitColor.opacity(0.09))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(kitColor.opacity(0.28), lineWidth: 1)
            }
        )
    }

    private func starterKitActionTitle(existingMode: FocusMode?, isSelectedKit: Bool) -> String {
        existingMode == nil ? "Add" : (isSelectedKit ? "On" : "Use")
    }

    private func existingMode(for kit: FocusModeStarterKit) -> FocusMode? {
        modeManager.modes.first { $0.name == kit.title }
    }

    private func applyStarterKit(_ kit: FocusModeStarterKit) {
        if let existingMode = existingMode(for: kit) {
            modeManager.selectMode(existingMode)
            recentlyAppliedStarterKit = kit
            recentlyAppliedStarterModeId = existingMode.id
            return
        }

        let mode = kit.makeMode()
        modeManager.addMode(mode)
        modeManager.selectMode(mode)
        recentlyAppliedStarterKit = kit
        recentlyAppliedStarterModeId = mode.id
    }

    private func startFocusFromStarterKit() {
        if let id = recentlyAppliedStarterModeId,
           let mode = modeManager.modes.first(where: { $0.id == id }) {
            modeManager.selectMode(mode)
        }

        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "focus",
                ReFocusDeepLinkKey.screen: "start-session"
            ]
        )
        dismiss()
    }

    private func editStarterKitRoutine() {
        guard let id = recentlyAppliedStarterModeId else { return }
        withAnimation {
            editingModeId = id
        }
    }

    @ViewBuilder
    private var modeSyncStatusCard: some View {
        if modeSyncManager.hasModeSyncFailure || modeSyncManager.hasPendingModeSync {
            let isFailure = modeSyncManager.hasModeSyncFailure
            let statusColor = isFailure ? DesignSystem.Colors.warning : pageAccentColor

            HStack(spacing: DesignSystem.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                        .fill(statusColor.opacity(0.14))

                    if isFailure {
                        Image(systemName: "exclamationmark.icloud.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(statusColor)
                    } else {
                        ProgressView()
                            .controlSize(.small)
                            .tint(statusColor)
                    }
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 4) {
                    Text(isFailure ? "Routine needs retry" : "Saving routine")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(isFailure
                         ? "\(modeSyncManager.modeSyncIssueSummary) has not reached every device."
                         : "\(modeSyncManager.modeSyncIssueSummary) is updating across Mac and iPhone.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                if isFailure {
                    Button {
                        retryModeSync()
                    } label: {
                        Label(isRetryingModeSync ? "Retrying" : "Retry", systemImage: "arrow.clockwise")
                            .font(.system(size: 12, weight: .bold))
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(statusColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background {
                                Capsule()
                                    .fill(statusColor.opacity(0.12))
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(isRetryingModeSync)
                    .accessibilityLabel("Retry routine sync")
                }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(statusColor.opacity(isFailure ? 0.35 : 0.24), lineWidth: 1)
            }
        }
    }

    private func retryModeSync() {
        guard !isRetryingModeSync else { return }
        isRetryingModeSync = true

        Task { @MainActor in
            defer { isRetryingModeSync = false }

            do {
                _ = try? await SyncCoordinator.shared.bootstrapDeviceSync()
                try await modeSyncManager.retryPendingModeMutations()
            } catch {
                Log.Sync.error("Failed to retry routine sync", error: error)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: "rectangle.stack.badge.plus")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(pageAccentColor)

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text("Create your first routine")
                    .font(DesignSystem.Typography.subheadline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Save time, apps, and sites you can start again.")
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                isAddingNew = true
            } label: {
                Label("New Routine", systemImage: "plus")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.vertical, DesignSystem.Spacing.sm)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.xl)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }
}

private struct RoutineTargetIconPreview: View {
    let domains: [String]
    let fallbackSystemName: String
    let accentColor: Color
    let size: CGFloat
    #if os(iOS)
    let appSelection: FamilyActivitySelection?
    #endif

    private let maxVisibleTargets = 3

    init(
        domains: [String],
        fallbackSystemName: String,
        accentColor: Color,
        size: CGFloat
    ) {
        self.domains = domains
        self.fallbackSystemName = fallbackSystemName
        self.accentColor = accentColor
        self.size = size
        #if os(iOS)
        self.appSelection = nil
        #endif
    }

    #if os(iOS)
    init(
        domains: [String],
        fallbackSystemName: String,
        accentColor: Color,
        size: CGFloat,
        appSelection: FamilyActivitySelection? = nil
    ) {
        self.domains = domains
        self.fallbackSystemName = fallbackSystemName
        self.accentColor = accentColor
        self.size = size
        self.appSelection = appSelection
    }
    #endif

    var body: some View {
        #if os(iOS)
        if hasScreenTimeTargets {
            screenTimeTargetStack
        } else if !domains.isEmpty {
            websiteTargetStack
        } else {
            fallbackTile
        }
        #else
        if !domains.isEmpty {
            websiteTargetStack
        } else {
            fallbackTile
        }
        #endif
    }

    #if os(iOS)
    private var applicationTokens: [ApplicationToken] {
        appSelection.map { Array($0.applicationTokens) } ?? []
    }

    private var categoryTokens: [ActivityCategoryToken] {
        appSelection.map { Array($0.categoryTokens) } ?? []
    }

    private var webDomainTokens: [WebDomainToken] {
        appSelection.map { Array($0.webDomainTokens) } ?? []
    }

    private var screenTimeTargetCount: Int {
        applicationTokens.count + categoryTokens.count + webDomainTokens.count
    }

    private var hasScreenTimeTargets: Bool {
        screenTimeTargetCount > 0
    }

    @ViewBuilder
    private var screenTimeTargetStack: some View {
        if let appSelection {
            ReFocusScreenTimeTargetIcon(
                selection: appSelection,
                size: size,
                tint: accentColor,
                showsCountBadge: screenTimeTargetCount > 1,
                fallbackSystemName: fallbackSystemName
            )
        }
    }
    #endif

    private var websiteTargetStack: some View {
        let visibleDomains = Array(domains.prefix(maxVisibleTargets))
        let extraCount = max(0, domains.count - visibleDomains.count)

        return HStack(spacing: -10) {
            ForEach(Array(visibleDomains.enumerated()), id: \.offset) { offset, domain in
                WebsiteFavicon(domain: domain, size: size, style: .standard)
                    .zIndex(Double(maxVisibleTargets - offset))
            }

            if extraCount > 0 {
                extraTargetTile(extraCount)
                    .zIndex(0)
            }
        }
        .frame(minWidth: size, alignment: .leading)
    }

    private func extraTargetTile(_ count: Int) -> some View {
        Text("+\(count)")
            .font(.system(size: max(10, size * 0.31), weight: .semibold, design: .rounded))
            .foregroundStyle(DesignSystem.Colors.textMuted)
            .padding(.horizontal, 4)
            .frame(height: size)
            .fixedSize(horizontal: true, vertical: false)
    }

    private var fallbackTile: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(accentColor.opacity(0.12))
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: fallbackSystemName)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(accentColor)
            }
    }
}

// MARK: - Focus Mode Row

struct FocusModeRow: View {
    let mode: FocusMode
    let isSelected: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void

    private var modeColor: Color {
        DesignSystem.Colors.accent
    }

    private var protectionSummary: String {
        let websiteCount = mode.websiteDomains.count
        #if os(iOS)
        let appCount = mode.appSelection?.applicationTokens.count ?? 0
        let categoryCount = mode.appSelection?.categoryTokens.count ?? 0
        let localCount = appCount + categoryCount

        switch (localCount, websiteCount) {
        case (0, 0):
            return "No sites yet"
        case (let local, 0):
            return "\(local) \(local == 1 ? "app" : "apps")"
        case (0, let websites):
            return "\(websites) \(websites == 1 ? "site" : "sites")"
        case (let local, let websites):
            return "\(local) \(local == 1 ? "app" : "apps") · \(websites) \(websites == 1 ? "site" : "sites")"
        }
        #else
        if websiteCount == 0 {
            return "No sites yet"
        }
        return "\(websiteCount) \(websiteCount == 1 ? "site" : "sites")"
        #endif
    }

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Button {
                onSelect()
            } label: {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    ZStack {
                        #if os(iOS)
                        RoutineTargetIconPreview(
                            domains: mode.websiteDomains,
                            fallbackSystemName: mode.icon,
                            accentColor: modeColor,
                            size: 40,
                            appSelection: mode.appSelection
                        )
                        #else
                        RoutineTargetIconPreview(
                            domains: mode.websiteDomains,
                            fallbackSystemName: mode.icon,
                            accentColor: modeColor,
                            size: 40
                        )
                        #endif
                    }
                    .frame(width: 40, height: 40)

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: DesignSystem.Spacing.xs) {
                            Text(mode.displayName)
                                .font(DesignSystem.Typography.bodyMedium)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(modeColor)
                                    .accessibilityHidden(true)
                            }

                            if mode.isStrictMode {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                                    .accessibilityLabel("Locked")
                            }
                        }

                        Text("\(mode.durationFormatted) routine · \(protectionSummary)")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            .accessibilityLabel("Select \(mode.name) focus mode")

            rowActionButton(systemName: "pencil", label: "Edit \(mode.name)", action: onEdit)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(isSelected ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(isSelected ? modeColor.opacity(0.55) : DesignSystem.Colors.border, lineWidth: isSelected ? 1.5 : 1)
        }
    }

    private func statusPill(_ title: String, color: Color, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(color)
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background {
                Capsule()
                    .fill(color.opacity(0.12))
            }
    }

    private func rowActionButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .frame(width: 34, height: 34)
                .background {
                    Circle()
                        .fill(DesignSystem.Colors.backgroundSubtle)
                }
                .overlay {
                    Circle()
                        .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Focus Mode Editor

struct FocusModeEditorView: View {
    @Environment(\.dismiss) var dismiss

    let existingMode: FocusMode?
    let onSave: (FocusMode) -> Void
    var onDelete: (() -> Void)?
    var onCancel: (() -> Void)?

    @State private var name: String
    @State private var selectedIcon: String
    @State private var selectedGradient: ThemeGradient
    @State private var hours: Int
    @State private var minutes: Int
    @State private var isStrictMode: Bool
    @State private var websiteDomains: [String]
    @State private var showingDeleteConfirm = false
    @State private var showingAppPicker = false
    @State private var showingAddWebsite = false
    @State private var newWebsite: String = ""
    @State private var showingPaywall = false
    @State private var showingStrictModeWarning = false
    @State private var showingStyleControls = false
    @StateObject private var premiumManager = PremiumManager.shared

    #if os(iOS)
    @State private var appSelection: FamilyActivitySelection
    #endif

    init(mode: FocusMode?, onSave: @escaping (FocusMode) -> Void, onDelete: (() -> Void)? = nil, onCancel: (() -> Void)? = nil) {
        self.existingMode = mode
        self.onSave = onSave
        self.onDelete = onDelete
        self.onCancel = onCancel

        _name = State(initialValue: mode?.name ?? "")
        _selectedIcon = State(initialValue: mode?.icon ?? "timer")
        _selectedGradient = State(initialValue: mode?.effectiveGradient ?? .violet)
        _hours = State(initialValue: mode != nil ? Int(mode!.duration) / 3600 : 0)
        _minutes = State(initialValue: mode != nil ? (Int(mode!.duration) % 3600) / 60 : 25)
        _isStrictMode = State(initialValue: mode?.isStrictMode ?? false)
        _websiteDomains = State(initialValue: mode?.websiteDomains ?? [])

        #if os(iOS)
        _appSelection = State(initialValue: mode?.appSelection ?? FamilyActivitySelection())
        #endif
    }

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && (hours > 0 || minutes > 0)
    }

    private var modeColor: Color {
        DesignSystem.Colors.accent
    }

    #if os(iOS)
    private var hasAppSelection: Bool {
        !appSelection.applicationTokens.isEmpty ||
        !appSelection.categoryTokens.isEmpty ||
        !appSelection.webDomainTokens.isEmpty
    }

    private var localScreenTimeTargetCount: Int {
        appSelection.applicationTokens.count +
        appSelection.categoryTokens.count +
        appSelection.webDomainTokens.count
    }
    #endif

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        // Name
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Name")
                                .sectionHeader()

                            TextField("Routine name", text: $name)
                                .textFieldStyle(.plain)
                                .font(DesignSystem.Typography.body)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .padding(DesignSystem.Spacing.md)
                                .background {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                        .fill(DesignSystem.Colors.backgroundCard)
                                }
                                .overlay {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                        .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                                }
                        }

                        // Duration
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Duration")
                                .sectionHeader()

                            #if os(iOS)
                            HStack(spacing: DesignSystem.Spacing.lg) {
                                durationPicker(label: "Hours", value: $hours, range: 0..<24)
                                durationPicker(label: "Minutes", value: $minutes, range: 0..<60)
                            }
                            #else
                            MacInlineDurationPicker(
                                label: "",
                                hours: $hours,
                                minutes: $minutes,
                                accentColor: modeColor
                            )
                            #endif
                        }

                        // Apps to block (iOS only)
                        #if os(iOS)
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            HStack {
                                Text("Apps")
                                    .sectionHeader()
                            }

                            Button {
                                showingAppPicker = true
                            } label: {
                                    HStack(spacing: DesignSystem.Spacing.md) {
                                        if hasAppSelection {
                                            ReFocusScreenTimeTargetIcon(
                                                selection: appSelection,
                                                size: 34,
                                                tint: modeColor
                                            )
                                        } else {
                                            ReFocusTargetMark(kind: .apps, size: 34, tint: modeColor)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(hasAppSelection ? "Change apps" : "Choose apps")
                                            .font(DesignSystem.Typography.bodyMedium)
                                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                                        Text(hasAppSelection ? "\(localScreenTimeTargetCount) selected. Deselect below." : "Only iPhone.")
                                            .font(DesignSystem.Typography.caption)
                                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                                }
                                .padding(DesignSystem.Spacing.md)
                                .background {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                        .fill(DesignSystem.Colors.backgroundCard)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(hasAppSelection ? "Change \(localScreenTimeTargetCount) selected blockers. Deselect items below." : "Choose apps for this routine")

                            if hasAppSelection {
                                AppSelectionRemovalRail(
                                    selection: appSelection,
                                    accentColor: modeColor,
                                    onClearAll: clearAppSelection,
                                    onRemoveApplication: removeApplicationToken,
                                    onRemoveCategory: removeCategoryToken,
                                    onRemoveWebDomain: removeWebDomainToken
                                )
                            }
                        }
                        #endif

                        // Websites to block
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            HStack {
                                Text("Websites")
                                    .sectionHeader()

                                Spacer()

                                Button {
                                    showingAddWebsite = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundStyle(modeColor)
                                }
                            }

                            if websiteDomains.isEmpty {
                                Text("Add sites for Mac and iPhone.")
                                    .font(DesignSystem.Typography.caption)
                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                                    .frame(maxWidth: .infinity)
                                    .padding(DesignSystem.Spacing.lg)
                                    .background {
                                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                            .fill(DesignSystem.Colors.backgroundCard)
                                    }
                            } else {
                                VStack(spacing: 1) {
                                    ForEach(websiteDomains, id: \.self) { domain in
                                        HStack {
                                            WebsiteFavicon(domain: domain, size: 24)

                                            Text(domain)
                                                .font(DesignSystem.Typography.body)
                                                .foregroundStyle(DesignSystem.Colors.textPrimary)

                                            Spacer()

                                            Button {
                                                withAnimation {
                                                    websiteDomains.removeAll { $0 == domain }
                                                }
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                                            }
                                        }
                                        .padding(DesignSystem.Spacing.md)
                                        .background(DesignSystem.Colors.backgroundCard)
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
                            }
                        }

                        strictModeSection

                        routineStyleSection

                        // Delete button (only for existing modes)
                        if existingMode != nil, onDelete != nil {
                            Button(role: .destructive) {
                                showingDeleteConfirm = true
                            } label: {
                                HStack {
                                    Image(systemName: "trash")
                                    Text("Delete Routine")
                                }
                                .foregroundStyle(DesignSystem.Colors.destructive)
                            }
                            .padding(.top, DesignSystem.Spacing.md)
                        }
                    }
                    .padding(DesignSystem.Spacing.lg)
                    .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(existingMode == nil ? "New Routine" : "Edit Routine")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if let onCancel = onCancel {
                            onCancel()
                        } else {
                            dismiss()
                        }
                    }
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveMode()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(isValid ? modeColor : DesignSystem.Colors.textMuted)
                    .disabled(!isValid)
                }
            }
            .confirmationDialog("Delete this mode?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    onDelete?()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.backgroundElevated)
        .familyActivityPicker(isPresented: $showingAppPicker, selection: $appSelection)
        #endif
        .alert("Add Website", isPresented: $showingAddWebsite) {
            TextField("example.com", text: $newWebsite)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
            Button("Add") {
                addWebsite()
            }
            Button("Cancel", role: .cancel) {
                newWebsite = ""
            }
        } message: {
            Text("Enter the domain to block (e.g., youtube.com)")
        }
    }

    private func addWebsite() {
        let domain = newWebsite.trimmingCharacters(in: .whitespaces)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")

        if !domain.isEmpty && !websiteDomains.contains(domain) {
            withAnimation {
                websiteDomains.append(domain)
            }
        }
        newWebsite = ""
    }

    #if os(iOS)
    private func clearAppSelection() {
        appSelection = FamilyActivitySelection()
    }

    private func removeApplicationToken(_ token: ApplicationToken) {
        var selection = appSelection
        selection.applicationTokens.remove(token)
        appSelection = selection
    }

    private func removeCategoryToken(_ token: ActivityCategoryToken) {
        var selection = appSelection
        selection.categoryTokens.remove(token)
        appSelection = selection
    }

    private func removeWebDomainToken(_ token: WebDomainToken) {
        var selection = appSelection
        selection.webDomainTokens.remove(token)
        appSelection = selection
    }
    #endif

    private var strictModeSection: some View {
        HStack {
            HStack {
                Image(systemName: "lock.fill")
                    .foregroundStyle(modeColor)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Text("Strict Mode")
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        if !premiumManager.isPremium {
                            Text("Plan")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background {
                                    Capsule()
                                        .fill(modeColor)
                                }
                        }
                    }

                    Text("Can't end session early")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { isStrictMode },
                set: { newValue in
                    if newValue {
                        if premiumManager.isPremium {
                            showingStrictModeWarning = true
                        } else {
                            showingPaywall = true
                        }
                    } else {
                        isStrictMode = false
                    }
                }
            ))
            .tint(modeColor)
            .labelsHidden()
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .alert("Enable Strict Mode?", isPresented: $showingStrictModeWarning) {
            Button("Cancel", role: .cancel) {}
            Button("Enable") {
                isStrictMode = true
            }
        } message: {
            Text("Once a session starts, you won't be able to end it early or disable blocking. This helps you stay committed to your focus goals.\n\nAre you sure you want to enable Strict Mode?")
        }
    }

    private var routineStyleSection: some View {
        DisclosureGroup(isExpanded: $showingStyleControls) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: DesignSystem.Spacing.sm) {
                ForEach(FocusModeIcon.allCases, id: \.rawValue) { icon in
                    iconButton(icon: icon.rawValue)
                }
            }
            .padding(.top, DesignSystem.Spacing.sm)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: selectedIcon)
                    .font(.system(size: 18, weight: .medium))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(modeColor)
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Style")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Optional")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                Spacer()
            }
        }
        .font(DesignSystem.Typography.bodyMedium)
        .tint(DesignSystem.Colors.textSecondary)
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private var previewCard: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(modeColor.opacity(0.18))

                Image(systemName: selectedIcon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(modeColor)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(name.isEmpty ? "New routine" : name)
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    if isStrictMode {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                            .accessibilityLabel("Locked")
                    }
                }

                Text("\(formatDuration()) routine · \(editedProtectionSummary)")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)

                if !isValid {
                    Text(name.trimmingCharacters(in: .whitespaces).isEmpty ? "Name this routine before saving." : "Choose a duration before saving.")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.caution)
                }
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text("Preview")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(modeColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background {
                    Capsule()
                        .fill(modeColor.opacity(0.12))
                }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(modeColor.opacity(0.36), lineWidth: 1)
        }
    }

    private var editedProtectionSummary: String {
        let websiteCount = websiteDomains.count
        #if os(iOS)
        let localCount = appSelection.applicationTokens.count + appSelection.categoryTokens.count
        switch (localCount, websiteCount) {
        case (0, 0):
            return "No sites yet"
        case (let local, 0):
            return "\(local) \(local == 1 ? "app" : "apps")"
        case (0, let websites):
            return "\(websites) \(websites == 1 ? "site" : "sites")"
        case (let local, let websites):
            return "\(local) \(local == 1 ? "app" : "apps") · \(websites) \(websites == 1 ? "site" : "sites")"
        }
        #else
        if websiteCount == 0 {
            return "No sites yet"
        }
        return "\(websiteCount) \(websiteCount == 1 ? "site" : "sites")"
        #endif
    }

    private func durationPicker(label: String, value: Binding<Int>, range: Range<Int>) -> some View {
        VStack(spacing: DesignSystem.Spacing.xs) {
            Picker(label, selection: value) {
                ForEach(range, id: \.self) { num in
                    Text("\(num)").tag(num)
                }
            }
            #if os(iOS)
            .pickerStyle(.wheel)
            #else
            .pickerStyle(.menu)
            #endif
            .frame(height: 100)

            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private func iconButton(icon: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.8)) {
                selectedIcon = icon
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(selectedIcon == icon ? .white : DesignSystem.Colors.textSecondary)
                .frame(width: 44, height: 44)
                .background {
                    Circle()
                        .fill(selectedIcon == icon ? modeColor : DesignSystem.Colors.backgroundCard)
                }
                .overlay {
                    Circle()
                        .strokeBorder(selectedIcon == icon ? Color.clear : DesignSystem.Colors.border, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }

    private func formatDuration() -> String {
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }

    private func saveMode() {
        var mode = existingMode ?? FocusMode(name: name)
        mode.name = name.trimmingCharacters(in: .whitespaces)
        mode.icon = selectedIcon
        mode.color = selectedGradient.primaryHex // Keep legacy color in sync
        mode.themeGradient = selectedGradient
        mode.duration = TimeInterval(hours * 3600 + minutes * 60)
        mode.isStrictMode = isStrictMode
        mode.websiteDomains = websiteDomains

        #if os(iOS)
        mode.setAppSelection(appSelection)
        #endif

        onSave(mode)
        dismiss()
    }
}

#Preview {
    FocusModesView()
}
