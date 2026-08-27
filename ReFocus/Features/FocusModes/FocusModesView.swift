import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
import UIKit
#endif

struct FocusModesView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var modeManager = FocusModeManager.shared
    @StateObject private var modeSyncManager = FocusModeSyncManager.shared
    @State private var isAddingNew = false
    @State private var editingModeId: UUID?
    @State private var isRetryingModeSync = false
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
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    Text("Routines")
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Reuse a setup.")
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Button {
                    isAddingNew = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(pageAccentColor)
                        .frame(width: 42, height: 42)
                        .background {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .overlay {
                                    Circle()
                                        .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
                                }
                        }
                        .overlay {
                            Circle()
                                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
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
                        .frame(width: 42, height: 42)
                        .background {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .overlay {
                                    Circle()
                                        .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
                                }
                        }
                        .overlay {
                            Circle()
                                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close focus modes")
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.vertical, DesignSystem.Spacing.md)

            Divider()
                .overlay(DesignSystem.Colors.border.opacity(0.28))

            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    savedRoutinesSection
                    modeSyncStatusCard
                }
                .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.vertical, DesignSystem.Spacing.lg)
            }
        }
    }

    /// Domains for the routine being saved, else every listed mode.
    /// Empty refuses a Mac-and-iPhone claim.
    private var savingRoutineWebsiteDomains: [String] {
        let pendingIds = modeSyncManager.pendingModeSyncIds
            .union(modeSyncManager.failedModeSyncIds)
            .union(modeSyncManager.pendingRemoteDeleteModeIds)
        if !pendingIds.isEmpty {
            let matching = modeManager.modes.filter { pendingIds.contains($0.id) }
            if !matching.isEmpty {
                return matching.flatMap(\.websiteDomains)
            }
            return []
        }
        return modeManager.modes.flatMap(\.websiteDomains)
    }

    private var savingRoutineSyncSubtitle: String {
        let summary = modeSyncManager.modeSyncIssueSummary
        if BlockerIdentityHonestyPlanner.mayClaimOtherDevice(domains: savingRoutineWebsiteDomains) {
            return "\(summary) is updating across Mac and iPhone."
        }
        return "\(summary) is updating on this device."
    }

    private var savedRoutinesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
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
                         : savingRoutineSyncSubtitle)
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
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                    .strokeBorder(statusColor.opacity(isFailure ? 0.35 : 0.22), lineWidth: 1)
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
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.brand)
                    }
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.xl)
        // Empty Saved list is unfinished Focus craft — elevate until a routine exists.
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 16)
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

    /// Empty shells elevate; routines with apps/sites stay quiet Focus craft.
    private var isUnfinished: Bool {
        #if os(iOS)
        let hasLocalApps: Bool = {
            guard let selection = mode.appSelection else { return false }
            return !selection.applicationTokens.isEmpty ||
                !selection.categoryTokens.isEmpty ||
                !selection.webDomainTokens.isEmpty
        }()
        return mode.websiteDomains.isEmpty && !hasLocalApps
        #else
        return mode.websiteDomains.isEmpty
        #endif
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
        HStack(spacing: DesignSystem.Spacing.sm) {
            Button {
                onSelect()
            } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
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

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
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
                        }

                        Text("\(mode.durationFormatted) · \(protectionSummary)")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(
                                isUnfinished
                                    ? DesignSystem.Colors.textTertiary
                                    : DesignSystem.Colors.textSecondary
                            )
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
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .padding(.vertical, DesignSystem.Spacing.md)
        // Focus craft: elevate unfinished empty shells; ready routines stay quiet.
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            elevated: isUnfinished,
            selected: isSelected,
            shadowRadius: isUnfinished ? 14 : 0
        )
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
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Circle()
                                .fill(DesignSystem.Colors.backgroundElevated.opacity(0.92))
                        }
                }
                .overlay {
                    Circle()
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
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
    @State private var websiteDomains: [String]
    @State private var showingDeleteConfirm = false
    @State private var showingAppPicker = false
    @State private var isRequestingPickerAuth = false
    @State private var lastPickerAuthFailed = false
    @State private var confirmedEmptyAppSelection = false
    @State private var newWebsite: String = ""

    #if os(iOS)
    @State private var appSelection: FamilyActivitySelection
    @State private var lastReadableTokenLabels: [String] = []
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
    #if os(iOS)
    private var pickerAuthorization: ScreenTimeAuthorizationState {
        BlockEnforcementManager.shared.screenTimeAuthorizationState
    }

    private var pickerButtonTitle: String {
        ScreenTimePickerButtonCopyPolicy.title(
            hasSelection: hasAppSelection,
            authorization: pickerAuthorization
        )
    }

    private var pickerButtonSubtitle: String {
        ScreenTimePickerButtonCopyPolicy.subtitle(
            tokenCount: localScreenTimeTargetCount,
            confirmedEmpty: confirmedEmptyAppSelection,
            authorization: pickerAuthorization,
            lastAuthFailed: lastPickerAuthFailed
        )
    }

    private func openAppPickerRequestingAuthIfNeeded() {
        let enforcement = BlockEnforcementManager.shared
        enforcement.checkScreenTimeAuthorization()
        switch ScreenTimePickerPresentationPolicy.decision(
            for: enforcement.screenTimeAuthorizationState
        ) {
        case .presentPicker:
            lastPickerAuthFailed = false
            showingAppPicker = true
        case .showDeniedRepair:
            lastPickerAuthFailed = true
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        case .requestAuthorizationThenPresent:
            guard !isRequestingPickerAuth else { return }
            isRequestingPickerAuth = true
            Task { @MainActor in
                defer { isRequestingPickerAuth = false }
                do {
                    try await enforcement.requestScreenTimeAuthorization()
                    if enforcement.screenTimeAuthorizationState == .approved {
                        lastPickerAuthFailed = false
                        showingAppPicker = true
                    } else {
                        lastPickerAuthFailed = true
                    }
                } catch {
                    lastPickerAuthFailed = true
                }
            }
        }
    }
    #endif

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
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Text("Name")
                                .sectionHeader()

                            TextField("Routine name", text: $name)
                                .textFieldStyle(.plain)
                                .font(DesignSystem.Typography.body)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .padding(DesignSystem.Spacing.md)
                                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                        }

                        // Duration
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Text("Duration")
                                .sectionHeader()

                            #if os(iOS)
                            HStack(spacing: DesignSystem.Spacing.md) {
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
                            Text("Apps")
                                .sectionHeader()

                            Button {
                                openAppPickerRequestingAuthIfNeeded()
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
                                        Text(pickerButtonTitle)
                                            .font(DesignSystem.Typography.bodyMedium)
                                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                                        Text(pickerButtonSubtitle)
                                            .font(DesignSystem.Typography.caption)
                                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                                }
                                .padding(DesignSystem.Spacing.md)
                                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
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
                            Text("Websites")
                                .sectionHeader()

                            HStack(spacing: DesignSystem.Spacing.sm) {
                                Image(systemName: ReFocusIconography.Website.policy)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(DesignSystem.Colors.textMuted)

                                TextField("example.com", text: $newWebsite)
                                    .textFieldStyle(.plain)
                                    .font(DesignSystem.Typography.body)
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                                    #if os(iOS)
                                    .textInputAutocapitalization(.never)
                                    #endif
                                    .autocorrectionDisabled()
                                    .onSubmit {
                                        addWebsite()
                                    }

                                Button {
                                    addWebsite()
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(
                                            newWebsite.trimmingCharacters(in: .whitespaces).isEmpty
                                                ? DesignSystem.Colors.textMuted
                                                : DesignSystem.Colors.accent
                                        )
                                }
                                .buttonStyle(.plain)
                                .disabled(newWebsite.trimmingCharacters(in: .whitespaces).isEmpty)
                                .accessibilityLabel("Add website")
                            }
                            .padding(DesignSystem.Spacing.md)
                            .focusGlassCard(cornerRadius: DesignSystem.Radius.md)

                            if websiteDomains.isEmpty {
                                Text("Add sites for this routine.")
                                    .font(DesignSystem.Typography.caption)
                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(DesignSystem.Spacing.md)
                                    .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                            } else {
                                VStack(spacing: 0) {
                                    ForEach(websiteDomains, id: \.self) { domain in
                                        HStack(spacing: DesignSystem.Spacing.sm) {
                                            WebsiteFavicon(domain: domain, size: 24)

                                            Text(domain)
                                                .font(DesignSystem.Typography.body)
                                                .foregroundStyle(DesignSystem.Colors.textPrimary)

                                            Spacer()

                                            Button {
                                                withAnimation(DesignSystem.Animation.quick) {
                                                    websiteDomains = BlockerIdentityExpansionPlanner.domainsAfterRemoving(
                                                        domain,
                                                        from: websiteDomains
                                                    )
                                                }
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel("Remove \(domain)")
                                        }
                                        .padding(.horizontal, DesignSystem.Spacing.md)
                                        .padding(.vertical, DesignSystem.Spacing.sm)

                                        if domain != websiteDomains.last {
                                            Divider()
                                                .background(DesignSystem.Colors.borderSubtle)
                                        }
                                    }
                                }
                                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                            }
                        }

                        // Delete button (only for existing modes)
                        if existingMode != nil, onDelete != nil {
                            Button(role: .destructive) {
                                showingDeleteConfirm = true
                            } label: {
                                HStack {
                                    Image(systemName: "trash")
                                    Text("Delete Routine")
                                }
                                .font(DesignSystem.Typography.bodyMedium)
                                .foregroundStyle(DesignSystem.Colors.destructive)
                                .frame(maxWidth: .infinity)
                                .padding(DesignSystem.Spacing.md)
                                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, DesignSystem.Spacing.sm)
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
        .onChange(of: appSelection) { _, selection in
            confirmedEmptyAppSelection = selection.applicationTokens.isEmpty
                && selection.categoryTokens.isEmpty
                && selection.webDomainTokens.isEmpty
        }
        .screenTimeTokenIdentityCommitGate(
            selection: appSelection,
            pickerIsPresented: showingAppPicker,
            mode: .stageTitlesOnly,
            persistedThisContextEmpty: true,
            onTitles: { lastReadableTokenLabels = $0 }
        )
        #endif
        .preferredColorScheme(.dark)
    }

    private func addWebsite() {
        let toPersist = BlockerIdentityExpansionPlanner.domainsToPersist(
            adding: newWebsite,
            existing: Set(websiteDomains)
        )
        newWebsite = ""
        guard !toPersist.isEmpty else { return }

        withAnimation {
            websiteDomains.append(contentsOf: toPersist)
        }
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

    private func durationPicker(label: String, value: Binding<Int>, range: Range<Int>) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .padding(.horizontal, DesignSystem.Spacing.xxs)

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
            .frame(maxWidth: .infinity)
            .frame(height: 108)
            .clipped()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
    }

    private func saveMode() {
        var mode = existingMode ?? FocusMode(name: name)
        mode.name = name.trimmingCharacters(in: .whitespaces)
        mode.icon = selectedIcon
        mode.color = selectedGradient.primaryHex // Keep legacy color in sync
        mode.themeGradient = selectedGradient
        mode.duration = TimeInterval(hours * 3600 + minutes * 60)
        #if os(iOS)
        let tokenLabels = Array(Set(lastReadableTokenLabels + ScreenTimeTokenDisplayNameReader.labels(in: appSelection)))
        mode.websiteDomains = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: websiteDomains,
            tokenLabels: tokenLabels
        )
        mode.setAppSelection(appSelection)
        #else
        mode.websiteDomains = websiteDomains
        #endif

        onSave(mode)
        #if os(iOS)
        BlockEnforcementManager.shared.syncKnownIdentitiesFromScreenTimeSelection(
            appSelection,
            exceptModeID: mode.id
        )
        #endif
        dismiss()
    }
}

#Preview {
    FocusModesView()
}
