import SwiftUI
#if os(iOS)
import FamilyControls
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// View for managing recurring focus automations.
struct ScheduleListView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var scheduleManager = ScheduleManager.shared
    @StateObject private var scheduleSyncManager = ScheduleSyncManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var supabaseManager = SupabaseManager.shared
    #if os(iOS)
    @StateObject private var blockEnforcementManager = BlockEnforcementManager.shared
    @StateObject private var contentBlocker = SafariContentBlockerManager.shared
    #elseif os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    @StateObject private var networkManager = NetworkExtensionManager.shared
    #endif

    @State private var editingScheduleId: UUID?
    @State private var isAddingNew = false
    @State private var scheduleToDelete: FocusSchedule?
    @State private var showingSmartScheduling = false
    @State private var isRetryingScheduleSync = false
    @State private var recentlyAppliedScheduleTemplate: ScheduleStarterTemplate?
    @State private var recentlyAppliedScheduleId: UUID?
    @State private var scheduleProofReceiptCopiedAt: Date?

    private let initiallyShowingSmartScheduling: Bool

    init(initiallyShowingSmartScheduling: Bool = false) {
        self.initiallyShowingSmartScheduling = initiallyShowingSmartScheduling
    }

    private var editingSchedule: FocusSchedule? {
        guard let id = editingScheduleId else { return nil }
        return scheduleManager.schedules.first { $0.id == id }
    }

    /// Schedule management uses one ReFocus accent so templates do not turn the sheet into a color board.
    private var pageAccentColor: Color {
        DesignSystem.Colors.accent
    }

    var body: some View {
        ZStack {
            // Dark background
            DesignSystem.Colors.background
                .ignoresSafeArea()

            // Show either the list or the editor
            if isAddingNew {
                // New schedule editor
                NavigationStack {
                    ScheduleEditorView(
                        onSave: { isAddingNew = false },
                        onCancel: { isAddingNew = false }
                    )
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if let schedule = editingSchedule {
                // Edit schedule editor
                NavigationStack {
                    ScheduleEditorView(
                        schedule: schedule,
                        onSave: { editingScheduleId = nil },
                        onCancel: { editingScheduleId = nil }
                    )
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                // Schedule list
                scheduleListContent
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isAddingNew)
        .animation(.easeInOut(duration: 0.25), value: editingScheduleId)
        .onAppear {
            if initiallyShowingSmartScheduling {
                showingSmartScheduling = true
            }
            refreshSchedulePlatformStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
        .confirmationDialog(
            "Delete Schedule",
            isPresented: Binding(
                get: { scheduleToDelete != nil },
                set: { if !$0 { scheduleToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let schedule = scheduleToDelete {
                    withAnimation {
                        scheduleManager.deleteSchedule(id: schedule.id)
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the schedule \"\(scheduleToDelete?.name ?? "")\".")
        }
        .sheet(isPresented: $showingSmartScheduling) {
            SmartSchedulingView()
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen {
        case "smart-scheduling", "smart-schedule", "schedule-insights":
            showingSmartScheduling = true
        case "new-schedule", "add-schedule", "schedule-editor":
            editingScheduleId = nil
            isAddingNew = true
        default:
            break
        }
    }

    // MARK: - Schedule List Content

    private var scheduleListContent: some View {
        ZStack {
            // Branded atmosphere, not a per-schedule theme.
            LinearGradient(
                colors: [
                    DesignSystem.Colors.brand.opacity(0.03),
                    DesignSystem.Colors.info.opacity(0.01),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Schedules")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Run blocks automatically")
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
                    .accessibilityLabel("Create schedule")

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
                    .accessibilityLabel("Close schedules")
                }
                .padding()

                Divider()
                    .background(DesignSystem.Colors.border)

                scheduleList
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Spacer()

            Image(systemName: "calendar")
                .font(.system(size: 56, weight: .thin))
                .foregroundStyle(pageAccentColor)

            VStack(spacing: DesignSystem.Spacing.sm) {
                Text("No schedules yet")
                    .font(DesignSystem.Typography.title)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Pick a time and ReFocus blocks it automatically.")
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignSystem.Spacing.xl)
            }

            Button {
                isAddingNew = true
            } label: {
                Text("Add Schedule")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background {
                        Capsule()
                            .fill(pageAccentColor)
                    }
            }
            .buttonStyle(.plain)
            .padding(.top, DesignSystem.Spacing.md)

            Spacer()
        }
    }

    // MARK: - Schedule List

    private var scheduleList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                // Active schedule indicator
                if let active = scheduleManager.activeSchedule {
                    activeScheduleBanner(active)
                }

                scheduleAutomaticSetupCard

                automationOverviewCard

                scheduleSyncStatusCard

                scheduleTemplateAppliedHandoffCard

                scheduleProofTestReceiptCard

                scheduleStarterTemplatesSection

                if !scheduleManager.schedules.isEmpty {
                    Text("Your schedules")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                    VStack(spacing: DesignSystem.Spacing.sm) {
                        ForEach(scheduleManager.schedules) { schedule in
                            ScheduleAutomationRow(
                                schedule: schedule,
                                isActive: schedule.id == scheduleManager.activeSchedule?.id,
                                onToggle: {
                                    withAnimation(DesignSystem.Animation.quick) {
                                        scheduleManager.toggleSchedule(id: schedule.id)
                                    }
                                },
                                onEdit: {
                                    withAnimation {
                                        editingScheduleId = schedule.id
                                    }
                                },
                                onCopy: {
                                    scheduleManager.duplicateSchedule(id: schedule.id)
                                },
                                onTest: {
                                    runScheduleProofTest(schedule)
                                },
                                onDelete: {
                                    scheduleToDelete = schedule
                                }
                            )
                        }
                    }
                }
            }
            .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.vertical, DesignSystem.Spacing.lg)
        }
    }

    @ViewBuilder
    private var scheduleAutomaticSetupCard: some View {
        if let refusal = scheduleManager.lastScheduleActivationRefusal {
            Button(action: openLastScheduleActivationSetup) {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: scheduleActivationRefusalIcon(refusal))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.warning)
                        .frame(width: 30, height: 30)
                        .background {
                            Circle().fill(DesignSystem.Colors.warning.opacity(0.12))
                        }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(refusal.title)
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(refusal.detail)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .layoutPriority(1)

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Text("Fix")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .padding(.horizontal, 13)
                        .frame(minHeight: 30)
                        .background {
                            Capsule(style: .continuous)
                                .fill(DesignSystem.Colors.accent)
                        }
                }
                .padding(.horizontal, DesignSystem.Spacing.md)
                .padding(.vertical, DesignSystem.Spacing.sm)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.9))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .strokeBorder(DesignSystem.Colors.warning.opacity(0.28), lineWidth: 1)
                }
                .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(refusal.title). \(refusal.detail). Fix.")
        }
    }

    private var scheduleStarterTemplatesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Suggested")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                ForEach(ScheduleStarterTemplate.starterTemplates) { template in
                    scheduleTemplateCard(template)
                }
            }
        }
    }

    private func scheduleTemplateCard(_ template: ScheduleStarterTemplate) -> some View {
        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                applyScheduleTemplate(template)
            }
        } label: {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                scheduleTemplateTargetIconPreview(template)

                VStack(alignment: .leading, spacing: 4) {
                    Text(template.title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.86)

                    Text("\(template.timeRangeLabel) · \(template.daysLabel) · \(template.websiteDomains.count) sites")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text("Add")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.brand)
                    }
                    .fixedSize()
            }
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Create schedule from \(template.title)")
    }

    @ViewBuilder
    private func scheduleTemplateTargetIconPreview(_ template: ScheduleStarterTemplate) -> some View {
        if template.websiteDomains.isEmpty {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .fill(DesignSystem.Colors.backgroundSubtle)

                Image(systemName: template.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .frame(width: 52, height: 42)
        } else {
            HStack(spacing: 4) {
                WebsiteFavicon(
                    domain: template.websiteDomains[0],
                    size: 30,
                    style: .bare
                )

                if template.websiteDomains.count > 1 {
                    Text("+\(template.websiteDomains.count - 1)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .padding(.horizontal, 5)
                        .frame(minHeight: 18)
                        .background {
                            Capsule(style: .continuous)
                                .fill(DesignSystem.Colors.backgroundSubtle)
                        }
                }
            }
            .frame(width: 58, height: 42, alignment: .leading)
            .accessibilityLabel("\(template.websiteDomains.count) saved sites")
        }
    }

    private var automationOverviewTitle: String {
        if let active = scheduleManager.activeSchedule {
            return active.name
        }

        return scheduleManager.schedules.isEmpty ? "No schedule yet" : "Set for later"
    }

    private var automationOverviewDetail: String {
        if let active = scheduleManager.activeSchedule {
            return active.timeRangeDescription
        }

        if scheduleManager.schedules.isEmpty {
            return "Pick one below or add your own."
        }

        let enabledCount = scheduleManager.schedules.filter { $0.isEnabled }.count
        return "\(enabledCount) \(enabledCount == 1 ? "schedule" : "schedules") set"
    }

    @ViewBuilder
    private var scheduleTemplateAppliedHandoffCard: some View {
        if let template = recentlyAppliedScheduleTemplate,
           let schedule = scheduleManager.schedules.first(where: { schedule in schedule.id == recentlyAppliedScheduleId }) {
            let scheduleColor = DesignSystem.Colors.info

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(scheduleColor.opacity(0.16))

                        Image(systemName: "shield")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(scheduleColor)
                    }
                    .frame(width: 48, height: 48)

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Schedule added")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(scheduleColor)

                        Text(schedule.name)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Text("\(template.daysLabel) · \(template.timeRangeLabel) · \(schedule.websiteDomains.count) saved sites")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(alignment: .leading, spacing: 7) {
                    Text("Ready check")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    ForEach(scheduleActivationChecklist(for: schedule)) { item in
                        scheduleChecklistRow(item)
                    }
                }
                .padding(.top, 2)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: DesignSystem.Spacing.sm) {
                        scheduleHandoffButtons(scheduleColor: scheduleColor)
                    }

                    VStack(spacing: DesignSystem.Spacing.sm) {
                        scheduleHandoffButtons(scheduleColor: scheduleColor)
                    }
                }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(scheduleColor.opacity(0.38), lineWidth: 1)
            }
        }
    }

    @ViewBuilder
    private var scheduleProofTestReceiptCard: some View {
        if let receipt = scheduleManager.lastScheduleProofTestReceipt {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.success.opacity(0.16))

                        Image(systemName: receipt.status == "Test completed" ? "checkmark.seal.fill" : "exclamationmark.shield.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(receipt.status == "Test completed" ? DesignSystem.Colors.success : DesignSystem.Colors.warning)
                    }
                    .frame(width: 48, height: 48)

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Latest schedule test")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.info)

                        Text(receipt.status)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text(receipt.scheduleName.isEmpty ? "Untitled schedule" : receipt.scheduleName)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                LazyVGrid(
                    columns: [
                        GridItem(.adaptive(minimum: 118), spacing: DesignSystem.Spacing.sm)
                    ],
                    spacing: DesignSystem.Spacing.sm
                ) {
                    scheduleProofMetric("Duration", formatReceiptDuration(receipt.duration))
                    scheduleProofMetric("Local picks", "\(receipt.localTargetCount)")
                    scheduleProofMetric("Synced sites", "\(receipt.websiteTargetCount)")
                    scheduleProofMetric("Check ID", String(receipt.id.uuidString.prefix(8)).uppercased())
                }

                VStack(alignment: .leading, spacing: 7) {
                    scheduleProofReceiptRow(
                        icon: "calendar",
                        title: "Check window",
                        detail: "\(formatReceiptTimestamp(receipt.startedAt)) -> \(formatReceiptTimestamp(receipt.endedAt))",
                        color: DesignSystem.Colors.accent
                    )

                    scheduleProofReceiptRow(
                        icon: "exclamationmark.shield.fill",
                        title: "Test on Mac and iPhone",
                        detail: "Before ReFocus calls blocking complete, test this schedule on a signed Mac and iPhone.",
                        color: DesignSystem.Colors.warning
                    )
                }

                scheduleProofHistorySection

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: DesignSystem.Spacing.sm) {
                        scheduleProofReceiptActions
                    }

                    VStack(spacing: DesignSystem.Spacing.sm) {
                        scheduleProofReceiptActions
                    }
                }

                if let scheduleProofReceiptCopiedAt {
                    Text("Summary copied \(RelativeDateTimeFormatter().localizedString(for: scheduleProofReceiptCopiedAt, relativeTo: Date()))")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.success)
                }
            }
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.success.opacity(0.34), lineWidth: 1)
            }
            .accessibilityLabel("Schedule check. \(receipt.status). Test on Mac and iPhone.")
        }
    }

    @ViewBuilder
    private var scheduleProofHistorySection: some View {
        if !scheduleManager.scheduleProofTestReceipts.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                        Text("Recent tests")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Spacer(minLength: DesignSystem.Spacing.sm)

                    Text("\(scheduleManager.scheduleProofTestReceipts.count) saved")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.accent)
                }

                ForEach(Array(scheduleManager.scheduleProofTestReceipts.prefix(4))) { receipt in
                    scheduleProofHistoryRow(receipt)
                }
            }
            .padding(.top, 2)
        }
    }

    private func scheduleProofHistoryRow(_ receipt: ScheduleProofTestReceipt) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: receipt.status == "Test completed" ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(receipt.status == "Test completed" ? DesignSystem.Colors.success : DesignSystem.Colors.warning)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(receipt.scheduleName.isEmpty ? "Untitled schedule" : receipt.scheduleName)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(receipt.status)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(receipt.status == "Test completed" ? DesignSystem.Colors.success : DesignSystem.Colors.warning)
                        .lineLimit(1)
                }

                Text("\(formatReceiptTimestamp(receipt.endedAt)) · \(formatReceiptDuration(receipt.duration)) · \(receipt.localTargetCount) local, \(receipt.websiteTargetCount) synced")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
    }

    @ViewBuilder
    private var scheduleProofReceiptActions: some View {
        Button {
            copyScheduleProofReceipt()
        } label: {
            scheduleProofActionLabel("Copy summary", systemImage: "doc.on.clipboard")
        }
        .buttonStyle(.plain)

        ShareLink(item: scheduleProofReceiptText) {
            scheduleProofActionLabel("Share summary", systemImage: "square.and.arrow.up")
        }

        Button {
            openScheduleDiagnostics()
        } label: {
            scheduleProofActionLabel("Help", systemImage: "questionmark.circle", color: DesignSystem.Colors.warning)
        }
        .buttonStyle(.plain)
    }

    private func scheduleProofMetric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            Text(value)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
    }

    private func scheduleProofReceiptRow(icon: String, title: String, detail: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func scheduleProofActionLabel(_ title: String, systemImage: String, color: Color = DesignSystem.Colors.accent) -> some View {
        Label(title, systemImage: systemImage)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background {
                Capsule()
                    .fill(color.opacity(0.12))
            }
    }

    @ViewBuilder
    private func scheduleHandoffButtons(scheduleColor: Color) -> some View {
        Button {
            startAppliedScheduleNow()
        } label: {
            Label(schedulePrimaryActionTitle(for: recentlyAppliedSchedule), systemImage: schedulePrimaryActionIcon(for: recentlyAppliedSchedule))
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.background)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity)
                .background {
                    Capsule()
                        .fill(schedulePrimaryActionColor(for: recentlyAppliedSchedule, fallback: scheduleColor))
                }
        }
        .buttonStyle(.plain)

        Button {
            editAppliedScheduleTemplate()
        } label: {
            Label("Edit Schedule", systemImage: "slider.horizontal.3")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(scheduleColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity)
                .background {
                    Capsule()
                        .fill(scheduleColor.opacity(0.12))
                }
        }
        .buttonStyle(.plain)

        if let schedule = recentlyAppliedSchedule, canRunScheduleNow(schedule) {
            Button {
                runScheduleProofTest(schedule)
            } label: {
                Label("Run 60s Test", systemImage: "waveform.path.ecg.rectangle")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(scheduleColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity)
                    .background {
                        Capsule()
                            .fill(scheduleColor.opacity(0.12))
                    }
            }
            .buttonStyle(.plain)
        }

        Button {
            openScheduleDiagnostics()
        } label: {
            Label("Help", systemImage: "questionmark.circle")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity)
                .background {
                    Capsule()
                        .fill(DesignSystem.Colors.backgroundSubtle)
                }
        }
        .buttonStyle(.plain)
    }

    private func scheduleChecklistRow(_ item: ScheduleActivationChecklistItem) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: item.icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(item.color)
                .frame(width: 24, height: 24)
                .background {
                    Circle()
                        .fill(item.color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(item.title)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(item.status)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(item.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background {
                            Capsule()
                                .fill(item.color.opacity(0.12))
                        }

                    Spacer(minLength: DesignSystem.Spacing.xs)
                }

                Text(item.detail)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
    }

    private var automationOverviewCard: some View {
        return HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .fill(DesignSystem.Colors.backgroundSubtle)

                Image(systemName: scheduleManager.activeSchedule == nil ? "calendar" : "shield")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 5) {
                Text(automationOverviewTitle)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(automationOverviewDetail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            if scheduleManager.activeSchedule == nil && scheduleManager.schedules.isEmpty {
                Button {
                    isAddingNew = true
                } label: {
                    Text("Add")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.background)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.accent)
                        }
                }
                .buttonStyle(.plain)
            } else {
                Text(scheduleManager.activeSchedule == nil ? "Off" : "On")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(scheduleManager.activeSchedule == nil ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background {
                        Capsule()
                            .fill(scheduleManager.activeSchedule == nil ? DesignSystem.Colors.backgroundSubtle : DesignSystem.Colors.accent.opacity(0.12))
                    }
                }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    @ViewBuilder
    private var scheduleSyncStatusCard: some View {
        if scheduleSyncManager.hasScheduleSyncFailure || scheduleSyncManager.hasPendingScheduleSync {
            let isFailure = scheduleSyncManager.hasScheduleSyncFailure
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
                    Text(isFailure ? "Schedule needs retry" : "Saving schedules")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(isFailure
                         ? "\(scheduleSyncManager.scheduleSyncIssueSummary) has not reached every device."
                         : "\(scheduleSyncManager.scheduleSyncIssueSummary) is updating across Mac and iPhone.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                if isFailure {
                    Button {
                        retryScheduleSync()
                    } label: {
                        Label(isRetryingScheduleSync ? "Retrying" : "Retry", systemImage: "arrow.clockwise")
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
                    .disabled(isRetryingScheduleSync)
                    .accessibilityLabel("Retry schedule sync")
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

    private func retryScheduleSync() {
        guard !isRetryingScheduleSync else { return }
        isRetryingScheduleSync = true

        Task { @MainActor in
            defer { isRetryingScheduleSync = false }

            do {
                _ = try? await SyncCoordinator.shared.bootstrapDeviceSync()
                try await scheduleSyncManager.retryPendingScheduleMutations()
            } catch {
                Log.Sync.error("Failed to retry schedule sync", error: error)
            }
        }
    }

    private func scheduleActivationChecklist(for schedule: FocusSchedule) -> [ScheduleActivationChecklistItem] {
        [
            ScheduleActivationChecklistItem(
                id: "schedule-saved",
                title: "Schedule saved",
                status: schedule.isEnabled ? "Set" : "Paused",
                detail: schedule.isEnabled
                    ? "\(schedule.daysDescription) at \(schedule.timeRangeDescription)"
                    : "Turn on this automation before it protects recurring sessions.",
                icon: schedule.isEnabled ? "checkmark.circle.fill" : "pause.circle.fill",
                color: schedule.isEnabled ? DesignSystem.Colors.success : DesignSystem.Colors.warning
            ),
            scheduleWebsitePolicyItem(for: schedule),
            scheduleSyncReadinessItem(for: schedule),
            schedulePairedDeviceReadinessItem,
            schedulePlatformReadinessItem(for: schedule)
        ]
    }

    private func scheduleWebsitePolicyItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem {
        let scheduleDomains = Set(schedule.websiteDomains.map(BlockedWebsite.normalizeDomain))
        let savedDomains = websiteSyncManager.domains
        let missingDomains = scheduleDomains.subtracting(savedDomains)
        let allDomainsSaved = !scheduleDomains.isEmpty && missingDomains.isEmpty

        if allDomainsSaved {
            return ScheduleActivationChecklistItem(
                id: "website-policy",
                title: "Saved sites",
                status: "Saved",
                detail: "\(scheduleDomains.count) schedule \(scheduleDomains.count == 1 ? "site is" : "sites are") saved.",
                icon: "network",
                color: DesignSystem.Colors.success
            )
        }

        if scheduleDomains.isEmpty {
            return ScheduleActivationChecklistItem(
                id: "website-policy",
                title: "Saved sites",
                status: "Needed",
                detail: "Add saved sites or apps before this schedule starts.",
                icon: "plus.circle.fill",
                color: DesignSystem.Colors.warning
            )
        }

        return ScheduleActivationChecklistItem(
            id: "website-policy",
            title: "Saved sites",
            status: "Review",
            detail: "\(missingDomains.count) schedule \(missingDomains.count == 1 ? "site is" : "sites are") not saved yet.",
            icon: "exclamationmark.triangle.fill",
            color: DesignSystem.Colors.warning
        )
    }

    private func scheduleSyncReadinessItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem {
        if !premiumManager.isPremium || !supabaseManager.isAuthenticated {
            return ScheduleActivationChecklistItem(
                id: "schedule-sync",
                title: "Schedules",
                status: "Local",
                detail: "See yearly plan and sign in to use schedules on Mac and iPhone.",
                icon: "icloud.slash.fill",
                color: DesignSystem.Colors.warning
            )
        }

        if scheduleSyncManager.failedScheduleSyncIds.contains(schedule.id) || scheduleSyncManager.hasScheduleSyncFailure {
            return ScheduleActivationChecklistItem(
                id: "schedule-sync",
                title: "Schedules",
                status: "Retry",
                detail: "Save schedules again for Mac and iPhone.",
                icon: "exclamationmark.icloud.fill",
                color: DesignSystem.Colors.warning
            )
        }

        if scheduleSyncManager.pendingScheduleSyncIds.contains(schedule.id) || scheduleSyncManager.hasPendingScheduleSync {
            return ScheduleActivationChecklistItem(
                id: "schedule-sync",
                title: "Schedules",
                status: "Saving",
                detail: "Saving schedules on Mac and iPhone.",
                icon: "icloud.and.arrow.up",
                color: pageAccentColor
            )
        }

        if scheduleSyncManager.isConnected || scheduleSyncManager.lastSyncedAt != nil {
            return ScheduleActivationChecklistItem(
                id: "schedule-sync",
                title: "Schedules",
                status: "Saved",
                detail: "Schedules are saved on this account.",
                icon: "checkmark.icloud.fill",
                color: DesignSystem.Colors.success
            )
        }

        return ScheduleActivationChecklistItem(
            id: "schedule-sync",
            title: "Schedules",
            status: "Verify",
            detail: "Open Settings to refresh schedules.",
            icon: "questionmark.circle.fill",
            color: DesignSystem.Colors.warning
        )
    }

    private var schedulePairedDeviceReadinessItem: ScheduleActivationChecklistItem {
        if !premiumManager.isPremium || !supabaseManager.isAuthenticated {
            return ScheduleActivationChecklistItem(
                id: "paired-device",
                title: schedulePairedDeviceTitle,
                status: "Local",
                detail: "Sign in once for schedules on Mac and iPhone.",
                icon: "iphone.slash",
                color: DesignSystem.Colors.warning
            )
        }

        if deviceRegistry.hasRecentWebsitePolicyMatch {
            return ScheduleActivationChecklistItem(
                id: "paired-device",
                title: schedulePairedDeviceTitle,
                status: "Saved",
                detail: "Saved sites on \(schedulePairedDeviceTitle).",
                icon: ReFocusIconography.Website.macPolicy,
                color: DesignSystem.Colors.success
            )
        }

        if deviceRegistry.hasRecentWebsitePolicyMismatch {
            return ScheduleActivationChecklistItem(
                id: "paired-device",
                title: schedulePairedDeviceTitle,
                status: "Update",
                detail: "Open ReFocus on \(schedulePairedDeviceTitle) to update saved sites.",
                icon: "exclamationmark.circle",
                color: DesignSystem.Colors.warning
            )
        }

        if deviceRegistry.hasRecentlySeenOtherDevice {
            return ScheduleActivationChecklistItem(
                id: "paired-device",
                title: schedulePairedDeviceTitle,
                status: "Check",
                detail: "Open ReFocus on \(schedulePairedDeviceTitle).",
                icon: "questionmark.circle",
                color: DesignSystem.Colors.warning
            )
        }

        if deviceRegistry.hasOtherDevices {
            return ScheduleActivationChecklistItem(
                id: "paired-device",
                title: schedulePairedDeviceTitle,
                status: "Stale",
                detail: "Open ReFocus on \(schedulePairedDeviceTitle) to refresh saved sites.",
                icon: "clock.badge.exclamationmark.fill",
                color: DesignSystem.Colors.warning
            )
        }

        return ScheduleActivationChecklistItem(
            id: "paired-device",
            title: "Mac and iPhone",
            status: "Open",
            detail: "Open ReFocus on Mac and iPhone.",
            icon: ReFocusIconography.Website.macPolicy,
            color: DesignSystem.Colors.warning
        )
    }

    private var schedulePairedDeviceTitle: String {
        #if os(iOS)
        return "Mac"
        #elseif os(macOS)
        return "iPhone"
        #else
        return "Mac and iPhone"
        #endif
    }

    private func schedulePlatformReadinessItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem {
        #if os(iOS)
        let hasLocalTargets = scheduleHasLocalScreenTimeTargets(schedule)
        let hasWebsiteTargets = scheduleHasWebsiteTargets(schedule)
        let needsScreenTime = scheduleNeedsScreenTimeSetup(schedule)
        let needsSafari = scheduleNeedsSafariSetup(schedule)
        let isReady = !needsScreenTime && !needsSafari && (hasLocalTargets || hasWebsiteTargets)

        if !hasLocalTargets && !hasWebsiteTargets {
            return ScheduleActivationChecklistItem(
                id: "platform-readiness",
                title: "Blocking setup",
                status: "Add blocks",
                detail: "Choose apps or websites before this schedule can protect much.",
                icon: "plus.circle",
                color: DesignSystem.Colors.warning
            )
        }

        let title: String
        let detail: String
        if hasLocalTargets && hasWebsiteTargets {
            title = "Screen Time + Safari"
            detail = isReady
                ? "Screen Time and Safari are prepared for this schedule."
                : "Authorize Screen Time and turn on Safari before this schedule can block everything."
        } else if hasLocalTargets {
            title = "Screen Time"
            detail = isReady
                ? "Screen Time is prepared for this schedule."
                : "Authorize Screen Time before this schedule can block apps."
        } else {
            title = "Safari"
            detail = isReady
                ? "Safari is prepared for these saved sites."
                : "Turn on Safari before this schedule can block saved sites."
        }

        return ScheduleActivationChecklistItem(
            id: "platform-readiness",
            title: title,
            status: isReady ? "Ready" : "Set up",
            detail: detail,
            icon: isReady ? "checkmark.circle" : "exclamationmark.circle",
            color: isReady ? DesignSystem.Colors.success : DesignSystem.Colors.warning
        )
        #elseif os(macOS)
        let hasWebsiteTargets = scheduleHasWebsiteTargets(schedule)
        let isReady = hasWebsiteTargets && networkManager.isEnabled
        if !hasWebsiteTargets {
            return ScheduleActivationChecklistItem(
                id: "platform-readiness",
                title: "Mac",
                status: "Add sites",
                detail: "Add saved sites before this schedule can block websites on Mac.",
                icon: "plus.circle",
                color: DesignSystem.Colors.warning
            )
        }

        return ScheduleActivationChecklistItem(
            id: "platform-readiness",
            title: "Mac",
            status: isReady ? "Ready" : "Set up",
            detail: isReady
                ? "Mac is prepared for these saved sites."
                : "Turn on Mac to block saved sites.",
            icon: isReady ? "checkmark.circle" : "exclamationmark.circle",
            color: isReady ? DesignSystem.Colors.success : DesignSystem.Colors.warning
        )
        #else
        return ScheduleActivationChecklistItem(
            id: "platform-readiness",
            title: "Platform blocking",
            status: "Unsupported",
            detail: "Schedule blocking readiness is only available on iOS and macOS.",
            icon: "xmark.circle",
            color: DesignSystem.Colors.warning
        )
        #endif
    }

    private func applyScheduleTemplate(_ template: ScheduleStarterTemplate) {
        if let existingSchedule = scheduleManager.schedules.first(where: { $0.name == template.title }) {
            recentlyAppliedScheduleTemplate = template
            recentlyAppliedScheduleId = existingSchedule.id
            return
        }

        let schedule = template.makeSchedule()
        scheduleManager.addSchedule(schedule)
        recentlyAppliedScheduleTemplate = template
        recentlyAppliedScheduleId = schedule.id
    }

    private func startAppliedScheduleNow() {
        guard let schedule = scheduleManager.schedules.first(where: { schedule in schedule.id == recentlyAppliedScheduleId }) else { return }
        guard canRunScheduleNow(schedule) else {
            openSchedulePlatformSetup(for: schedule)
            return
        }
        scheduleManager.startScheduleNow(schedule)
    }

    private func editAppliedScheduleTemplate() {
        guard let scheduleId = recentlyAppliedScheduleId else { return }
        editingScheduleId = scheduleId
    }

    private func runScheduleProofTest() {
        guard let schedule = scheduleManager.schedules.first(where: { schedule in schedule.id == recentlyAppliedScheduleId }) else { return }
        runScheduleProofTest(schedule)
    }

    private func runScheduleProofTest(_ schedule: FocusSchedule) {
        guard canRunScheduleNow(schedule) else {
            openSchedulePlatformSetup(for: schedule)
            return
        }
        scheduleManager.startScheduleProofTest(schedule)
    }

    private var recentlyAppliedSchedule: FocusSchedule? {
        guard let recentlyAppliedScheduleId else { return nil }
        return scheduleManager.schedules.first { $0.id == recentlyAppliedScheduleId }
    }

    private func canRunScheduleNow(_ schedule: FocusSchedule?) -> Bool {
        guard let schedule else { return false }
        return scheduleHasBlockingTargets(schedule) && !scheduleHasPlatformSetupIssue(schedule)
    }

    private func schedulePrimaryActionTitle(for schedule: FocusSchedule?) -> String {
        guard let schedule else { return "Start Now" }
        #if os(iOS)
        if scheduleNeedsScreenTimeSetup(schedule) { return "Turn on Screen Time" }
        if scheduleNeedsSafariSetup(schedule) { return "Turn on Safari" }
        #elseif os(macOS)
        if scheduleNeedsMacWebsiteSetup(schedule) { return "Turn on Mac" }
        #endif
        if !scheduleHasBlockingTargets(schedule) { return "Edit Schedule" }
        return "Start Now"
    }

    private func schedulePrimaryActionIcon(for schedule: FocusSchedule?) -> String {
        guard let schedule else { return ReFocusIconography.Tab.focus }
        #if os(iOS)
        if scheduleNeedsScreenTimeSetup(schedule) { return "shield" }
        if scheduleNeedsSafariSetup(schedule) { return ReFocusIconography.Website.safari }
        #elseif os(macOS)
        if scheduleNeedsMacWebsiteSetup(schedule) { return ReFocusIconography.Website.networkSetup }
        #endif
        if !scheduleHasBlockingTargets(schedule) { return "slider.horizontal.3" }
        return ReFocusIconography.Tab.focus
    }

    private func schedulePrimaryActionColor(for schedule: FocusSchedule?, fallback: Color) -> Color {
        guard let schedule else { return fallback }
        if scheduleHasPlatformSetupIssue(schedule) || !scheduleHasBlockingTargets(schedule) {
            return DesignSystem.Colors.warning
        }
        return fallback
    }

    private func scheduleHasBlockingTargets(_ schedule: FocusSchedule) -> Bool {
        scheduleHasWebsiteTargets(schedule) || scheduleHasLocalScreenTimeTargets(schedule)
    }

    private func scheduleHasWebsiteTargets(_ schedule: FocusSchedule) -> Bool {
        !schedule.websiteDomains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty }.isEmpty
    }

    private func scheduleHasLocalScreenTimeTargets(_ schedule: FocusSchedule) -> Bool {
        #if os(iOS)
        guard let selection = schedule.appSelection else { return false }
        return !selection.applicationTokens.isEmpty ||
            !selection.categoryTokens.isEmpty ||
            !selection.webDomainTokens.isEmpty
        #else
        return schedule.blockedAppsCount + schedule.blockedCategoriesCount > 0
        #endif
    }

    private func scheduleHasPlatformSetupIssue(_ schedule: FocusSchedule) -> Bool {
        #if os(iOS)
        return scheduleNeedsScreenTimeSetup(schedule) || scheduleNeedsSafariSetup(schedule)
        #elseif os(macOS)
        return scheduleNeedsMacWebsiteSetup(schedule)
        #else
        return false
        #endif
    }

    private func scheduleNeedsScreenTimeSetup(_ schedule: FocusSchedule) -> Bool {
        #if os(iOS)
        return scheduleHasLocalScreenTimeTargets(schedule) && !blockEnforcementManager.isScreenTimeAuthorized
        #else
        return false
        #endif
    }

    private func scheduleNeedsSafariSetup(_ schedule: FocusSchedule) -> Bool {
        #if os(iOS)
        return scheduleHasWebsiteTargets(schedule) && !contentBlocker.isEnabled
        #else
        return false
        #endif
    }

    private func scheduleNeedsMacWebsiteSetup(_ schedule: FocusSchedule) -> Bool {
        #if os(macOS)
        return scheduleHasWebsiteTargets(schedule) && !networkManager.isEnabled
        #else
        return false
        #endif
    }

    private func openSchedulePlatformSetup(for schedule: FocusSchedule) {
        #if os(iOS)
        if scheduleNeedsScreenTimeSetup(schedule) {
            Task { @MainActor in
                do {
                    try await blockEnforcementManager.requestScreenTimeAuthorization()
                } catch {
                    openSystemSettings()
                }
            }
            return
        }

        if scheduleNeedsSafariSetup(schedule) {
            openSystemSettings()
            return
        }
        #elseif os(macOS)
        if scheduleNeedsMacWebsiteSetup(schedule) {
            openScheduleDiagnostics()
            return
        }
        #endif

        openScheduleDiagnostics()
    }

    private func scheduleActivationRefusalIcon(_ refusal: ScheduleActivationRefusal) -> String {
        switch refusal {
        case .noProtectionTargets:
            return "plus.circle"
        case .screenTimeAuthorizationMissing:
            return "shield"
        case .safariWebsiteBlockingOff:
            return ReFocusIconography.Website.safari
        case .macWebsiteBlockingUnavailable:
            return ReFocusIconography.Website.diagnostics
        case .macWebsiteBlockingOff:
            return ReFocusIconography.Website.networkSetup
        }
    }

    private func openLastScheduleActivationSetup() {
        guard let refusal = scheduleManager.lastScheduleActivationRefusal else { return }

        switch refusal {
        case .noProtectionTargets:
            isAddingNew = true
        case .screenTimeAuthorizationMissing:
            #if os(iOS)
            Task { @MainActor in
                do {
                    try await blockEnforcementManager.requestScreenTimeAuthorization()
                } catch {
                    openSystemSettings()
                }
            }
            #else
            openScheduleDiagnostics()
            #endif
        case .safariWebsiteBlockingOff:
            openSystemSettings()
        case .macWebsiteBlockingUnavailable, .macWebsiteBlockingOff:
            openScheduleDiagnostics()
        }
    }

    private func refreshSchedulePlatformStatus() {
        #if os(iOS)
        blockEnforcementManager.checkScreenTimeAuthorization()
        contentBlocker.checkBlockerStatus()
        #elseif os(macOS)
        macAppBlocker.checkAccessibilityPermission()
        Task { await networkManager.loadFilterConfiguration() }
        #endif
    }

    private func openSystemSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #elseif os(macOS)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
            NSWorkspace.shared.open(url)
        }
        #endif
    }

    private var scheduleProofReceiptText: String {
        guard let receipt = scheduleManager.lastScheduleProofTestReceipt else {
            return "ReFocus Schedule Check\nNo schedule check yet."
        }

        return [
            "ReFocus Schedule Check",
            "Check ID: \(String(receipt.id.uuidString.prefix(8)).uppercased())",
            "Status: \(receipt.status)",
            "Schedule: \(receipt.scheduleName.isEmpty ? "Untitled schedule" : receipt.scheduleName)",
            "Duration: \(formatReceiptDuration(receipt.duration))",
            "Check window: \(formatReceiptTimestamp(receipt.startedAt)) -> \(formatReceiptTimestamp(receipt.endedAt))",
            "Local picks: \(receipt.localTargetCount)",
            "Synced sites: \(receipt.websiteTargetCount)",
            "Mac and iPhone test: still needed",
            "Test on a signed Mac and iPhone before claiming live Screen Time, Safari, or Network Filter blocking."
        ].joined(separator: "\n")
    }

    private func copyScheduleProofReceipt() {
        copyToPasteboard(scheduleProofReceiptText)
        scheduleProofReceiptCopiedAt = Date()
    }

    private func copyToPasteboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }

    private func formatReceiptDuration(_ duration: TimeInterval) -> String {
        let seconds = max(0, Int(duration.rounded()))
        if seconds < 60 {
            return "\(seconds)s"
        }

        return "\(seconds / 60)m \(seconds % 60)s"
    }

    private func formatReceiptTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func openScheduleDiagnostics() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "settings",
                ReFocusDeepLinkKey.screen: "protection-diagnostics"
            ]
        )
    }

    private func activeScheduleBanner(_ schedule: FocusSchedule) -> some View {
        let scheduleColor = DesignSystem.Colors.brand

        return HStack(spacing: DesignSystem.Spacing.sm) {
            Circle()
                .fill(DesignSystem.Colors.success)
                .frame(width: 8, height: 8)

            Text(scheduleManager.activeScheduleIsProofTest ? "Test Active" : "Active Now")
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(scheduleColor)

            Spacer()

            if let remaining = scheduleManager.remainingTimeInSchedule {
                Text(formatRemaining(remaining))
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background {
            Capsule()
                .fill(scheduleColor.opacity(0.15))
        }
    }

    private func formatRemaining(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m left"
        } else {
            return "\(minutes)m left"
        }
    }
}

