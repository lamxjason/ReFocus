import SwiftUI
#if os(iOS)
import FamilyControls
import ManagedSettings
import UIKit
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
    @State private var isRequestingPickerAuth = false
    @State private var lastPickerAuthFailed = false
    @State private var confirmedEmptyAppSelection = false

    @State private var macBlockedBundleIds: Set<String>
    @State private var showingMacAppPicker = false
    @State private var showingPaywall = false
    @State private var showingDeleteConfirm = false
    @State private var showingTimeEditor = false
    @State private var showingDaysEditor = false
    @State private var showingBlocksEditor = false

    #if os(iOS)
    @State private var familyActivitySelection = FamilyActivitySelection()
    @State private var lastReadableTokenLabels: [String] = []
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
        _macBlockedBundleIds = State(initialValue: Set(s.resolvedMacBundleIds))

        #if os(iOS)
        if let data = s.appSelectionData,
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            _familyActivitySelection = State(initialValue: selection)
        }
        #endif
    }

    #if os(iOS)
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
            lastPickerAuthFailed = false
            Task { @MainActor in
                defer { isRequestingPickerAuth = false }
                do {
                    try await enforcement.requestScreenTimeAuthorization()
                    if enforcement.screenTimeAuthorizationState == .approved {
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
        ScreenTimePickerButtonCopyPolicy.title(
            hasSelection: hasAppSelection,
            authorization: BlockEnforcementManager.shared.screenTimeAuthorizationState
        )
        #else
        macBlockedBundleIds.isEmpty ? "Choose Mac apps" : "\(macBlockedBundleIds.count) Mac apps"
        #endif
    }

    private var appBlockingButtonSubtitle: String {
        #if os(iOS)
        ScreenTimePickerButtonCopyPolicy.subtitle(
            tokenCount: localScreenTimeTargetCount,
            confirmedEmpty: confirmedEmptyAppSelection,
            authorization: BlockEnforcementManager.shared.screenTimeAuthorizationState,
            lastAuthFailed: lastPickerAuthFailed
        )
        #else
        macBlockedBundleIds.isEmpty
            ? "This schedule only. Not the saved Apps list."
            : "\(macBlockedBundleIds.count) selected for this schedule."
        #endif
    }

    private var appBlockingButtonAccessibilityLabel: String {
        #if os(iOS)
        hasAppSelection ? "Change \(localScreenTimeTargetCount) selected blockers. Deselect items below." : "Choose apps for this schedule"
        #else
        macBlockedBundleIds.isEmpty
            ? "Choose Mac apps for this schedule"
            : "Change \(macBlockedBundleIds.count) Mac apps for this schedule"
        #endif
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Text(ScheduleEditorCopyPlanner.title(isEditing: isEditing))
                    .font(DesignSystem.Typography.timerSmall)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .padding(.top, DesignSystem.Spacing.sm)

                Text(ScheduleEditorCopyPlanner.subtitle)
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(.top, DesignSystem.Spacing.sm)

                editorRow(title: "Time", detail: editorTimeDetail) {
                    showingTimeEditor = true
                }
                .padding(.top, DesignSystem.Spacing.lg)

                editorRow(title: "Days", detail: editorDaysDetail) {
                    showingDaysEditor = true
                }
                .padding(.top, DesignSystem.Spacing.md)

                editorRow(title: "Blocks", detail: editorBlocksDetail) {
                    showingBlocksEditor = true
                }
                .padding(.top, DesignSystem.Spacing.md)

                editorRow(
                    title: HowStrictPlanner.scheduleRowTitle,
                    detail: HowStrictPlanner.scheduleRowDetail(isLocked: isStrictMode)
                ) {
                    applyScheduleLock(!isStrictMode)
                }
                .padding(.top, DesignSystem.Spacing.md)

                Spacer(minLength: DesignSystem.Spacing.lg)

                Button {
                    saveSchedule()
                } label: {
                    Text("Save")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(
                            isValid
                                ? DesignSystem.Colors.textPrimary
                                : DesignSystem.Colors.textTertiary
                        )
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .disabled(!isValid)
                .accessibilityLabel("Save")

                if isEditing {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Text("Delete")
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.destructive)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.bottom, DesignSystem.Spacing.md)
            .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .navigationTitle("")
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
        }
        .sheet(isPresented: $showingTimeEditor) {
            timeEditorSheet
        }
        .sheet(isPresented: $showingDaysEditor) {
            daysEditorSheet
        }
        .sheet(isPresented: $showingBlocksEditor) {
            blocksEditorSheet
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        #if os(macOS)
        .sheet(isPresented: $showingMacAppPicker) {
            MacAppPickerSheet { app in
                macBlockedBundleIds.insert(app.bundleId)
            }
        }
        #endif
        #if os(iOS)
        .familyActivityPicker(
            isPresented: $showingAppPicker,
            selection: $familyActivitySelection
        )
        .onChange(of: familyActivitySelection) { _, newSelection in
            confirmedEmptyAppSelection = !hasTokens(in: newSelection)
            appSelectionData = hasTokens(in: newSelection) ? try? JSONEncoder().encode(newSelection) : nil
        }
        .screenTimeTokenIdentityCommitGate(
            selection: familyActivitySelection,
            pickerIsPresented: showingAppPicker,
            mode: .stageTitlesOnly,
            persistedThisContextEmpty: true,
            onTitles: { lastReadableTokenLabels = $0 }
        )
        #endif
        .confirmationDialog(
            "Delete Schedule",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            if let schedule = existingSchedule, scheduleManager.mayEndOrDelete(schedule) {
                Button("Delete", role: .destructive) {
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
            if let schedule = existingSchedule, !scheduleManager.mayEndOrDelete(schedule) {
                Text("\(schedule.name) is locked until \(schedule.endTime.formatted).")
            } else {
                Text("This will permanently delete this schedule.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private var selectedColor: Color {
        DesignSystem.Colors.brand
    }

    private var editorDaysSummary: ScheduleEditorCopyPlanner.DaysSummary {
        ScheduleEditorCopyPlanner.daysSummary(
            isEmpty: selectedDays.isEmpty,
            isWeekdays: selectedDays == Set(Weekday.weekdays),
            isWeekend: selectedDays == Set(Weekday.weekend),
            isEveryDay: selectedDays == Set(Weekday.allCases),
            customLabel: selectedDays.sorted { $0.rawValue < $1.rawValue }
                .map(\.shortName)
                .joined(separator: ", ")
        )
    }

    private var editorTimeDetail: String {
        ScheduleEditorCopyPlanner.timeDetail(
            startMinutes: TimeComponents.from(date: startTime).totalMinutes,
            endMinutes: TimeComponents.from(date: endTime).totalMinutes
        )
    }

    private var editorDaysDetail: String {
        ScheduleEditorCopyPlanner.daysDetail(editorDaysSummary)
    }

    private var editorBlocksDetail: String {
        #if os(iOS)
        let apps = localScreenTimeTargetCount
        #else
        let apps = macBlockedBundleIds.count
        #endif
        return ScheduleEditorCopyPlanner.blocksDetail(
            appCount: apps,
            siteCount: websiteDomains.count
        )
    }

    private var resolvedScheduleName: String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty { return trimmed }
        return ScheduleEditorCopyPlanner.automaticName(
            daysDetail: editorDaysDetail,
            timeDetail: editorTimeDetail
        )
    }

    private func editorRow(title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.md) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(DesignSystem.Colors.backgroundCard)
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(detail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)
            }
            .padding(.vertical, DesignSystem.Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(detail)")
    }

    private var timeEditorSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                Text("Time")
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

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

                Spacer()
            }
            .padding(DesignSystem.Spacing.lg)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingTimeEditor = false }
                }
            }
        }
    }

    private var daysEditorSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                Text("Days")
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                daysPicker
                Spacer()
            }
            .padding(DesignSystem.Spacing.lg)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingDaysEditor = false }
                }
            }
        }
    }

    private var blocksEditorSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    Text("Blocks")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    appBlockingSection
                    websiteBlockingSection
                }
                .padding(DesignSystem.Spacing.lg)
                .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingBlocksEditor = false }
                }
            }
        }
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
                .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)
                .padding(.horizontal, DesignSystem.Spacing.sm)
                .padding(.vertical, DesignSystem.Spacing.xs)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.full, selected: isSelected)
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
                .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)
                .frame(width: 40, height: 40)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.full, selected: isSelected)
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
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func applyScheduleLock(_ wantsLock: Bool) {
        switch HowStrictPlanner.applyingScheduleLock(
            wantsLock: wantsLock,
            isPremium: premiumManager.isPremium
        ) {
        case .requiresPlan:
            showingPaywall = true
        case .applied(let choice):
            isStrictMode = HowStrictPlanner.startIsStrict(choice)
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
                openAppPickerRequestingAuthIfNeeded()
                #elseif os(macOS)
                showingMacAppPicker = true
                #endif
            } label: {
                HStack {
                    appBlockingLeadingIcon

                    VStack(alignment: .leading, spacing: 2) {
                        Text(appBlockingButtonTitle)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        #if os(iOS)
                        Text(appBlockingButtonSubtitle)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(hasAppSelection ? selectedColor : DesignSystem.Colors.textTertiary)
                        #else
                        Text(appBlockingButtonSubtitle)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(macBlockedBundleIds.isEmpty ? DesignSystem.Colors.textTertiary : selectedColor)
                        #endif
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
            #elseif os(macOS)
            if !macBlockedBundleIds.isEmpty {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    ForEach(macBlockedBundleIds.sorted(), id: \.self) { bundleId in
                        HStack {
                            Text(macAppDisplayName(bundleId))
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                            Spacer()
                            Button("Remove") {
                                macBlockedBundleIds.remove(bundleId)
                            }
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                        }
                    }
                }
                .padding(DesignSystem.Spacing.md)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
            }
            #endif
        }
    }

    #if os(macOS)
    private func macAppDisplayName(_ bundleId: String) -> String {
        if let named = MacAppBlocker.shared.blockedApps.first(where: { $0.bundleId == bundleId }) {
            return named.name
        }
        return bundleId.split(separator: ".").last.map(String.init) ?? bundleId
    }
    #endif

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
                .padding(DesignSystem.Spacing.md)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.md)

                // Website list
                if !websiteDomains.isEmpty {
                    VStack(spacing: 1) {
                        ForEach(websiteDomains, id: \.self) { domain in
                            HStack(spacing: DesignSystem.Spacing.sm) {
                                WebsiteFavicon(domain: domain, size: 24, style: .standard)

                                Text(domain)
                                    .font(DesignSystem.Typography.body)
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                                Spacer()

                                Button {
                                    withAnimation {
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
                            }
                            .padding(DesignSystem.Spacing.md)
                            .background(DesignSystem.Colors.backgroundCard.opacity(0.78))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous))
                    .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
                }
            }
        }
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
        !selectedDays.isEmpty &&
        ScheduleWindowPlanner.isValid(
            startMinutes: TimeComponents.from(date: startTime).totalMinutes,
            endMinutes: TimeComponents.from(date: endTime).totalMinutes,
            hasDays: !selectedDays.isEmpty
        )
    }

    private func saveSchedule() {
        #if os(iOS)
        let tokenLabels = Array(Set(lastReadableTokenLabels + ScreenTimeTokenDisplayNameReader.labels(in: familyActivitySelection)))
        #else
        let tokenLabels: [String] = []
        #endif
        let persistedWebsiteDomains = BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities(
            existing: websiteDomains,
            tokenLabels: tokenLabels,
            macBundleIds: Array(macBlockedBundleIds)
        )
        let schedule = FocusSchedule(
            id: existingSchedule?.id ?? UUID(),
            name: resolvedScheduleName,
            startTime: TimeComponents.from(date: startTime),
            endTime: TimeComponents.from(date: endTime),
            days: selectedDays,
            isEnabled: existingSchedule?.isEnabled ?? true,
            isStrictMode: isStrictMode,
            focusModeId: nil,
            themeGradient: selectedGradient,
            appSelectionData: appSelectionData,
            websiteDomains: persistedWebsiteDomains,
            macBlockedBundleIds: MacAppEnforcementUnionPlanner.normalized(Array(macBlockedBundleIds))
        )

        if isEditing {
            scheduleManager.updateSchedule(schedule)
        } else {
            scheduleManager.addSchedule(schedule)
        }

        #if os(iOS)
        BlockEnforcementManager.shared.syncKnownIdentitiesFromScreenTimeSelection(
            familyActivitySelection,
            exceptScheduleID: schedule.id
        )
        #elseif os(macOS)
        let identityHosts = BlockerIdentityExpansionPlanner.domains(
            matchingMacBundleIds: macBlockedBundleIds
        )
        if !identityHosts.isEmpty {
            Task {
                for domain in identityHosts.sorted() {
                    _ = try? await WebsiteSyncManager.shared.addWebsite(domain)
                }
            }
        }
        #endif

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
