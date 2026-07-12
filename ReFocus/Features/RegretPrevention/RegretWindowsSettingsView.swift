import SwiftUI

/// Settings view for configuring guard times.
struct RegretWindowsSettingsView: View {
    @StateObject private var regretManager = RegretPreventionManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showingPaywall = false
    @State private var showingAddCustomWindow = false
    @State private var editingWindow: RegretWindow?

    private let initiallyShowingCustomEditor: Bool

    init(initiallyShowingCustomEditor: Bool = false) {
        self.initiallyShowingCustomEditor = initiallyShowingCustomEditor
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
            }
            .sheet(item: $editingWindow) { window in
                CustomWindowEditorView(
                    window: window,
                    onSave: { updatedWindow in
                        regretManager.config.updateWindow(updatedWindow)
                    }
                )
            }
            .onAppear {
                if initiallyShowingCustomEditor {
                    showingAddCustomWindow = true
                }
            }
        }
        .preferredColorScheme(.light)
    }

    // MARK: - Enable Section

    private var enableSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(DesignSystem.Colors.backgroundCard)
                    .overlay {
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                    }
                    .frame(height: 100)

                HStack {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        HStack(spacing: DesignSystem.Spacing.xs) {
                            Image(systemName: regretManager.config.isEnabled ? "shield.lefthalf.filled" : "shield")
                                .font(.system(size: 18))

                            Text("Guard times")
                                .font(.system(size: 17, weight: .semibold))
                        }
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Extra blocks are set.")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    Spacer()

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
                .padding(DesignSystem.Spacing.lg)

                // Plan badge
                if !premiumManager.isPremium {
                    Text("Plan")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.brand)
                        }
                        .padding(12)
                }
            }
        }
    }

    // MARK: - Status Section

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Now")
                .sectionHeader()

            HStack(spacing: DesignSystem.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(regretManager.isProtectionActive ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundElevated)
                        .frame(width: 44, height: 44)

                    Image(systemName: "shield")
                        .font(.system(size: 20))
                        .foregroundStyle(regretManager.isProtectionActive ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(regretManager.isProtectionActive ? "Blocking now" : "Set")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(regretManager.statusMessage)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer()
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
        }
    }

    // MARK: - Guard Times

    private var guardTimesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Suggested")
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)

            VStack(spacing: DesignSystem.Spacing.sm) {
                ForEach(visibleGuardTimes) { window in
                    guardTimeRow(window)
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

    private func guardTimeRow(_ window: RegretWindow) -> some View {
        let isActive = window.isCurrentlyActive && window.isEnabled && regretManager.config.isEnabled
        let isReady = window.isEnabled && regretManager.config.isEnabled

        return HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(isReady ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundElevated)
                    .frame(width: 40, height: 40)

                Image(systemName: window.type.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(isReady ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(guardTimeTitle(for: window))
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(isReady ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)

                    if isActive {
                        Text("On now")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.background)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.brand)
                            }
                    }
                }

                Text(windowSubtitle(for: window))
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            Spacer()

            if regretManager.config.isEnabled, premiumManager.isPremium {
                if window.type == .custom {
                    Button {
                        editingWindow = window
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 14))
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                    }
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
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(isActive ? guardTimeBackgroundColor(for: window.type) : DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.brand.opacity(0.24), lineWidth: 1)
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
                    .font(.system(size: 20))

                Text("Add guard time")
                    .font(DesignSystem.Typography.bodyMedium)

                Spacer()
            }
            .foregroundStyle(DesignSystem.Colors.accent)
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.accentSoft)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Custom Guard Time Editor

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

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.xl) {
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Text("Name")
                                .sectionHeader()

                            TextField("e.g., Morning", text: $name)
                                .textFieldStyle(.roundedBorder)
                                .font(DesignSystem.Typography.body)
                        }

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Text("Time")
                                .sectionHeader()

                            #if os(iOS)
                            HStack(spacing: DesignSystem.Spacing.lg) {
                                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                                    Text("Start")
                                        .font(DesignSystem.Typography.caption)
                                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                                    HStack(spacing: DesignSystem.Spacing.xs) {
                                        Picker("Hour", selection: $startHour) {
                                            ForEach(0..<24, id: \.self) { hour in
                                                Text(String(format: "%02d", hour)).tag(hour)
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 60, height: 100)
                                        .clipped()

                                        Text(":")

                                        Picker("Minute", selection: $startMinute) {
                                            ForEach([0, 15, 30, 45], id: \.self) { minute in
                                                Text(String(format: "%02d", minute)).tag(minute)
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 60, height: 100)
                                        .clipped()
                                    }
                                }

                                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                                    Text("End")
                                        .font(DesignSystem.Typography.caption)
                                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                                    HStack(spacing: DesignSystem.Spacing.xs) {
                                        Picker("Hour", selection: $endHour) {
                                            ForEach(0..<24, id: \.self) { hour in
                                                Text(String(format: "%02d", hour)).tag(hour)
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 60, height: 100)
                                        .clipped()

                                        Text(":")

                                        Picker("Minute", selection: $endMinute) {
                                            ForEach([0, 15, 30, 45], id: \.self) { minute in
                                                Text(String(format: "%02d", minute)).tag(minute)
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 60, height: 100)
                                        .clipped()
                                    }
                                }
                            }
                            .padding(DesignSystem.Spacing.md)
                            .background {
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                    .fill(DesignSystem.Colors.backgroundCard)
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
                            #endif
                        }

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                            Text("Message")
                                .sectionHeader()

                            TextField("Optional note...", text: $message, axis: .vertical)
                                .textFieldStyle(.roundedBorder)
                                .font(DesignSystem.Typography.body)
                                .lineLimit(3...6)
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
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .disabled(name.isEmpty)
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
        .preferredColorScheme(.light)
    }

    private func saveWindow() {
        var newWindow: RegretWindow

        if let existing = window {
            newWindow = existing
            newWindow.name = name
            newWindow.startTime = TimeComponents(hour: startHour, minute: startMinute)
            newWindow.endTime = TimeComponents(hour: endHour, minute: endMinute)
            newWindow.message = message.isEmpty ? RegretWindowType.custom.defaultMessage : message
        } else {
            newWindow = RegretWindow.custom(
                name: name,
                startTime: TimeComponents(hour: startHour, minute: startMinute),
                endTime: TimeComponents(hour: endHour, minute: endMinute),
                message: message.isEmpty ? nil : message
            )
        }

        onSave(newWindow)
        dismiss()
    }
}

#Preview {
    RegretWindowsSettingsView()
}