// MARK: - Schedule Automation Row

struct ScheduleAutomationRow: View {
    let schedule: FocusSchedule
    let isActive: Bool
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onCopy: () -> Void
    let onTest: () -> Void
    let onDelete: () -> Void

    private var scheduleColor: Color {
        DesignSystem.Colors.brand
    }

    private var durationDescription: String {
        let minutes = schedule.endTime.totalMinutes - schedule.startTime.totalMinutes
        let hours = minutes / 60
        let remaining = minutes % 60

        if hours > 0 && remaining > 0 {
            return "\(hours)h \(remaining)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }

    private var protectionSummary: String {
        let localCount = schedule.blockedAppsCount + schedule.blockedCategoriesCount
        let websiteCount = schedule.websiteDomains.count

        switch (localCount, websiteCount) {
        case (0, 0):
            return "No blocklist yet"
        case (let local, 0):
            return "\(local) local picks"
        case (0, let websites):
            return "\(websites) synced sites"
        case (let local, let websites):
            return "\(local) local picks · \(websites) synced sites"
        }
    }

    private var hasTargetIcons: Bool {
        #if os(iOS)
        if scheduleHasScreenTimeTargets { return true }
        #endif

        return !schedule.websiteDomains.isEmpty
    }

    #if os(iOS)
    private var scheduleHasScreenTimeTargets: Bool {
        guard let selection = schedule.appSelection else { return false }
        return !selection.applicationTokens.isEmpty ||
            !selection.categoryTokens.isEmpty ||
            !selection.webDomainTokens.isEmpty
    }
    #endif

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            Button {
                onToggle()
            } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
                    scheduleRowLeadingIcon

                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: DesignSystem.Spacing.xs) {
                            Text(schedule.name.isEmpty ? "Untitled schedule" : schedule.name)
                                .font(DesignSystem.Typography.bodyMedium)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            if isActive {
                                statusPill("Live", color: DesignSystem.Colors.positive, icon: "bolt.fill")
                            }

                            if schedule.isStrictMode {
                                statusPill("Strict", color: DesignSystem.Colors.caution, icon: "lock.fill")
                            }
                        }

                        Text("\(schedule.timeRangeDescription) · \(schedule.daysDescription) · \(durationDescription) · \(protectionSummary)")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: schedule.isEnabled ? "checkmark.circle.fill" : "pause.circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(schedule.isEnabled ? DesignSystem.Colors.positive : DesignSystem.Colors.textTertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            .accessibilityLabel("\(schedule.isEnabled ? "Disable" : "Enable") \(schedule.name.isEmpty ? "schedule" : schedule.name)")

            HStack(spacing: DesignSystem.Spacing.xs) {
                Button {
                    onToggle()
                } label: {
                    Label(schedule.isEnabled ? "Enabled" : "Paused", systemImage: schedule.isEnabled ? "checkmark" : "pause")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(schedule.isEnabled ? DesignSystem.Colors.positive : DesignSystem.Colors.textTertiary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background {
                            Capsule()
                                .fill((schedule.isEnabled ? DesignSystem.Colors.positive : DesignSystem.Colors.textTertiary).opacity(0.12))
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(schedule.isEnabled ? "Disable" : "Enable") \(schedule.name.isEmpty ? "schedule" : schedule.name)")

                Spacer(minLength: DesignSystem.Spacing.sm)

                rowActionButton(systemName: "pencil", label: "Edit \(schedule.name)", action: onEdit)
                rowActionButton(systemName: "doc.on.doc", label: "Copy \(schedule.name)", action: onCopy)
                rowActionButton(systemName: "waveform.path.ecg.rectangle", label: "Run 60 second test for \(schedule.name)", color: scheduleColor, action: onTest)
                rowActionButton(systemName: "trash", label: "Delete \(schedule.name)", role: .destructive, color: DesignSystem.Colors.negative, action: onDelete)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(isActive ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(isActive ? scheduleColor.opacity(0.55) : DesignSystem.Colors.border, lineWidth: isActive ? 1.5 : 1)
        }
        .opacity(schedule.isEnabled ? 1 : 0.74)
    }

    @ViewBuilder
    private var scheduleRowLeadingIcon: some View {
        if hasTargetIcons {
            scheduleTargetIconStack
                .frame(width: 48, height: 48, alignment: .leading)
                .accessibilityHidden(true)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(scheduleColor.opacity(schedule.isEnabled ? 0.20 : 0.09))

                Image(systemName: "clock.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(schedule.isEnabled ? scheduleColor : DesignSystem.Colors.textMuted)
            }
            .frame(width: 48, height: 48)
        }
    }

    @ViewBuilder
    private var scheduleTargetIconStack: some View {
        #if os(iOS)
        if let selection = schedule.appSelection, scheduleHasScreenTimeTargets {
            ReFocusScreenTimeTargetIcon(
                selection: selection,
                size: 38,
                tint: schedule.isEnabled ? scheduleColor : DesignSystem.Colors.textMuted
            )
        } else if !schedule.websiteDomains.isEmpty {
            WebsiteFaviconStack(
                domains: schedule.websiteDomains,
                maxVisible: 1,
                size: 38,
                spacing: 0,
                style: .bare
            )
        } else {
            ReFocusTargetMark(
                kind: .blocklist,
                size: 38,
                tint: schedule.isEnabled ? scheduleColor : DesignSystem.Colors.textMuted
            )
        }
        #else
        if !schedule.websiteDomains.isEmpty {
            WebsiteFaviconStack(
                domains: schedule.websiteDomains,
                maxVisible: 1,
                size: 38,
                spacing: 0,
                style: .bare
            )
        } else {
            ReFocusTargetMark(
                kind: .blocklist,
                size: 38,
                tint: schedule.isEnabled ? scheduleColor : DesignSystem.Colors.textMuted
            )
        }
        #endif
    }

    private var hasLocalScheduleTargets: Bool {
        #if os(iOS)
        return scheduleHasScreenTimeTargets
        #else
        return false
        #endif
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

    private func rowActionButton(
        systemName: String,
        label: String,
        role: ButtonRole? = nil,
        color: Color = DesignSystem.Colors.textSecondary,
        action: @escaping () -> Void
    ) -> some View {
        Button(role: role, action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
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
        .accessibilityLabel(label.isEmpty ? systemName : label)
    }
}

private struct ScheduleActivationChecklistItem: Identifiable {
    let id: String
    let title: String
    let status: String
    let detail: String
    let icon: String
    let color: Color
}

#Preview {
    ScheduleListView()
}
