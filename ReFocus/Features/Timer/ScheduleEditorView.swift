import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
#endif

/// View for creating or editing a focus schedule
struct ScheduleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var scheduleManager = ScheduleManager.shared
    @StateObject private var premiumManager = PremiumManager.shared

    @State private var name: String
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var selectedDays: Set<Weekday>
    @State private var isStrictMode: Bool
    @State private var selectedGradient: ThemeGradient

    // App and website blocking
    @State private var appSelectionData: Data?
    @State private var websiteDomains: [String]
    @State private var newWebsite: String = ""
    @State private var showingAppPicker = false

    @State private var showingPaywall = false
    @State private var showingStrictModeWarning = false
    @State private var showingDeleteConfirm = false
    @State private var showingStyleControls = false

    #if os(iOS)
    @State private var familyActivitySelection = FamilyActivitySelection()
    #endif

    private let existingSchedule: FocusSchedule?
    private let isEditing: Bool
    private let onSave: (() -> Void)?
    private let onCancel: (() -> Void)?

    init(schedule: FocusSchedule? = nil, onSave: (() -> Void)? = nil, onCancel: (() -> Void)? = nil) {
        self.existingSchedule = schedule
        self.isEditing = schedule != nil
        self.onSave = onSave
        self.onCancel = onCancel

        let s = schedule ?? .default
        _name = State(initialValue: s.name)
        _startTime = State(initialValue: s.startTime.date)
        _endTime = State(initialValue: s.endTime.date)
        _selectedDays = State(initialValue: s.days)
        _isStrictMode = State(initialValue: s.isStrictMode)
        _selectedGradient = State(initialValue: s.themeGradient)
        _appSelectionData = State(initialValue: s.appSelectionData)
        _websiteDomains = State(initialValue: s.websiteDomains)

        #if os(iOS)
        if let data = s.appSelectionData,
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            _familyActivitySelection = State(initialValue: selection)
        }
        #endif
    }

    #if os(iOS)
    private var hasAppSelection: Bool {
        !familyActivitySelection.applicationTokens.isEmpty ||
        !familyActivitySelection.categoryTokens.isEmpty ||
        !familyActivitySelection.webDomainTokens.isEmpty
    }

    private var localScreenTimeTargetCount: Int {
        familyActivitySelection.applicationTokens.count +
        familyActivitySelection.categoryTokens.count +
        familyActivitySelection.webDomainTokens.count
    }
    #endif

    private var appBlockingButtonTitle: String {
        #if os(iOS)
        hasAppSelection ? "Change apps" : "Choose apps"
        #else
        "App Blocking Unavailable"
        #endif
    }

    private var appBlockingButtonAccessibilityLabel: String {
        #if os(iOS)
        hasAppSelection ? "Change \(localScreenTimeTargetCount) selected blockers. Deselect items below." : "Choose apps for this schedule"
        #else
        "Screen Time app blocking is not available on macOS"
        #endif
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    // Name
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Schedule name")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                        TextField("e.g. Work Hours", text: $name)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .padding()
                            .background {
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                    .fill(DesignSystem.Colors.backgroundCard)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                            }
                    }

                    // Time pickers
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Time")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                        #if os(macOS)
                        HStack(spacing: DesignSystem.Spacing.lg) {
                            MacInlineTimePicker(label: "Start", time: $startTime, accentColor: selectedColor)
                            MacInlineTimePicker(label: "End", time: $endTime, accentColor: selectedColor)
                        }
                        #else
                        HStack(spacing: DesignSystem.Spacing.md) {
                            timePickerCard(label: "Start", time: $startTime)
                            timePickerCard(label: "End", time: $endTime)
                        }
                        #endif
                    }

                    // Days selector
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Active days")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                        daysPicker
                    }

                    // App blocking section
                    appBlockingSection

                    // Website blocking section
                    websiteBlockingSection

                    // Strict mode toggle
                    strictModeRow

                    // Cosmetic controls stay after the blocking flow.
                    scheduleStyleSection

                    // Delete button (only when editing)
                    if isEditing {
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Delete Schedule")
                            }
                            .foregroundStyle(DesignSystem.Colors.destructive)
                        }
                        .padding(.top, DesignSystem.Spacing.lg)
                    }
                }
                .padding()
                .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(isEditing ? "Edit Schedule" : "New Schedule")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .navigationBarBackButtonHidden(true)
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
                    saveSchedule()
                }
                .fontWeight(.semibold)
                .foregroundStyle(isValid ? selectedColor : DesignSystem.Colors.textMuted)
                .disabled(!isValid)
            }
        }
        #if os(iOS)
        .familyActivityPicker(
            isPresented: $showingAppPicker,
            selection: $familyActivitySelection
        )
        .onChange(of: familyActivitySelection) { _, newSelection in
            appSelectionData = hasTokens(in: newSelection) ? try? JSONEncoder().encode(newSelection) : nil
        }
        #endif
        .confirmationDialog(
            "Delete Schedule",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let schedule = existingSchedule {
                    scheduleManager.deleteSchedule(id: schedule.id)
                    if let onCancel = onCancel {
                        onCancel()
                    } else {
                        dismiss()
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete this schedule.")
        }
        .preferredColorScheme(.light)
    }

    // MARK: - Gradient Picker

    private var selectedColor: Color {
        DesignSystem.Colors.brand
    }

    private var editorSummaryCard: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(selectedColor.opacity(0.18))

                Image(systemName: "calendar")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(selectedColor)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(name.trimmingCharacters(in: .whitespaces).isEmpty ? "New automation" : name)
                        .font(DesignSystem.Typography.subheadline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    if isStrictMode {
                        Label("Strict", systemImage: "lock.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.caution)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.caution.opacity(0.12))
                            }
                    }
                }

                Text("\(timeRangePreview) · \(daysDescription) · \(calculateDuration())")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)

                if !isValid {
                    Text(validationMessage)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.caution)
                }
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text("Rule")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(selectedColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background {
                    Capsule()
                        .fill(selectedColor.opacity(0.12))
                }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private var scheduleStyleSection: some View {
        DisclosureGroup(isExpanded: $showingStyleControls) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("Color")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                gradientPicker
            }
            .padding(.top, DesignSystem.Spacing.sm)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: selectedGradient.primaryHex),
                                Color(hex: selectedGradient.secondaryHex)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 22, height: 22)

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
        .padding()
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private var timeRangePreview: String {
        let start = TimeComponents.from(date: startTime)
        let end = TimeComponents.from(date: endTime)
        return "\(start.formatted) - \(end.formatted)"
    }

    private var validationMessage: String {
        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            return "Name this automation before saving."
        }
        if selectedDays.isEmpty {
            return "Choose at least one active day."
        }
        if !(TimeComponents.from(date: startTime) < TimeComponents.from(date: endTime)) {
            return "End time must be after start time."
        }
        return "Complete the required fields before saving."
    }

    private var gradientPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                ForEach(ThemeGradient.allCases, id: \.self) { gradient in
                    gradientButton(gradient)
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func gradientButton(_ gradient: ThemeGradient) -> some View {
        let isSelected = selectedGradient == gradient

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                selectedGradient = gradient
            }
        } label: {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: gradient.primaryHex),
                            Color(hex: gradient.secondaryHex),
                            Color(hex: gradient.tertiaryHex)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 44, height: 44)
                .overlay {
                    if isSelected {
                        Circle()
                            .strokeBorder(.white, lineWidth: 3)
                    }
                }
                .shadow(color: Color(hex: gradient.primaryHex).opacity(isSelected ? 0.5 : 0), radius: 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Days Picker

    private var daysPicker: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            // Quick select buttons
            HStack(spacing: DesignSystem.Spacing.sm) {
                quickSelectButton("Weekdays", days: Set(Weekday.weekdays))
                quickSelectButton("Weekend", days: Set(Weekday.weekend))
                quickSelectButton("Every Day", days: Set(Weekday.allCases))
            }

            // Individual day buttons
            HStack(spacing: DesignSystem.Spacing.xs) {
                ForEach(Weekday.allCases) { day in
                    dayButton(day)
                }
            }
        }
    }

    private func quickSelectButton(_ label: String, days: Set<Weekday>) -> some View {
        let isSelected = selectedDays == days

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                selectedDays = days
            }
        } label: {
            Text(label)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(isSelected ? .white : DesignSystem.Colors.textPrimary)
                .padding(.horizontal, DesignSystem.Spacing.sm)
                .padding(.vertical, DesignSystem.Spacing.xs)
                .background {
                    Capsule()
                        .fill(isSelected ? selectedColor : DesignSystem.Colors.backgroundCard)
                }
                .overlay {
                    if !isSelected {
                        Capsule()
                            .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private func dayButton(_ day: Weekday) -> some View {
        let isSelected = selectedDays.contains(day)

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                if isSelected {
                    selectedDays.remove(day)
                } else {
                    selectedDays.insert(day)
                }
            }
        } label: {
            Text(day.initial)
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(isSelected ? .white : DesignSystem.Colors.textPrimary)
                .frame(width: 40, height: 40)
                .background {
                    if isSelected {
                        Circle()
                            .fill(selectedColor)
                    } else {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
                }
                .overlay {
                    if !isSelected {
                        Circle()
                            .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Time Picker

    private func timePickerCard(label: String, time: Binding<Date>) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            DatePicker("", selection: time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.compact)
                .labelsHidden()
                .tint(selectedColor)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    // MARK: - Strict Mode

    private var strictModeRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(selectedColor)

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
                                    .fill(selectedColor)
                            }
                    }
                }

                Text("Cannot be disabled during scheduled hours")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { isStrictMode },
                set: { newValue in
                    if newValue {
                        // Trying to enable strict mode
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
            .tint(selectedColor)
            .labelsHidden()
        }
        .padding()
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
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
            Text("Once active, you won't be able to disable blocking or end the schedule early. This helps you stay committed to your focus goals.\n\nAre you sure you want to enable Strict Mode?")
        }
    }

    // MARK: - App Blocking Section

    private var appBlockingSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack {
                Text("Apps")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            Button {
                #if os(iOS)
                showingAppPicker = true
                #endif
            } label: {
                HStack {
                    appBlockingLeadingIcon

                    VStack(alignment: .leading, spacing: 2) {
                        Text(appBlockingButtonTitle)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        #if os(iOS)
                        if hasAppSelection {
                            Text("\(localScreenTimeTargetCount) selected. Deselect below.")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(selectedColor)
                        } else {
                            Text("Only iPhone.")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textTertiary)
                        }
                        #else
                        Text("Not available on macOS")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                        #endif
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundCard)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(appBlockingButtonAccessibilityLabel)

            #if os(iOS)
            if hasAppSelection {
                AppSelectionRemovalRail(
                    selection: familyActivitySelection,
                    accentColor: selectedColor,
                    onClearAll: clearAppSelection,
                    onRemoveApplication: removeApplicationToken,
                    onRemoveCategory: removeCategoryToken,
                    onRemoveWebDomain: removeWebDomainToken
                )
            }
            #endif
        }
    }

    @ViewBuilder
    private var appBlockingLeadingIcon: some View {
        #if os(iOS)
        if hasAppSelection {
            ReFocusScreenTimeTargetIcon(
                selection: familyActivitySelection,
                size: 34,
                tint: selectedColor
            )
        } else {
            ReFocusTargetMark(kind: .apps, size: 34, tint: selectedColor)
        }
        #else
        ReFocusTargetMark(kind: .apps, size: 34, tint: selectedColor)
        #endif
    }

    // MARK: - Website Blocking Section

    private var websiteBlockingSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Websites")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            VStack(spacing: DesignSystem.Spacing.sm) {
                // Add website input
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: ReFocusIconography.Website.policy)
                        .font(.system(size: 16))
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    TextField("e.g. google.com", text: $newWebsite)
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
                            .foregroundStyle(newWebsite.isEmpty ? DesignSystem.Colors.textMuted : selectedColor)
                    }
                    .disabled(newWebsite.isEmpty)
                }
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .fill(DesignSystem.Colors.backgroundCard)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                        .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                }

                // Website list
                if !websiteDomains.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(websiteDomains, id: \.self) { domain in
                            HStack(spacing: DesignSystem.Spacing.sm) {
                                WebsiteFavicon(domain: domain, size: 24, style: .standard)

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
                                        .foregroundStyle(DesignSystem.Colors.textMuted)
                                }
                            }
                            .padding(.horizontal, DesignSystem.Spacing.md)
                            .padding(.vertical, DesignSystem.Spacing.sm)

                            if domain != websiteDomains.last {
                                Divider()
                                    .background(DesignSystem.Colors.border)
                            }
                        }
                    }
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                    }
                }
            }
        }
    }

    private func addWebsite() {
        let domain = newWebsite.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")

        guard !domain.isEmpty && !websiteDomains.contains(domain) else {
            newWebsite = ""
            return
        }

        withAnimation {
            websiteDomains.append(domain)
            newWebsite = ""
        }
    }

    // MARK: - Duration Preview

    private var durationPreview: some View {
        let duration = calculateDuration()

        return VStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "sparkles")
                .font(.system(size: 24, weight: .thin))
                .foregroundStyle(selectedColor)

            Text("\(duration) of focused time")
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            Text(selectedDays.isEmpty ? "Select days to schedule" : daysDescription)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private var daysDescription: String {
        if selectedDays == Set(Weekday.weekdays) {
            return "Every weekday"
        } else if selectedDays == Set(Weekday.weekend) {
            return "Every weekend"
        } else if selectedDays == Set(Weekday.allCases) {
            return "Every day"
        } else {
            return selectedDays.sorted { $0.rawValue < $1.rawValue }
                .map { $0.shortName }
                .joined(separator: ", ")
        }
    }

    private func calculateDuration() -> String {
        let start = TimeComponents.from(date: startTime)
        let end = TimeComponents.from(date: endTime)

        guard start < end else { return "0 hours" }

        let minutes = end.totalMinutes - start.totalMinutes
        let hours = minutes / 60
        let remainingMinutes = minutes % 60

        if hours > 0 && remainingMinutes > 0 {
            return "\(hours)h \(remainingMinutes)m"
        } else if hours > 0 {
            return "\(hours) hour\(hours > 1 ? "s" : "")"
        } else {
            return "\(remainingMinutes) minutes"
        }
    }

    #if os(iOS)
    private func hasTokens(in selection: FamilyActivitySelection) -> Bool {
        !selection.applicationTokens.isEmpty ||
        !selection.categoryTokens.isEmpty ||
        !selection.webDomainTokens.isEmpty
    }

    private func clearAppSelection() {
        updateAppSelection(FamilyActivitySelection())
    }

    private func removeApplicationToken(_ token: ApplicationToken) {
        var selection = familyActivitySelection
        selection.applicationTokens.remove(token)
        updateAppSelection(selection)
    }

    private func removeCategoryToken(_ token: ActivityCategoryToken) {
        var selection = familyActivitySelection
        selection.categoryTokens.remove(token)
        updateAppSelection(selection)
    }

    private func removeWebDomainToken(_ token: WebDomainToken) {
        var selection = familyActivitySelection
        selection.webDomainTokens.remove(token)
        updateAppSelection(selection)
    }

    private func updateAppSelection(_ selection: FamilyActivitySelection) {
        familyActivitySelection = selection
        appSelectionData = hasTokens(in: selection) ? try? JSONEncoder().encode(selection) : nil
    }
    #endif

    // MARK: - Validation & Save

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !selectedDays.isEmpty &&
        TimeComponents.from(date: startTime) < TimeComponents.from(date: endTime)
    }

    private func saveSchedule() {
        let schedule = FocusSchedule(
            id: existingSchedule?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespaces),
            startTime: TimeComponents.from(date: startTime),
            endTime: TimeComponents.from(date: endTime),
            days: selectedDays,
            isEnabled: existingSchedule?.isEnabled ?? true,
            isStrictMode: isStrictMode,
            focusModeId: nil,
            themeGradient: selectedGradient,
            appSelectionData: appSelectionData,
            websiteDomains: websiteDomains
        )

        if isEditing {
            scheduleManager.updateSchedule(schedule)
        } else {
            scheduleManager.addSchedule(schedule)
        }

        if let onSave = onSave {
            onSave()
        } else {
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        ScheduleEditorView()
    }
}
