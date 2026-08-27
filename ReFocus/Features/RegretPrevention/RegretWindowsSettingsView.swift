import SwiftUI

/// Settings view for configuring guard times.
struct RegretWindowsSettingsView: View {
    @StateObject private var regretManager = RegretPreventionManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @ObservedObject private var blockEnforcementManager = BlockEnforcementManager.shared
    #if os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    #endif
    @Environment(\.dismiss) private var dismiss

    @State private var showingPaywall = false
    @State private var showingAddCustomWindow = false
    @State private var editingWindow: RegretWindow?

    private let initiallyShowingCustomEditor: Bool

    init(initiallyShowingCustomEditor: Bool = false) {
        self.initiallyShowingCustomEditor = initiallyShowingCustomEditor
    }

    private var guardStoreOwnsApps: Bool {
        #if os(macOS)
        ContextApplyHonestyPlanner.macNonTimerMayListReasons(
            contextActive: blockEnforcementManager.isRegretPreventionActive,
            savedApps: Set(macAppBlocker.blockedBundleIds),
            terminatorEnabled: macAppBlocker.isEnabled,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        #else
        true
        #endif
    }

    private var guardSurfaceIsActive: Bool {
        ContextApplyHonestyPlanner.guardSurfaceMayShowActive(
            protectionRecorded: regretManager.isProtectionActive,
            storeOwnsApps: guardStoreOwnsApps
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        if regretManager.config.isEnabled {
                            enableSection
                        }

                        if let message = regretManager.lastBackgroundWhenFailure {
                            backgroundWhenBanner(message)
                        }

                        guardTimesSection

                        if regretManager.config.isEnabled {
                            statusSection
                            addWindowSection
                        }
                    }
                    .padding(DesignSystem.Spacing.lg)
                }
            }
            .navigationTitle("Guard times")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PremiumPaywallView()
            }
            .sheet(isPresented: $showingAddCustomWindow) {
                CustomWindowEditorView(
                    window: nil,
                    onSave: { window in
                        regretManager.config.addWindow(window)
                    }
                )
                #if os(iOS)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(DesignSystem.Colors.background)
                #endif
            }
            .sheet(item: $editingWindow) { window in
                CustomWindowEditorView(
                    window: window,
                    onSave: { updatedWindow in
                        regretManager.config.updateWindow(updatedWindow)
                    }
                )
                #if os(iOS)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(DesignSystem.Colors.background)
                #endif
            }
            .onAppear {
                if initiallyShowingCustomEditor {
                    showingAddCustomWindow = true
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Enable Section

    private var enableSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: regretManager.config.isEnabled ? "shield.lefthalf.filled" : "shield")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))

                        Text("Guard times")
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        if !premiumManager.isPremium {
                            Text("Plan")
                                .font(DesignSystem.Typography.metricLabel)
                                .foregroundStyle(DesignSystem.Colors.background)
                                .padding(.horizontal, DesignSystem.Spacing.xxs + 2)
                                .padding(.vertical, DesignSystem.Spacing.xxxs)
                                .background {
                                    Capsule()
                                        .fill(DesignSystem.Colors.accent)
                                }
                        }
                    }

                    Text("Extra blocks are set.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Toggle("", isOn: Binding(
                    get: { regretManager.config.isEnabled },
                    set: { newValue in
                        if newValue && !premiumManager.isPremium {
                            showingPaywall = true
                        } else {
                            withAnimation(.spring(response: 0.3)) {
                                regretManager.config.isEnabled = newValue
                                regretManager.checkProtection()
                            }
                        }
                    }
                ))
                .tint(DesignSystem.Colors.accent)
                .labelsHidden()
            }
            .padding(DesignSystem.Spacing.xl)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.xl)
        }
    }

    private func backgroundWhenBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.warning)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text("Background when")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(message)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    // MARK: - Status Section

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            Text("Now")
                .sectionHeader()

            HStack(spacing: DesignSystem.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(guardSurfaceIsActive ? DesignSystem.Colors.accentSoft : DesignSystem.Colors.backgroundCard)
                        .frame(width: 44, height: 44)

                    Image(systemName: guardSurfaceIsActive ? "shield.lefthalf.filled" : "shield")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(guardSurfaceIsActive ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    Text(guardSurfaceIsActive ? "Blocking now" : "Set")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(regretManager.statusMessage)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                if guardSurfaceIsActive {
                    activeCountdownChip
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.xl,
                elevated: guardSurfaceIsActive,
                selected: guardSurfaceIsActive,
                shadowRadius: guardSurfaceIsActive ? 14 : 0
            )
        }
    }

    @ViewBuilder
    private var activeCountdownChip: some View {
        if let remaining = regretManager.formattedPostSessionRemaining {
            VStack(alignment: .trailing, spacing: 2) {
                Text("Left")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .tracking(0.6)
                Text(compactRemaining(from: remaining))
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .monospacedDigit()
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
        } else if let end = activeWindowEndDisplay {
            VStack(alignment: .trailing, spacing: 2) {
                Text("Until")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .tracking(0.6)
                Text(end)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .monospacedDigit()
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
        }
    }

    private var activeWindowEndDisplay: String? {
        guard let protection = regretManager.activeProtection,
              case .timeWindow = protection.reason else {
            return nil
        }
        return protection.window.endTime?.displayString
    }

    /// Compact mm:ss from manager's "Xm Ys remaining" string when present.
    private func compactRemaining(from formatted: String) -> String {
        if let remaining = regretManager.activeProtection?.remainingTime, remaining > 0 {
            let total = Int(remaining)
            let minutes = total / 60
            let seconds = total % 60
            return String(format: "%02d:%02d", minutes, seconds)
        }
        return formatted
    }

    // MARK: - Guard Times

    private var guardTimesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Suggested")
                .sectionHeader()

            if visibleGuardTimes.isEmpty {
                emptyState
            } else {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(visibleGuardTimes) { window in
                        guardTimeRow(window)
                    }
                }
            }
        }
    }

    private var visibleGuardTimes: [RegretWindow] {
        if regretManager.config.isEnabled {
            return regretManager.config.windows
        }

        return regretManager.config.windows.filter { $0.type != .custom }
    }

    /// Empty Suggested list is unfinished Focus craft — elevate until a guard time exists.
    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: "shield")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.accent)

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text("No guard times yet")
                    .font(DesignSystem.Typography.subheadline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(
                    premiumManager.isPremium
                        ? "Add late night or after-focus blocks."
                        : "See plan to turn on late night and after-focus blocks."
                )
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                if premiumManager.isPremium {
                    showingAddCustomWindow = true
                } else {
                    showingPaywall = true
                }
            } label: {
                Text(premiumManager.isPremium ? "Add guard time" : "See plan")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.vertical, DesignSystem.Spacing.sm)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.xl)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 16)
    }

    private func guardTimeRow(_ window: RegretWindow) -> some View {
        let isActive = ContextApplyHonestyPlanner.guardRowMayShowOnNow(
            applySucceeded: regretManager.isProtectionActive,
            isThisWindow: regretManager.activeProtection?.window.id == window.id,
            storeOwnsApps: guardStoreOwnsApps
        )
        let isReady = window.isEnabled && regretManager.config.isEnabled
        /// Plan / Use rows and disabled toggles elevate; ready enabled windows stay quiet Focus craft.
        let isUnfinished = !isReady

        return HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                    .fill(DesignSystem.Colors.backgroundCard)
                    .overlay {
                        if isReady {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                                .fill(DesignSystem.Colors.accentSoft)
                        }
                    }
                    .frame(width: 40, height: 40)

                Image(systemName: window.type.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(isReady ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(guardTimeTitle(for: window))
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(isReady ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)

                    if isActive {
                        Text("On now")
                            .font(DesignSystem.Typography.metricLabel)
                            .foregroundStyle(DesignSystem.Colors.background)
                            .padding(.horizontal, DesignSystem.Spacing.xxs + 2)
                            .padding(.vertical, DesignSystem.Spacing.xxxs)
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.accent)
                            }
                    }
                }

                Text(windowSubtitle(for: window))
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(
                        isUnfinished
                            ? DesignSystem.Colors.textTertiary
                            : DesignSystem.Colors.textSecondary
                    )
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            if regretManager.config.isEnabled, premiumManager.isPremium {
                if window.type == .custom {
                    Button {
                        editingWindow = window
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                    }
                    .buttonStyle(.plain)
                }

                Toggle("", isOn: Binding(
                    get: {
                        regretManager.config.windows.first(where: { $0.id == window.id })?.isEnabled ?? false
                    },
                    set: { newValue in
                        setGuardTime(window, isEnabled: newValue)
                    }
                ))
                .tint(DesignSystem.Colors.accent)
                .labelsHidden()
            } else {
                Button(premiumManager.isPremium ? "Use" : "See plan") {
                    enableGuardTimes(startingWith: window)
                }
                .font(DesignSystem.Typography.buttonSmall)
                .foregroundStyle(DesignSystem.Colors.background)
                .padding(.horizontal, DesignSystem.Spacing.md)
                .padding(.vertical, DesignSystem.Spacing.xs + 1)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(DesignSystem.Spacing.md)
        // Focus craft: elevate unfinished / Plan rows; ready enabled windows stay quiet.
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            elevated: isUnfinished || isActive,
            selected: isActive,
            shadowRadius: (isUnfinished || isActive) ? 14 : 0
        )
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                    .fill(guardTimeBackgroundColor(for: window.type))
                    .allowsHitTesting(false)
            }
        }
    }

    private func guardTimeTitle(for window: RegretWindow) -> String {
        switch window.type {
        case .lateNight:
            return "Late night"
        case .postSession:
            return "After focus"
        case .custom:
            return window.name
        }
    }

    private func guardTimeBackgroundColor(for type: RegretWindowType) -> Color {
        switch type {
        case .lateNight:
            return DesignSystem.Colors.backgroundCardHover.opacity(0.58)
        case .postSession:
            return DesignSystem.Colors.brand.opacity(0.08)
        case .custom:
            return DesignSystem.Colors.accentMuted.opacity(0.10)
        }
    }

    private func enableGuardTimes(startingWith window: RegretWindow) {
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        var updatedConfig = regretManager.config
        updatedConfig.isEnabled = true
        if let index = updatedConfig.windows.firstIndex(where: { $0.id == window.id }) {
            updatedConfig.windows[index].isEnabled = true
        }

        withAnimation(.spring(response: 0.3)) {
            regretManager.config = updatedConfig
            regretManager.checkProtection()
        }
    }

    private func setGuardTime(_ window: RegretWindow, isEnabled: Bool) {
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        var updatedConfig = regretManager.config
        updatedConfig.isEnabled = true
        if let index = updatedConfig.windows.firstIndex(where: { $0.id == window.id }) {
            updatedConfig.windows[index].isEnabled = isEnabled
        }

        withAnimation(.spring(response: 0.3)) {
            regretManager.config = updatedConfig
            regretManager.checkProtection()
        }
    }

    private func windowSubtitle(for window: RegretWindow) -> String {
        switch window.type {
        case .lateNight:
            if let start = window.startTime, let end = window.endTime {
                return "\(start.displayString) – \(end.displayString)"
            }
            return "11:00 PM – 6:00 AM"

        case .postSession:
            if let duration = window.durationMinutes {
                return "\(duration) minutes after each session"
            }
            return "30 minutes after each session"

        case .custom:
            if let start = window.startTime, let end = window.endTime {
                return "\(start.displayString) – \(end.displayString)"
            }
            return "Custom time range"
        }
    }

    // MARK: - Add Guard Time

    private var addWindowSection: some View {
        Button {
            showingAddCustomWindow = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20, weight: .medium))

                Text("Add guard time")
                    .font(DesignSystem.Typography.bodyMedium)

                Spacer()
            }
            .foregroundStyle(DesignSystem.Colors.accent)
            .padding(DesignSystem.Spacing.md)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Custom Guard Time Editor

