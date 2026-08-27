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
    @State private var isRetryingScheduleSync = false
    @State private var scheduleProofReceiptCopiedAt: Date?

    private var editingSchedule: FocusSchedule? {
        guard let id = editingScheduleId else { return nil }
        return scheduleManager.schedules.first { $0.id == id }
    }

    /// Schedule management uses one ReFocus accent.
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
            if let schedule = scheduleToDelete, scheduleManager.mayEndOrDelete(schedule) {
                Button("Delete", role: .destructive) {
                    withAnimation {
                        scheduleManager.deleteSchedule(id: schedule.id)
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let schedule = scheduleToDelete, !scheduleManager.mayEndOrDelete(schedule) {
                Text("\(schedule.name) is locked until \(schedule.endTime.formatted).")
            } else {
                Text("This will permanently delete the schedule \"\(scheduleToDelete?.name ?? "")\".")
            }
        }
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen {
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
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Schedule")
                            .font(DesignSystem.Typography.timerSmall)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(1)

                        Text("When Focus will block.")
                            .font(DesignSystem.Typography.callout)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: DesignSystem.Spacing.md)

                    Button {
                        dismiss()
                    } label: {
                        Text("Close")
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close schedules")
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.lg)
                .padding(.bottom, DesignSystem.Spacing.md)

                scheduleList
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        Button {
            isAddingNew = true
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(DesignSystem.Colors.backgroundCard)
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    Text("New schedule")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Days, time, and blocks.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("Add")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.vertical, DesignSystem.Spacing.md)
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add Schedule")
    }

    // MARK: - Schedule List

    private var scheduleList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                // Active schedule indicator
                if let active = scheduleManager.activeSchedule,
                   ContextApplyHonestyPlanner.scheduleMayShowActiveNow(
                    applySucceeded: scheduleManager.isScheduleActive
                   ) {
                    activeScheduleBanner(active)
                }

                if let message = scheduleManager.lastBackgroundWhenFailure {
                    backgroundWhenFailureBanner(message)
                }

                if let message = scheduleManager.lastContextApplyFailure {
                    backgroundWhenFailureBanner(message)
                }

                scheduleAutomaticSetupCard

                emptyState

                scheduleSyncStatusCard

                scheduleProofTestReceiptCard

                if !scheduleManager.schedules.isEmpty {
                    VStack(spacing: DesignSystem.Spacing.md) {
                        ForEach(scheduleManager.schedules) { schedule in
                            ScheduleAutomationRow(
                                schedule: schedule,
                                isActive: ContextApplyHonestyPlanner.scheduleRowMayShowActive(
                                    applySucceeded: scheduleManager.isScheduleActive,
                                    isThisSchedule: schedule.id == scheduleManager.activeSchedule?.id
                                ),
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
            .padding(.top, DesignSystem.Spacing.sm)
            .padding(.bottom, DesignSystem.Spacing.xxl)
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
                .scheduleHeroGlass(
                    cornerRadius: 22,
                    borderAccent: DesignSystem.Colors.warning.opacity(0.28),
                    shadowRadius: 14
                )
                .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(refusal.title). \(refusal.detail). Fix.")
        }
    }

    @ViewBuilder
    private var scheduleProofTestReceiptCard: some View {
        if let receipt = scheduleManager.lastScheduleProofTestReceipt {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.accent.opacity(0.12))

                        Image(systemName: receipt.status == "Test completed" ? "checkmark.seal.fill" : "exclamationmark.shield.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(receipt.status == "Test completed" ? DesignSystem.Colors.accent : DesignSystem.Colors.warning)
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
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .scheduleHeroGlass(cornerRadius: 28, borderAccent: DesignSystem.Colors.info.opacity(0.34))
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
                .foregroundStyle(receipt.status == "Test completed" ? DesignSystem.Colors.accent : DesignSystem.Colors.warning)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(receipt.scheduleName.isEmpty ? "Untitled schedule" : receipt.scheduleName)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text(receipt.status)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(receipt.status == "Test completed" ? DesignSystem.Colors.accent : DesignSystem.Colors.warning)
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
    private var scheduleSyncStatusCard: some View {
        if scheduleSyncManager.hasScheduleSyncFailure || scheduleSyncManager.hasPendingScheduleSync {
            let isFailure = scheduleSyncManager.hasScheduleSyncFailure
            let statusColor = isFailure ? DesignSystem.Colors.warning : pageAccentColor
            let scheduleSyncIssueSummary = scheduleSyncManager.scheduleSyncIssueSummary
            let savingSchedulesSubtitle = BlockerIdentityHonestyPlanner.mayClaimOtherDevice(
                domains: Array(Set(scheduleManager.schedules.flatMap(\.websiteDomains)))
            )
                ? "\(scheduleSyncIssueSummary) is updating across Mac and iPhone."
                : "\(scheduleSyncIssueSummary) is updating on this device."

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
                         ? "\(scheduleSyncIssueSummary) has not reached every device."
                         : savingSchedulesSubtitle)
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
            .padding(DesignSystem.Spacing.lg)
            .scheduleHeroGlass(
                cornerRadius: 28,
                borderAccent: statusColor.opacity(isFailure ? 0.35 : 0.24)
            )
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

    private func runScheduleProofTest(_ schedule: FocusSchedule) {
        guard canRunScheduleNow(schedule) else {
            openSchedulePlatformSetup(for: schedule)
            return
        }
        scheduleManager.startScheduleProofTest(schedule)
    }

    private func canRunScheduleNow(_ schedule: FocusSchedule?) -> Bool {
        guard let schedule else { return false }
        return scheduleHasBlockingTargets(schedule) && !scheduleHasPlatformSetupIssue(schedule)
    }

    private func scheduleHasBlockingTargets(_ schedule: FocusSchedule) -> Bool {
        scheduleHasWebsiteTargets(schedule) || scheduleHasLocalScreenTimeTargets(schedule)
    }

    private func scheduleHasWebsiteTargets(_ schedule: FocusSchedule) -> Bool {
        !schedule.compiledWebsiteDomains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty }.isEmpty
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
            requestScheduleScreenTimeAuthorization()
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
            requestScheduleScreenTimeAuthorization()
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

    #if os(iOS)
    private func requestScheduleScreenTimeAuthorization() {
        blockEnforcementManager.checkScreenTimeAuthorization()
        switch ScreenTimePickerPresentationPolicy.decision(
            for: blockEnforcementManager.screenTimeAuthorizationState
        ) {
        case .presentPicker:
            return
        case .showDeniedRepair:
            openSystemSettings()
        case .requestAuthorizationThenPresent:
            Task { @MainActor in
                do {
                    try await blockEnforcementManager.requestScreenTimeAuthorization()
                    if blockEnforcementManager.screenTimeAuthorizationState != .approved {
                        openSystemSettings()
                    }
                } catch {
                    openSystemSettings()
                }
            }
        }
    }
    #endif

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
        HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                Circle()
                    .fill(DesignSystem.Colors.backgroundElevated)
                    .frame(width: 40, height: 40)

                Image(systemName: schedule.isStrictMode ? "lock.fill" : "calendar")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.brand)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(schedule.name.isEmpty ? "Schedule" : schedule.name)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                HStack(spacing: DesignSystem.Spacing.xs) {
                    Circle()
                        .fill(DesignSystem.Colors.accent)
                        .frame(width: 6, height: 6)

                    Text(scheduleManager.activeScheduleIsProofTest ? "Test Active" : "Active Now")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)

                    Text("·")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    Text("Until \(schedule.endTime.formatted)")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if let remaining = scheduleManager.remainingTimeInSchedule {
                Text(formatRemaining(remaining))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func backgroundWhenFailureBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
            ZStack {
                Circle()
                    .fill(DesignSystem.Colors.warning.opacity(0.16))
                    .frame(width: 40, height: 40)

                Image(systemName: "calendar.badge.exclamationmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.warning)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Background when")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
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
        .accessibilityLabel(message)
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
        let minutes = ScheduleWindowPlanner.durationMinutes(
            startMinutes: schedule.startTime.totalMinutes,
            endMinutes: schedule.endTime.totalMinutes
        )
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
        // Opal Upcoming-card breath: more air between title stack and action rail.
        VStack(spacing: DesignSystem.Spacing.md) {
            Button {
                onToggle()
            } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
                    scheduleRowLeadingIcon

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        HStack(spacing: DesignSystem.Spacing.xs) {
                            Text(schedule.name.isEmpty ? "Untitled schedule" : schedule.name)
                                .font(DesignSystem.Typography.bodyMedium)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            if isActive {
                                statusPill("Live", color: DesignSystem.Colors.accent, icon: "bolt.fill")
                            }

                            if schedule.isStrictMode {
                                statusPill(HowStrictPlanner.lockedTitle, color: DesignSystem.Colors.caution, icon: "lock.fill")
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
                        .foregroundStyle(schedule.isEnabled ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            .accessibilityLabel("\(schedule.isEnabled ? "Disable" : "Enable") \(schedule.name.isEmpty ? "schedule" : schedule.name)")

            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    onToggle()
                } label: {
                    Label(schedule.isEnabled ? "Enabled" : "Paused", systemImage: schedule.isEnabled ? "checkmark" : "pause")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(schedule.isEnabled ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background {
                            Capsule()
                                .fill((schedule.isEnabled ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary).opacity(0.12))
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
        .padding(DesignSystem.Spacing.xl)
        .background {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(
                            (isActive ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundCard)
                                .opacity(0.78)
                        )
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isActive ? 0.18 : 0.14),
                            (isActive ? scheduleColor : DesignSystem.Colors.border).opacity(isActive ? 0.55 : 0.7)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isActive ? 1.5 : 1
                )
        }
        .shadow(color: Color.black.opacity(0.28), radius: 22, x: 0, y: 12)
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
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Circle()
                                .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.9))
                        }
                }
                .overlay {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label.isEmpty ? systemName : label)
    }
}

// MARK: - FocusSessionView-matched hero glass

private extension View {
    /// Matches FocusSessionView hero glass: ultraThinMaterial + charcoal fill + subtle white border.
    func scheduleHeroGlass(
        cornerRadius: CGFloat = 28,
        elevated: Bool = false,
        borderAccent: Color? = nil,
        shadowRadius: CGFloat = 20
    ) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                (elevated
                                    ? DesignSystem.Colors.backgroundCardHover
                                    : DesignSystem.Colors.backgroundCard)
                                .opacity(0.78)
                            )
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.14),
                                (borderAccent ?? DesignSystem.Colors.border).opacity(borderAccent == nil ? 0.7 : 1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: Color.black.opacity(0.28), radius: shadowRadius, x: 0, y: 12)
    }
}

#Preview {
    ScheduleListView()
}