/// Calm Opal editor sheet for a custom guard time — Focus craft fields, not system Form chrome.
/// Paid tier copy stays Plan/Premium — never PRO.
struct CustomWindowEditorView: View {
    let window: RegretWindow?
    let onSave: (RegretWindow) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var startHour: Int = 9
    @State private var startMinute: Int = 0
    @State private var endHour: Int = 17
    @State private var endMinute: Int = 0
    @State private var message: String = ""

    private var isEditing: Bool { window != nil }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedName.isEmpty
    }

    private var previewTitle: String {
        trimmedName.isEmpty ? "New guard time" : trimmedName
    }

    private var previewTimeRange: String {
        let start = TimeComponents(hour: startHour, minute: startMinute).displayString
        let end = TimeComponents(hour: endHour, minute: endMinute).displayString
        return "\(start) – \(end)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        editorSummaryCard

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Name")
                                .sectionHeader()

                            TextField("e.g. Morning", text: $name)
                                .textFieldStyle(.plain)
                                .font(DesignSystem.Typography.body)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .padding(DesignSystem.Spacing.md)
                                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                        }

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Time")
                                .sectionHeader()

                            #if os(iOS)
                            HStack(spacing: DesignSystem.Spacing.md) {
                                timeOfDayPickerCard(
                                    label: "Start",
                                    hour: $startHour,
                                    minute: $startMinute
                                )
                                timeOfDayPickerCard(
                                    label: "End",
                                    hour: $endHour,
                                    minute: $endMinute
                                )
                            }
                            #else
                            HStack(spacing: DesignSystem.Spacing.lg) {
                                MacInlineTimeOfDayPicker(
                                    label: "Start",
                                    hour: $startHour,
                                    minute: $startMinute,
                                    accentColor: DesignSystem.Colors.accent,
                                    minuteStep: 15
                                )

                                MacInlineTimeOfDayPicker(
                                    label: "End",
                                    hour: $endHour,
                                    minute: $endMinute,
                                    accentColor: DesignSystem.Colors.accent,
                                    minuteStep: 15
                                )
                            }
                            .padding(DesignSystem.Spacing.md)
                            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
                            #endif
                        }

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Note")
                                .sectionHeader()

                            TextField("Optional note for this guard…", text: $message, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(DesignSystem.Typography.body)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .lineLimit(3...6)
                                .padding(DesignSystem.Spacing.md)
                                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                        }
                    }
                    .padding(DesignSystem.Spacing.lg)
                }
            }
            .navigationTitle(isEditing ? "Edit guard time" : "New guard time")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveWindow()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(canSave ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
                    .disabled(!canSave)
                }
            }
            .onAppear {
                if let window = window {
                    name = window.name
                    startHour = window.startTime?.hour ?? 9
                    startMinute = window.startTime?.minute ?? 0
                    endHour = window.endTime?.hour ?? 17
                    endMinute = window.endTime?.minute ?? 0
                    message = window.message
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var editorSummaryCard: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(DesignSystem.Colors.accentSoft)

                Image(systemName: "clock")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.accent)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                Text(previewTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(previewTimeRange)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .monospacedDigit()

                Text("Blocks during this window.")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            elevated: true,
            shadowRadius: 12
        )
    }

    #if os(iOS)
    private func timeOfDayPickerCard(
        label: String,
        hour: Binding<Int>,
        minute: Binding<Int>
    ) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .padding(.horizontal, DesignSystem.Spacing.xxs)

            HStack(spacing: DesignSystem.Spacing.xxs) {
                Picker("Hour", selection: hour) {
                    ForEach(0..<24, id: \.self) { value in
                        Text(String(format: "%02d", value)).tag(value)
                    }
                }
                .pickerStyle(.wheel)
                .frame(width: 56, height: 108)
                .clipped()

                Text(":")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Picker("Minute", selection: minute) {
                    ForEach([0, 15, 30, 45], id: \.self) { value in
                        Text(String(format: "%02d", value)).tag(value)
                    }
                }
                .pickerStyle(.wheel)
                .frame(width: 56, height: 108)
                .clipped()
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
    }
    #endif

    private func saveWindow() {
        guard canSave else { return }

        var newWindow: RegretWindow
        let resolvedName = trimmedName

        if let existing = window {
            newWindow = existing
            newWindow.name = resolvedName
            newWindow.startTime = TimeComponents(hour: startHour, minute: startMinute)
            newWindow.endTime = TimeComponents(hour: endHour, minute: endMinute)
            newWindow.message = message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? RegretWindowType.custom.defaultMessage
                : message.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            let note = message.trimmingCharacters(in: .whitespacesAndNewlines)
            newWindow = RegretWindow.custom(
                name: resolvedName,
                startTime: TimeComponents(hour: startHour, minute: startMinute),
                endTime: TimeComponents(hour: endHour, minute: endMinute),
                message: note.isEmpty ? nil : note
            )
        }

        onSave(newWindow)
        dismiss()
    }
}

#Preview {
    RegretWindowsSettingsView()
}
