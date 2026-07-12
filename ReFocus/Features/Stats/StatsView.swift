import SwiftUI
#if os(iOS)
import DeviceActivity
import FamilyControls
import ManagedSettings
import UIKit

// Define report contexts that match the extension
extension DeviceActivityReport.Context {
    static let totalActivity = Self("totalActivity")
    static let topApps = Self("topApps")
}
#elseif os(macOS)
import AppKit
#endif

struct StatsView: View {
    @ObservedObject private var statsManager = StatsManager.shared
    @ObservedObject private var modeManager = FocusModeManager.shared
    @StateObject private var sessionSyncManager = FocusSessionSyncManager.shared
    @StateObject private var userStatsSyncManager = UserStatsSyncManager.shared
    @StateObject private var sessionReviewManager = SessionReviewManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    #if os(iOS)
    @StateObject private var blockEnforcementManager = BlockEnforcementManager.shared
    #elseif os(macOS)
    @StateObject private var macAppBlocker = MacAppBlocker.shared
    #endif
    @EnvironmentObject var supabaseManager: SupabaseManager
    @State private var weeklyProtectionReportCopiedAt: Date?

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    statsCommandHeader

                    weeklyProtectionReport

                    if hasActivityHistory {
                        if !weeklyProtectionSessions.isEmpty {
                            primaryMetrics

                            weeklyActivity

                            #if os(iOS)
                            deviceUsageSection
                            #endif
                        }

                        sessionLogSection

                        sessionReviewHistorySection

                        consistencyRecord
                    }
                }
                .padding(DesignSystem.Spacing.lg)
                .padding(.bottom, scrollBottomPadding)
                .refocusReadablePage()
            }
        }
        .navigationTitle("Activity")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            await refreshProgressData()
        }
    }

    private var scrollBottomPadding: CGFloat {
        #if os(iOS)
        140
        #else
        DesignSystem.Spacing.xxxl
        #endif
    }

    private var hasPremiumSyncProgress: Bool {
        supabaseManager.isAuthenticated && premiumManager.isPremium
    }

    private var hasServerStats: Bool {
        hasPremiumSyncProgress && userStatsSyncManager.stats != nil
    }

    private var hasSyncedSessions: Bool {
        hasPremiumSyncProgress && !sessionSyncManager.syncedSessions.isEmpty
    }

    private var hasActivityHistory: Bool {
        !displaySessions.isEmpty || hasServerStats
    }

    private var hasProgressSyncError: Bool {
        sessionSyncManager.lastSyncError != nil || userStatsSyncManager.syncError != nil
    }

    private var displaySessions: [FocusSession] {
        if hasSyncedSessions {
            return sessionSyncManager.syncedSessions
        }
        return statsManager.sessions
    }

    private var sortedDisplaySessions: [FocusSession] {
        displaySessions.sorted { $0.startTime > $1.startTime }
    }

    private var recentDisplaySessions: [FocusSession] {
        Array(sortedDisplaySessions.prefix(5))
    }

    private var recentSessionReviews: [SessionReview] {
        Array(sessionReviewManager.sessionReviews.prefix(3))
    }

    private var hasSessionReviews: Bool {
        !sessionReviewManager.sessionReviews.isEmpty
    }

    private var sessionReviewSummaryText: String {
        guard hasSessionReviews else {
            return "Your history will appear here after your first session."
        }

        let totalReviews = sessionReviewManager.sessionReviews.count
        let average = sessionReviewManager.averageWorthItRating.map { String(format: "%.1f", $0) } ?? "-"
        let productivePercent = sessionReviewManager.productiveSessionPercentage.map { "\(Int($0.rounded()))%" } ?? "-"
        return "\(totalReviews) saved · \(average)/5 average · \(productivePercent) worth-it"
    }

    private var displayTodayFocusTime: TimeInterval {
        if hasSyncedSessions {
            return sessionSyncManager.todaysFocusTime()
        }
        return statsManager.todayFocusTime
    }

    private var displayWeeklyProgress: TimeInterval {
        if hasSyncedSessions {
            return sessionSyncManager.thisWeeksFocusTime()
        }
        return statsManager.weeklyProgress
    }

    private var displayTotalFocusTime: TimeInterval {
        if hasServerStats {
            return TimeInterval(userStatsSyncManager.totalFocusSeconds)
        }
        if hasSyncedSessions {
            return sessionSyncManager.totalFocusTime
        }
        return statsManager.totalFocusTime
    }

    private var displayCompletionRate: Double {
        if hasServerStats && userStatsSyncManager.totalSessions > 0 {
            return Double(userStatsSyncManager.completedSessions) / Double(userStatsSyncManager.totalSessions)
        }
        if hasSyncedSessions {
            return sessionSyncManager.completionRate
        }
        return statsManager.completionRate
    }

    private var displayCompletedSessions: Int {
        if hasServerStats {
            return userStatsSyncManager.completedSessions
        }
        return displaySessions.filter { $0.wasCompleted }.count
    }

    private var displayTotalSessions: Int {
        if hasServerStats {
            return userStatsSyncManager.totalSessions
        }
        return displaySessions.count
    }

    private var displayCurrentStreak: Int {
        if hasServerStats {
            return userStatsSyncManager.currentStreak
        }
        return statsManager.currentStreak
    }

    private var displayLongestStreak: Int {
        if hasServerStats {
            return userStatsSyncManager.longestStreak
        }
        return statsManager.longestStreak
    }

    private var displayDailyStats: [DailyStat] {
        if hasSyncedSessions {
            return dailyStats(from: displaySessions, days: 7)
        }
        return statsManager.dailyStats(for: 7)
    }

    private var weeklyProtectionSessions: [FocusSession] {
        let calendar = Calendar.current
        let now = Date()
        return displaySessions.filter { session in
            calendar.isDate(session.startTime, equalTo: now, toGranularity: .weekOfYear)
        }
    }

    private var weeklyProtectionFocusTime: TimeInterval {
        weeklyProtectionSessions.reduce(0) { $0 + $1.duration }
    }

    private var weeklyBlockedWebsiteCount: Int {
        weeklyProtectionSessions.reduce(0) { $0 + $1.blockedWebsiteCount }
    }

    private var weeklyBlockedAppCount: Int {
        weeklyProtectionSessions.reduce(0) { $0 + $1.blockedAppCount }
    }

    private var weeklyProtectedTargetCount: Int {
        weeklyBlockedWebsiteCount + weeklyBlockedAppCount
    }

    private var weeklyCompletedSessionCount: Int {
        weeklyProtectionSessions.filter { $0.wasCompleted }.count
    }

    private var weeklyStrictSessionCount: Int {
        weeklyProtectionSessions.filter { $0.isHardMode }.count
    }

    private var weeklyProtectionDeviceCount: Int {
        Set(weeklyProtectionSessions.map { $0.deviceId }).count
    }

    private var weeklyProtectionDomains: [(domain: String, count: Int)] {
        var counts: [String: Int] = [:]
        for session in weeklyProtectionSessions {
            for domain in session.blockedWebsites {
                let normalized = domain
                    .lowercased()
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                guard !normalized.isEmpty else { continue }
                counts[normalized, default: 0] += 1
            }
        }

        return counts
            .sorted {
                if $0.value == $1.value {
                    return $0.key < $1.key
                }
                return $0.value > $1.value
            }
            .prefix(6)
            .map { (domain: $0.key, count: $0.value) }
    }

    private var weeklyProtectionScopeLabel: String {
        if hasSyncedSessions {
            return "All devices this week"
        }
        return "\(localDeviceProgressLabel) this week"
    }

    private var weeklyProtectionNarrative: String {
        if weeklyProtectionSessions.isEmpty {
            if hasPremiumSyncProgress {
                return "Start one focus on iPhone or Mac. It will show up here."
            }
            return "Start one focus to see what ReFocus protected."
        }

        if weeklyProtectedTargetCount == 0 {
            return "You focused this week. Add sites or apps so the next session shows what was protected."
        }

        let deviceText = weeklyProtectionDeviceCount == 1 ? "1 device" : "\(weeklyProtectionDeviceCount) devices"
        return "\(formatTime(weeklyProtectionFocusTime)) protected this week. ReFocus checked \(weeklyProtectedTargetCount) apps and sites across \(deviceText)."
    }

    private var weeklyProtectionDomainsReportText: String {
        guard !weeklyProtectionDomains.isEmpty else {
            return "none recorded"
        }

        return weeklyProtectionDomains
            .map { "\($0.domain) x\($0.count)" }
            .joined(separator: ", ")
    }

    private var weeklyProtectionReportSourceLine: String {
        if hasProgressSyncError {
            return "Activity could not refresh Mac and iPhone."
        }

        if hasSyncedSessions {
            if let lastProgressSyncedAt {
                return "Showing Mac and iPhone Activity, refreshed \(shortRelativeTime(since: lastProgressSyncedAt))."
            }
            return "Mac and iPhone are included."
        }

        if hasPremiumSyncProgress {
            return "Activity is still loading \(pairedDeviceProgressLabel)."
        }

        return "\(localDeviceProgressLabel) only. Yearly plan adds Mac and iPhone."
    }

    private var weeklyProtectionReportText: String {
        [
            "ReFocus Weekly Summary",
            "Scope: \(weeklyProtectionScopeLabel)",
            "Source: \(weeklyProtectionReportSourceLine)",
            "Protected time: \(formatTime(weeklyProtectionFocusTime))",
            "Completed sessions: \(weeklyCompletedSessionCount)/\(weeklyProtectionSessions.count)",
            "Targets checked: \(weeklyBlockedAppCount) app, \(weeklyBlockedWebsiteCount) website",
            "Hard Mode sessions: \(weeklyStrictSessionCount)",
            "Devices included: \(weeklyProtectionDeviceCount)",
            "Most defended sites: \(weeklyProtectionDomainsReportText)",
            "Next action: \(activityNextBestAction.title) - \(activityNextBestAction.detail)",
            "Why it matters: Mac and iPhone show one clear week of protected time.",
            "Blocking check: real blocking still needs a signed Mac and iPhone test before we claim it works live."
        ].joined(separator: "\n")
    }

    private var weeklyProtectionReportCopiedText: String {
        guard let weeklyProtectionReportCopiedAt else {
            return "Copy or share this week when you need it."
        }

        return "Summary copied \(RelativeDateTimeFormatter().localizedString(for: weeklyProtectionReportCopiedAt, relativeTo: Date()))"
    }

    private var activityNextBestAction: ActivityNextBestAction {
        if hasProgressSyncError {
            return ActivityNextBestAction(
                title: "Retry progress sync",
                detail: "Refresh Activity so this week includes every device.",
                icon: "arrow.clockwise.icloud",
                style: .warning,
                performsRefresh: true
            )
        }

        if weeklyProtectionSessions.isEmpty {
            if hasReadyActivityTargets {
                return ActivityNextBestAction(
                    title: "Start Focus",
                    detail: "Use \(readyActivityTargetTitle.lowercased()).",
                    icon: "play.circle.fill",
                    style: .steady,
                    screen: "focus"
                )
            }

            return ActivityNextBestAction(
                title: "Choose site or app",
                detail: "Choose what to block.",
                icon: "plus",
                style: .steady,
                screen: "first-session-setup"
            )
        }

        if weeklyProtectedTargetCount == 0 {
            return ActivityNextBestAction(
                title: "Choose site or app",
                detail: "Add sites or apps to the next Focus.",
                icon: "plus",
                style: .setup,
                screen: "apps"
            )
        }

        if weeklyBlockedWebsiteCount == 0 {
            return ActivityNextBestAction(
                title: "Add sites",
                detail: "Saved sites can work on Mac and iPhone.",
                icon: "safari",
                style: .setup,
                screen: "websites"
            )
        }

        if !premiumManager.isPremium {
            return ActivityNextBestAction(
                title: "Sync Mac and iPhone",
                detail: "Keep one Activity history across Mac and iPhone.",
                icon: "link",
                style: .premium,
                modal: "paywall"
            )
        }

        if !supabaseManager.isAuthenticated {
            return ActivityNextBestAction(
                title: "Sign in once",
                detail: "Activity on Mac and iPhone.",
                icon: ReFocusIconography.Premium.accountNeeded,
                style: .premium,
                modal: "sync"
            )
        }

        if hasPremiumSyncProgress && weeklyProtectionDeviceCount < 2 {
            return ActivityNextBestAction(
                title: "Open \(pairedDeviceProgressLabel)",
                detail: "\(pairedDeviceProgressLabel) appears in Activity.",
                icon: "link",
                style: .premium,
                screen: "connected-devices"
            )
        }

        if weeklyStrictSessionCount == 0 {
            return ActivityNextBestAction(
                title: "Lock the next focus",
                detail: "Use Hard Mode when you do not want an easy exit.",
                icon: "lock.shield.fill",
                style: .setup,
                screen: "hard-mode"
            )
        }

        return ActivityNextBestAction(
            title: "Start Focus",
            detail: "Keep this week moving.",
            icon: "play.circle.fill",
            style: .steady,
            screen: "focus"
        )
    }

    private var readyWebsiteDomains: [String] {
        websiteSyncManager.domains.sorted()
    }

    #if os(iOS)
    private var readyApplicationTokens: [ApplicationToken] {
        Array(blockEnforcementManager.localAppSelection.selection.applicationTokens.prefix(2))
    }

    private var readyCategoryTokens: [ActivityCategoryToken] {
        Array(blockEnforcementManager.localAppSelection.selection.categoryTokens.prefix(2))
    }

    private var readyWebDomainTokens: [WebDomainToken] {
        Array(blockEnforcementManager.localAppSelection.selection.webDomainTokens.prefix(2))
    }
    #endif

    private var readyActivityTargetCount: Int {
        readyWebsiteDomains.count + readyLocalAppTargetCount
    }

    private var readyLocalAppTargetCount: Int {
        #if os(iOS)
        return blockEnforcementManager.localAppSelection.totalCount
        #elseif os(macOS)
        return macAppBlocker.blockedApps.count
        #else
        return 0
        #endif
    }

    private var hasReadyActivityTargets: Bool {
        readyActivityTargetCount > 0
    }

    private var readyActivityTargetSummary: String {
        let appText: String?
        if readyLocalAppTargetCount > 0 {
            appText = "\(readyLocalAppTargetCount) app\(readyLocalAppTargetCount == 1 ? "" : "s")"
        } else {
            appText = nil
        }

        let siteText: String?
        if readyWebsiteDomains.count > 0 {
            siteText = "\(readyWebsiteDomains.count) site\(readyWebsiteDomains.count == 1 ? "" : "s")"
        } else {
            siteText = nil
        }

        return [appText, siteText].compactMap { $0 }.joined(separator: ", ")
    }

    private var lastProgressSyncedAt: Date? {
        [sessionSyncManager.lastSyncedAt, userStatsSyncManager.lastSyncedAt]
            .compactMap { $0 }
            .max()
    }

    private var progressSourceLabel: String {
        if !supabaseManager.isAuthenticated {
            return localDeviceProgressLabel
        }
        if !premiumManager.isPremium {
            return localDeviceProgressLabel
        }
        if sessionSyncManager.isSyncing {
            return "Refreshing"
        }
        if hasProgressSyncError {
            return "Retry"
        }
        if let lastProgressSyncedAt {
            return "All devices · \(shortRelativeTime(since: lastProgressSyncedAt))"
        }
        return "All devices"
    }

    private var localDeviceProgressLabel: String {
        #if os(iOS)
        return "iPhone"
        #else
        return "Mac"
        #endif
    }

    private var pairedDeviceProgressLabel: String {
        #if os(iOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var progressSourceColor: Color {
        if hasProgressSyncError {
            return DesignSystem.Colors.negative
        }
        if hasPremiumSyncProgress {
            return DesignSystem.Colors.success
        }
        return DesignSystem.Colors.textSecondary
    }

    private var weeklyProtectionHeaderProofKind: ActivityProofMark.Kind {
        hasSyncedSessions ? .allDevices : .weeklyReceipt
    }

    private var activitySourceProofKind: ActivityProofMark.Kind {
        if hasProgressSyncError {
            return .repair
        }
        if hasPremiumSyncProgress {
            return .allDevices
        }
        return .localDevice
    }

    private var progressFreshnessPill: some View {
        Button {
            Task {
                await refreshProgressData()
            }
        } label: {
            Text(progressSourceLabel)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
            .foregroundStyle(progressSourceColor)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .background {
                Capsule()
                    .fill(progressSourceColor.opacity(0.12))
            }
        }
        .buttonStyle(.plain)
    }

    private var crossDeviceReadinessTitle: String {
        if !supabaseManager.isAuthenticated {
            return "Sign in once"
        }
        if !premiumManager.isPremium {
            return "Sync Mac and iPhone"
        }
        if hasProgressSyncError {
            return "Activity needs refresh"
        }
        if sessionSyncManager.isSyncing {
            return "Refreshing Activity"
        }
        return "Mac and iPhone are synced"
    }

    private var crossDeviceReadinessDetail: String {
        if !supabaseManager.isAuthenticated || !premiumManager.isPremium {
            return "Local sessions count now. Yearly plan keeps Mac and iPhone in one history."
        }
        if let error = sessionSyncManager.lastSyncError {
            return error
        }
        if let error = userStatsSyncManager.syncError?.localizedDescription {
            return error
        }
        return "Complete a session on iPhone or Mac and it appears here."
    }

    private var crossDeviceReadinessIcon: String {
        if hasProgressSyncError {
            return ReFocusIconography.Website.syncMismatch
        }
        if hasPremiumSyncProgress {
            return ReFocusIconography.Premium.deviceSync
        }
        return ReFocusIconography.Premium.deviceSync
    }

    private var crossDeviceReadinessColor: Color {
        if hasProgressSyncError {
            return DesignSystem.Colors.negative
        }
        if hasPremiumSyncProgress {
            return DesignSystem.Colors.success
        }
        return DesignSystem.Colors.textMuted
    }

    private var statsCommandHeader: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Focus record")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Sessions appear here.")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                progressFreshnessPill
            }

            if shouldShowActivityHeaderMetrics {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    compactSummaryMetric(value: formatTime(displayTodayFocusTime), label: "today")
                    compactSummaryMetric(value: formatTime(displayWeeklyProgress), label: "this week")
                    compactSummaryMetric(value: "\(displayTotalSessions)", label: "sessions")
                }
            }
        }
    }

    private var shouldShowActivityHeaderMetrics: Bool {
        hasActivityHistory || !weeklyProtectionSessions.isEmpty
    }

    private func compactSummaryMetric(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(label)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private var crossDeviceReadiness: some View {
        Group {
            if hasPremiumSyncProgress && !sessionSyncManager.syncedSessions.isEmpty {
                crossDeviceSection
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    HStack {
                        Text("All devices")
                            .font(DesignSystem.Typography.label)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                        Spacer()
                        Image(systemName: crossDeviceReadinessIcon)
                            .foregroundStyle(crossDeviceReadinessColor)
                    }

                    Text(crossDeviceReadinessTitle)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(crossDeviceReadinessDetail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
                .padding(DesignSystem.Spacing.lg)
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
    }

    // MARK: - Primary Metrics

    private var primaryMetrics: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            Text("Metrics")
                .font(DesignSystem.Typography.label)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: DesignSystem.Spacing.md) {
                MetricCell(
                    label: "Today",
                    value: formatTime(displayTodayFocusTime),
                    sublabel: nil
                )

                MetricCell(
                    label: "This Week",
                    value: formatTime(displayWeeklyProgress),
                    sublabel: weeklyProgressSublabel
                )

                MetricCell(
                    label: "Total",
                    value: formatTime(displayTotalFocusTime),
                    sublabel: hasServerStats ? "all devices" : nil
                )

                MetricCell(
                    label: "Completion",
                    value: "\(Int(displayCompletionRate * 100))%",
                    sublabel: "\(displayCompletedSessions) of \(displayTotalSessions)"
                )
            }
        }
    }

    private var weeklyProgressSublabel: String? {
        let goal = statsManager.weeklyGoal
        let progress = displayWeeklyProgress
        if goal > 0 {
            return "\(Int((progress / goal) * 100))% of goal"
        }
        return nil
    }

    // MARK: - Weekly Summary

    @ViewBuilder
    private var weeklyProtectionReport: some View {
        if weeklyProtectionSessions.isEmpty {
            activityEmptyWeekCard
        } else {
            weeklyProtectionReceiptCard
        }
    }

    private var activityEmptyWeekCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 8) {
                Text("This week")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

                activityEmptyWeekHero
            }

            if hasReadyActivityTargets {
                activityReadyTargetsRow
            }

            activityNextBestActionPrimaryButton(activityNextBestAction)
        }
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var activityEmptyWeekHero: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(emptyWeekHeroTitle)
                .font(.system(size: 42, weight: .semibold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(emptyWeekHeroSubtitle)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
    }

    private var emptyWeekHeroTitle: String {
        if hasActivityHistory {
            return "This week"
        }
        if hasReadyActivityTargets {
            return "Today"
        }
        return "No sessions yet"
    }

    private var emptyWeekHeroSubtitle: String {
        if hasActivityHistory {
            return "No sessions yet"
        }
        if hasReadyActivityTargets {
            return "No sessions yet"
        }
        return "This week"
    }

    private var readyActivityTargetTitle: String {
        if readyWebsiteDomains.isEmpty {
            #if os(iOS)
            return "iPhone apps"
            #elseif os(macOS)
            return "Mac apps"
            #else
            return "Apps"
            #endif
        }

        if readyLocalAppTargetCount == 0 {
            return "Saved sites"
        }

        return "Saved sites and apps"
    }

    private var weeklyProtectionReceiptCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("This week")
                        .font(DesignSystem.Typography.label)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text(weeklyProtectionScopeLabel)
                        .font(.system(size: 21, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(weeklyProtectionNarrative)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                ActivityProofMark(kind: weeklyProtectionHeaderProofKind, size: 42)
            }

            activityNextBestActionButton(activityNextBestAction)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: DesignSystem.Spacing.sm),
                GridItem(.flexible(), spacing: DesignSystem.Spacing.sm)
            ], spacing: DesignSystem.Spacing.sm) {
                protectionProofMetric(
                    kind: .protectedTime,
                    label: "Protected time",
                    value: formatTime(weeklyProtectionFocusTime)
                )

                protectionProofMetric(
                    kind: .targetsChecked,
                    label: "Targets checked",
                    value: "\(weeklyProtectedTargetCount)"
                )

                protectionProofMetric(
                    kind: .completed,
                    label: "Completed",
                    value: "\(weeklyCompletedSessionCount)/\(weeklyProtectionSessions.count)"
                )

                protectionProofMetric(
                    kind: .strictWins,
                    label: "Hard Mode",
                    value: "\(weeklyStrictSessionCount)"
                )
            }

            activitySyncReceiptSourceRow

            weeklyProtectionReportActionRow

            if !weeklyProtectionDomains.isEmpty {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    Text("Most defended sites")
                        .font(DesignSystem.Typography.label)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    FlowLayout(spacing: 6) {
                        ForEach(weeklyProtectionDomains, id: \.domain) { item in
                            HStack(spacing: 5) {
                                WebsiteFavicon(domain: item.domain, size: 18, style: .compact)

                                Text(item.domain)
                                    .lineLimit(1)
                                    .font(.system(size: 11, weight: .medium))
                                Text("x\(item.count)")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(DesignSystem.Colors.textMuted)
                            }
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(DesignSystem.Colors.backgroundElevated)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                            }
                        }
                    }
                }
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var activityReadyTargetsRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            activityReadyTargetsIconStack
                .frame(width: 52, alignment: .leading)

            VStack(alignment: .leading, spacing: 3) {
                Text(readyActivityTargetTitle)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(readyActivityTargetSummary)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(readyActivityTargetTitle), \(readyActivityTargetSummary)")
    }

    @ViewBuilder
    private var activityReadyTargetsIconStack: some View {
        #if os(iOS)
        if blockEnforcementManager.localAppSelection.hasSelections {
            ReFocusScreenTimeTargetIcon(
                selection: blockEnforcementManager.localAppSelection.selection,
                size: 28,
                tint: DesignSystem.Colors.brand,
                showsCountBadge: readyLocalAppTargetCount > 1,
                fallbackSystemName: ReFocusIconography.Setup.localApps
            )
        } else if !readyWebsiteDomains.isEmpty {
            WebsiteFaviconObjectPreview(
                domains: readyWebsiteDomains,
                size: 28,
                style: .bare,
                showsOverflowCount: false
            )
        } else {
            ReFocusTargetSummaryMark(
                kind: .blocklist,
                count: readyActivityTargetCount,
                size: 28,
                tint: DesignSystem.Colors.textTertiary
            )
            .accessibilityHidden(true)
        }
        #elseif os(macOS)
        if !macAppBlocker.blockedApps.isEmpty {
            MacAppIconStack(
                apps: macAppBlocker.blockedApps,
                maxVisible: 2,
                size: 28,
                spacing: -8,
                cornerRadius: 7
            )
        } else if !readyWebsiteDomains.isEmpty {
            WebsiteFaviconStack(
                domains: readyWebsiteDomains,
                maxVisible: 2,
                size: 28,
                spacing: -8,
                style: .bare
            )
        } else {
            ReFocusTargetSummaryMark(
                kind: .blocklist,
                count: readyActivityTargetCount,
                size: 28,
                tint: DesignSystem.Colors.textTertiary
            )
            .accessibilityHidden(true)
        }
        #else
        ReFocusTargetSummaryMark(
            kind: .blocklist,
            count: readyActivityTargetCount,
            size: 28,
            tint: DesignSystem.Colors.textTertiary
        )
        .accessibilityHidden(true)
        #endif
    }

    #if os(macOS)
    @ViewBuilder
    private func activityMacAppIcon(_ app: BlockedMacApp) -> some View {
        MacAppIcon(app: app, size: 28, cornerRadius: 7)
    }
    #endif

    private var activitySyncReceiptSourceRow: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            ActivityProofMark(kind: activitySourceProofKind, size: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text("Showing")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

                Text(weeklyProtectionReportSourceLine)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(progressSourceColor.opacity(0.08))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(progressSourceColor.opacity(0.18), lineWidth: 1)
        }
    }

    private var weeklyProtectionReportActionRow: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    copyWeeklyProtectionReport()
                } label: {
                    weeklyProtectionReportActionLabel("Copy summary", icon: "doc.on.clipboard")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy weekly summary")

                ShareLink(item: weeklyProtectionReportText) {
                    weeklyProtectionReportActionLabel("Share summary", icon: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Share weekly summary")
            }

            if weeklyProtectionReportCopiedAt != nil {
                Text(weeklyProtectionReportCopiedText)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.success)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, DesignSystem.Spacing.xs)
    }

    private func weeklyProtectionReportActionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))

            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 0)
        }
        .foregroundStyle(DesignSystem.Colors.accent)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.accent.opacity(0.10))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.accent.opacity(0.22), lineWidth: 1)
        }
    }

    private func activityNextBestActionPrimaryButton(_ action: ActivityNextBestAction) -> some View {
        Button {
            performActivityNextBestAction(action)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: action.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 22, height: 22)

                Text(action.title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Spacer(minLength: DesignSystem.Spacing.sm)

                Image(systemName: action.performsRefresh ? "arrow.clockwise" : "arrow.right")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(DesignSystem.Colors.background)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(DesignSystem.Colors.textPrimary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(action.title)
        .accessibilityHint(action.detail)
    }

    private func activityNextBestActionButton(_ action: ActivityNextBestAction) -> some View {
        Button {
            performActivityNextBestAction(action)
        } label: {
            HStack(spacing: DesignSystem.Spacing.sm) {
                ActivityProofMark(kind: proofKind(for: action), size: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(action.title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(action.detail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.xs)

                Image(systemName: action.performsRefresh ? "arrow.clockwise" : "arrow.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(action.tint)
            }
            .padding(DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(action.tint.opacity(0.09))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(action.tint.opacity(0.22), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(action.title)
        .accessibilityHint(action.detail)
    }

    private func proofKind(for action: ActivityNextBestAction) -> ActivityProofMark.Kind {
        switch action.style {
        case .premium:
            return .allDevices
        case .setup:
            return .targetsChecked
        case .warning:
            return .repair
        case .steady:
            return .protectedTime
        }
    }

    private func performActivityNextBestAction(_ action: ActivityNextBestAction) {
        if action.performsRefresh {
            Task {
                await refreshProgressData()
            }
            return
        }

        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: action.tab as Any,
                ReFocusDeepLinkKey.screen: action.screen as Any,
                ReFocusDeepLinkKey.modal: action.modal as Any
            ]
        )
    }

    private func protectionProofMetric(kind: ActivityProofMark.Kind, label: String, value: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ActivityProofMark(kind: kind, size: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.sm)
        .frame(minHeight: 58, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    // MARK: - Weekly Activity

    private var weeklyActivity: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack {
                Text("This week")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(AppTheme.textMuted)

                Spacer()

                // Streak indicator
                if displayCurrentStreak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 11))
                        Text("\(displayCurrentStreak) day streak")
                            .font(DesignSystem.Typography.captionMedium)
                    }
                    .foregroundStyle(AppTheme.warning)
                }
            }

            let stats = displayDailyStats
            let maxMinutes = max(stats.map { $0.focusMinutes }.max() ?? 60, 60)

            HStack(alignment: .bottom, spacing: DesignSystem.Spacing.xs) {
                ForEach(stats) { stat in
                    VStack(spacing: DesignSystem.Spacing.xs) {
                        // Value
                        Text("\(stat.focusMinutes)")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(stat.isToday ? AppTheme.textPrimary : AppTheme.textMuted)

                        // Bar - simple, clean
                        RoundedRectangle(cornerRadius: 3)
                            .fill(stat.isToday ? DesignSystem.Colors.accent : DesignSystem.Colors.accent.opacity(0.3))
                            .frame(height: max(6, CGFloat(stat.focusMinutes) / CGFloat(maxMinutes) * 70))

                        // Day
                        Text(stat.dayName)
                            .font(.system(size: 10, weight: stat.isToday ? .semibold : .regular))
                            .foregroundStyle(stat.isToday ? AppTheme.textPrimary : AppTheme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(DesignSystem.Spacing.md)
            .frame(height: 120)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.cardBackground)
            }
        }
    }

    // MARK: - Cross-Device Section

    private var crossDeviceSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack {
                Text("All devices")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

                Spacer()

                if sessionSyncManager.isSyncing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button {
                        Task {
                            await refreshProgressData()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Device breakdown
            let deviceStats = sessionSyncManager.focusTimeByDevice()

            if deviceStats.isEmpty {
                Text("Sessions from Mac and iPhone will appear here.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(DesignSystem.Spacing.lg)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.backgroundCard)
                    }
            } else {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(Array(deviceStats.keys.sorted()), id: \.self) { deviceId in
                        if let time = deviceStats[deviceId] {
                            DeviceStatsRow(
                                deviceId: deviceId,
                                focusTime: time,
                                isCurrentDevice: deviceId == DeviceInfo.currentDeviceId
                            )
                        }
                    }

                    // Total across all devices
                    HStack {
                        Text("Total")
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Spacer()

                        Text(formatTime(sessionSyncManager.totalFocusTime))
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(DesignSystem.Colors.accent)
                    }
                    .padding(DesignSystem.Spacing.md)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.accent.opacity(0.1))
                    }
                }
            }
        }
    }

    // MARK: - Device Usage Section

    #if os(iOS)
    private var deviceUsageSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            Text("Device usage")
                .font(DesignSystem.Typography.label)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            // Device Activity Report
            DeviceActivityReport(.totalActivity, filter: todayFilter)
                .frame(minHeight: 260)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))

            // Screen Time link
            Button {
                if let url = URL(string: "App-Prefs:SCREEN_TIME") {
                    UIApplication.shared.open(url)
                } else if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    Text("View Screen Time")
                        .font(DesignSystem.Typography.caption)
                    Image(systemName: "arrow.up.forward")
                        .font(.system(size: 10))
                }
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .buttonStyle(.plain)
        }
    }

    private var todayFilter: DeviceActivityFilter {
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)

        return DeviceActivityFilter(
            segment: .daily(
                during: DateInterval(start: startOfDay, end: now)
            )
        )
    }
    #endif

    // MARK: - Session Log

    private var sessionLogSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack {
                Text("Session log")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)

                Spacer()

                Text("\(displaySessions.count)")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            if displaySessions.isEmpty {
                emptySessionState
            } else {
                VStack(spacing: 1) {
                    ForEach(recentDisplaySessions) { session in
                        SessionLogRow(session: session)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
            }
        }
    }

    private var emptySessionState: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            Text("No sessions yet")
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textSecondary)

            Text("Your history will appear here after your first session.")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.xl)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    // MARK: - Session Review History

    private var sessionReviewHistorySection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("History")
                        .font(DesignSystem.Typography.label)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text(sessionReviewSummaryText)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                if hasSessionReviews {
                    Text("\(sessionReviewManager.sessionReviews.count)")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background {
                            Capsule()
                                .fill(DesignSystem.Colors.accent.opacity(0.12))
                        }
                }
            }

            if recentSessionReviews.isEmpty {
                emptySessionReviewHistoryState
            } else {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(recentSessionReviews) { review in
                        SessionReviewHistoryRow(review: review)
                    }
                }
            }
        }
    }

    private var emptySessionReviewHistoryState: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "text.badge.checkmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .frame(width: 28, height: 28)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text("Your worth-it records will appear here")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("After a focus block, save what moved forward and ReFocus keeps it with Activity history.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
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

    // MARK: - Consistency Record

	    private var consistencyRecord: some View {
	        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            Text("Streaks")
                .font(DesignSystem.Typography.label)
                .foregroundStyle(AppTheme.textMuted)

            HStack(spacing: DesignSystem.Spacing.md) {
                // Current
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    Text("Current")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)

	                    HStack(alignment: .firstTextBaseline, spacing: 4) {
	                        Text("\(displayCurrentStreak)")
	                            .font(.system(size: 28, weight: .bold, design: .rounded))
	                            .foregroundStyle(AppTheme.textPrimary)

                        Text("days")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(AppTheme.border)
                    .frame(width: 1, height: 40)

                // Best
                VStack(alignment: .trailing, spacing: DesignSystem.Spacing.xxs) {
                    Text("Best")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)

	                    HStack(alignment: .firstTextBaseline, spacing: 4) {
	                        Text("\(displayLongestStreak)")
	                            .font(.system(size: 28, weight: .bold, design: .rounded))
	                            .foregroundStyle(AppTheme.textPrimary)

                        Text("days")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(DesignSystem.Spacing.lg)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.cardBackground)
            }
        }
    }

    // MARK: - Helpers

    private func refreshProgressData() async {
        guard hasPremiumSyncProgress else { return }

        async let sessions: Void = sessionSyncManager.fetchAllSessions()
        async let stats: Void = userStatsSyncManager.refresh()
        _ = await (sessions, stats)
    }

    private func dailyStats(from sessions: [FocusSession], days: Int = 7) -> [DailyStat] {
        let calendar = Calendar.current
        var stats: [DailyStat] = []

        for i in 0..<days {
            guard let date = calendar.date(byAdding: .day, value: -i, to: Date()) else { continue }
            let daySessions = sessions.filter { calendar.isDate($0.startTime, inSameDayAs: date) }
            let totalMinutes = daySessions.reduce(0) { $0 + ($1.actualDurationSeconds ?? 0) } / 60
            let completed = daySessions.filter { $0.wasCompleted }.count

            stats.append(DailyStat(
                date: date,
                focusMinutes: totalMinutes,
                sessionsCompleted: completed,
                sessionsTotal: daySessions.count
            ))
        }

        return stats.reversed()
    }

    private func copyWeeklyProtectionReport() {
        copyToPasteboard(weeklyProtectionReportText)
        weeklyProtectionReportCopiedAt = Date()
    }

    private func copyToPasteboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        #endif
    }

    private func shortRelativeTime(since date: Date) -> String {
        let elapsed = max(0, Int(Date().timeIntervalSince(date)))
        if elapsed < 60 {
            return "now"
        }

        let minutes = elapsed / 60
        if minutes < 60 {
            return "\(minutes)m ago"
        }

        let hours = minutes / 60
        if hours < 24 {
            return "\(hours)h ago"
        }

        return "\(hours / 24)d ago"
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

private struct ActivityNextBestAction {
    enum Style {
        case premium
        case setup
        case warning
        case steady
    }

    let title: String
    let detail: String
    let icon: String
    let style: Style
    let tab: String?
    let screen: String?
    let modal: String?
    let performsRefresh: Bool

    init(
        title: String,
        detail: String,
        icon: String,
        style: Style,
        tab: String? = nil,
        screen: String? = nil,
        modal: String? = nil,
        performsRefresh: Bool = false
    ) {
        self.title = title
        self.detail = detail
        self.icon = icon
        self.style = style
        self.tab = tab
        self.screen = screen
        self.modal = modal
        self.performsRefresh = performsRefresh
    }

    var tint: Color {
        switch style {
        case .premium:
            return DesignSystem.Colors.success
        case .setup:
            return DesignSystem.Colors.accent
        case .warning:
            return DesignSystem.Colors.warning
        case .steady:
            return DesignSystem.Colors.positive
        }
    }
}

// MARK: - Metric Cell

struct MetricCell: View {
    let label: String
    let value: String
    let sublabel: String?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            Text(value)
                .font(DesignSystem.Typography.metricSmall)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            if let sublabel = sublabel {
                Text(sublabel)
                    .font(.system(size: 10))
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }
}

// MARK: - Session Log Row

struct SessionLogRow: View {
    let session: FocusSession

    @State private var isExpanded = false
    @State private var runtimeProofReceiptCopiedAt: Date?

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f
    }

    private var hourFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }

    private var receiptTimestampFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }

    private var isRuntimeProofTestSession: Bool {
        session.modeName == "Runtime Proof Test"
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(DesignSystem.Animation.quick) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
                    sessionHistoryTargetIcon
                        .frame(width: 48, height: 34, alignment: .leading)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(sessionHistoryTitle)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Text(sessionHistoryDetail)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(session.formattedDuration)
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(1)

                        Text(session.wasCompleted ? "Complete" : "Stopped")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(session.wasCompleted ? DesignSystem.Colors.textTertiary : DesignSystem.Colors.warning)
                            .lineLimit(1)
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(DesignSystem.Spacing.md)
                .background(DesignSystem.Colors.backgroundCard)
            }
            .buttonStyle(.plain)

            // Expanded details
            if isExpanded {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    // Mode name
                    if let modeName = session.modeName {
                        DetailRow(label: "Mode", value: modeName)
                    }

                    // Blocked counts
                    HStack(spacing: DesignSystem.Spacing.lg) {
                        DetailRow(label: "Apps", value: "\(session.blockedAppCount)")
                        DetailRow(label: "Sites", value: "\(session.blockedWebsiteCount)")
                    }

                    // Websites
                    if !session.blockedWebsites.isEmpty {
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Blocked sites")
                                .font(DesignSystem.Typography.label)
                                .foregroundStyle(DesignSystem.Colors.textMuted)

                            FlowLayout(spacing: 6) {
                                ForEach(session.blockedWebsites.prefix(6), id: \.self) { domain in
                                    HStack(spacing: 5) {
                                        WebsiteFavicon(domain: domain, size: 18, style: .compact)

                                        Text(domain)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(DesignSystem.Colors.backgroundElevated)
                                    }
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                                    }
                                }
                                if session.blockedWebsites.count > 6 {
                                    Text("+\(session.blockedWebsites.count - 6)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(DesignSystem.Colors.textMuted)
                                }
                            }
                        }
                    }

                    if isRuntimeProofTestSession {
                        runtimeProofHistoryReceiptSection
                    }
                }
                .padding(DesignSystem.Spacing.md)
                .padding(.top, 0)
                .background(DesignSystem.Colors.backgroundCard)
            }
        }
    }

    private var sessionHistoryTitle: String {
        let trimmedMode = session.modeName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmedMode.isEmpty ? timeFormatter.string(from: session.startTime) : trimmedMode
    }

    private var sessionHistoryDetail: String {
        let timestamp = "\(timeFormatter.string(from: session.startTime)), \(hourFormatter.string(from: session.startTime))"
        return "\(timestamp) · \(sessionProtectionSummary)"
    }

    private var sessionProtectionSummary: String {
        var pieces: [String] = []
        if session.blockedAppCount > 0 {
            pieces.append("\(session.blockedAppCount) app\(session.blockedAppCount == 1 ? "" : "s")")
        }
        if session.blockedWebsiteCount > 0 {
            pieces.append("\(session.blockedWebsiteCount) site\(session.blockedWebsiteCount == 1 ? "" : "s")")
        }
        return pieces.isEmpty ? "No blockers recorded" : pieces.joined(separator: ", ")
    }

    private var protectedWebsiteDomains: [String] {
        session.blockedWebsites
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    @ViewBuilder
    private var sessionHistoryTargetIcon: some View {
        if session.blockedWebsiteCount + session.blockedAppCount > 0 {
            ReFocusTargetSummaryMark(
                kind: .blocklist,
                count: session.blockedWebsiteCount + session.blockedAppCount,
                size: 30,
                tint: DesignSystem.Colors.textSecondary
            )
        } else {
            Circle()
                .fill(session.wasCompleted ? DesignSystem.Colors.positive : DesignSystem.Colors.negative)
                .frame(width: 10, height: 10)
        }
    }

    private var runtimeProofHistoryReceiptSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.success)
                    .frame(width: 28, height: 28)
                    .background {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(DesignSystem.Colors.success.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Blocking check")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("From Activity")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text(session.wasCompleted ? "Complete" : "Stopped")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(session.wasCompleted ? DesignSystem.Colors.success : DesignSystem.Colors.warning)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background {
                        Capsule()
                            .fill((session.wasCompleted ? DesignSystem.Colors.success : DesignSystem.Colors.warning).opacity(0.12))
                    }
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                runtimeProofHistoryMetric("Check ID", proofReceiptID)
                runtimeProofHistoryMetric("Duration", proofDurationText)
                runtimeProofHistoryMetric("Targets", "\(session.blockedAppCount + session.blockedWebsiteCount)")
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                runtimeProofHistoryRow(
                    icon: "calendar",
                    title: "Check window",
                    detail: proofReceiptWindowText,
                    color: DesignSystem.Colors.success
                )

                runtimeProofHistoryRow(
                    title: "Protected targets",
                    detail: proofProtectionScopeText,
                    color: DesignSystem.Colors.accent
                ) {
                    runtimeProofProtectedTargetIcon
                }

                runtimeProofHistoryRow(
                    icon: "link",
                    title: "Device",
                    detail: proofDeviceScopeText,
                    color: DesignSystem.Colors.textMuted
                )
            }

            runtimeProofHistoryActionRow

            HStack(alignment: .top, spacing: DesignSystem.Spacing.xs) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.warning)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Test on Mac and iPhone")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Before ReFocus calls blocking complete, test it on a signed Mac and iPhone.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.warning.opacity(0.09))
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.accent.opacity(0.20), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var runtimeProofProtectedTargetIcon: some View {
        if session.blockedWebsiteCount + session.blockedAppCount > 0 {
            ReFocusTargetSummaryMark(
                kind: .blocklist,
                count: session.blockedWebsiteCount + session.blockedAppCount,
                size: 26,
                tint: DesignSystem.Colors.accent
            )
        } else {
            Image(systemName: ReFocusIconography.Website.platformPrepared)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 24, height: 24)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(DesignSystem.Colors.accent.opacity(0.12))
                }
        }
    }

    private var proofReceiptID: String {
        String(session.id.uuidString.prefix(8)).uppercased()
    }

    private var proofDurationText: String {
        "\(session.formattedDuration) of \(formatDuration(TimeInterval(session.plannedDurationSeconds)))"
    }

    private var proofReceiptWindowText: String {
        let start = receiptTimestampFormatter.string(from: session.startTime)
        let end = receiptTimestampFormatter.string(from: session.endTime ?? session.startTime.addingTimeInterval(session.duration))
        return "\(start) to \(end)"
    }

    private var proofProtectionScopeText: String {
        let total = session.blockedAppCount + session.blockedWebsiteCount
        if total == 0 {
            return "No apps or websites were selected for this check."
        }
        return "\(session.blockedAppCount) app\(session.blockedAppCount == 1 ? "" : "s") and \(session.blockedWebsiteCount) website\(session.blockedWebsiteCount == 1 ? "" : "s") were part of this check."
    }

    private var proofDeviceScopeText: String {
        let deviceId = session.deviceId.trimmingCharacters(in: .whitespacesAndNewlines)
        if deviceId.isEmpty || deviceId == "local" || deviceId == "unknown-device" {
            return "Saved on this \(sessionHistoryDeviceName)."
        }
        return "Saved from another device."
    }

    private var sessionHistoryDeviceName: String {
        #if os(macOS)
        return "Mac"
        #elseif os(iOS)
        return "iPhone"
        #else
        return "Mac or iPhone"
        #endif
    }

    private var runtimeProofReceiptText: String {
        [
            "ReFocus Blocking Check",
            "Activity source: History",
            "Check ID: \(proofReceiptID)",
            "Status: \(session.wasCompleted ? "Blocking check saved" : "Blocking check stopped")",
            "Check window: \(proofReceiptWindowText)",
            "Duration: \(proofDurationText)",
            "Protected sites and apps: \(proofProtectionScopeText)",
            "Device: \(proofDeviceScopeText)",
            "Mac and iPhone test: still needed",
            "Test on a signed Mac and iPhone before claiming live Screen Time, Safari, or Network Filter blocking."
        ].joined(separator: "\n")
    }

    private var runtimeProofHistoryActionRow: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    copyRuntimeProofReceipt()
                } label: {
                    runtimeProofHistoryActionLabel("Copy summary", icon: "doc.on.clipboard")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy summary")

                ShareLink(item: runtimeProofReceiptText) {
                    runtimeProofHistoryActionLabel("Share summary", icon: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Share summary")
            }

            Button {
                openRuntimeProofDiagnostics()
            } label: {
                runtimeProofHistoryActionLabel("Help", icon: "questionmark.circle", tint: DesignSystem.Colors.warning)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open help")

            if let runtimeProofReceiptCopiedAt {
                Text("Summary copied \(RelativeDateTimeFormatter().localizedString(for: runtimeProofReceiptCopiedAt, relativeTo: Date()))")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func runtimeProofHistoryMetric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .lineLimit(1)

            Text(value)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }

    private func runtimeProofHistoryRow(icon: String, title: String, detail: String, color: Color) -> some View {
        runtimeProofHistoryRow(title: title, detail: detail, color: color) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 24, height: 24)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(color.opacity(0.12))
                }
        }
    }

    private func runtimeProofHistoryRow<Icon: View>(
        title: String,
        detail: String,
        color: Color,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            icon()

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func runtimeProofHistoryActionLabel(_ title: String, icon: String, tint: Color = DesignSystem.Colors.accent) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))

            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 0)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(tint.opacity(0.10))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(tint.opacity(0.22), lineWidth: 1)
        }
    }

    private func copyRuntimeProofReceipt() {
        copyToPasteboard(runtimeProofReceiptText)
        runtimeProofReceiptCopiedAt = Date()
    }

    private func openRuntimeProofDiagnostics() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "settings",
                ReFocusDeepLinkKey.screen: "protection-diagnostics"
            ]
        )
    }

    private func copyToPasteboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        #endif
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalMinutes = max(0, Int(duration) / 60)
        if totalMinutes >= 60 {
            let hours = totalMinutes / 60
            let minutes = totalMinutes % 60
            return minutes == 0 ? "\(hours)h" : "\(hours)h \(minutes)m"
        }
        return "\(totalMinutes) min"
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Text(label)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            Text(value)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
    }
}

// MARK: - Session Review History Row

struct SessionReviewHistoryRow: View {
    let review: SessionReview

    private var dateText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: review.reviewedAt)
    }

    private var workSummary: String {
        let trimmed = review.whatWorkedOn.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Focus block recorded" : trimmed
    }

    private var ratingTint: Color {
        switch review.worthItRating {
        case 4...5:
            return DesignSystem.Colors.success
        case 3:
            return DesignSystem.Colors.warning
        default:
            return DesignSystem.Colors.textMuted
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: review.wasProductive ? "checkmark.seal.fill" : "text.badge.checkmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ratingTint)
                    .frame(width: 28, height: 28)
                    .background {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(ratingTint.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(workSummary)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        Text(review.ratingDescription)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ratingTint)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        Text(dateText)
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: DesignSystem.Spacing.xs)

                Text("\(review.worthItRating)/5")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(ratingTint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background {
                        Capsule()
                            .fill(ratingTint.opacity(0.12))
                    }
            }

            if !review.tags.isEmpty {
                FlowLayout(spacing: 6) {
                    ForEach(Array(review.tags.prefix(3)), id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(1)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background {
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(DesignSystem.Colors.backgroundElevated)
                            }
                    }

                    if review.tags.count > 3 {
                        Text("+\(review.tags.count - 3)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background {
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(DesignSystem.Colors.backgroundElevated)
                            }
                    }
                }
            }

            if let notes = review.notes, !notes.isEmpty {
                Text(notes)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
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
}

// MARK: - Activity Proof Mark

private struct ActivityProofMark: View {
    enum Kind {
        case protectedTime
        case targetsChecked
        case completed
        case strictWins
        case weeklyReceipt
        case allDevices
        case localDevice
        case repair
    }

    let kind: Kind
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            tint.opacity(0.18),
                            DesignSystem.Colors.backgroundCardHover.opacity(0.88)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                        .strokeBorder(tint.opacity(0.22), lineWidth: max(1, size * 0.025))
                }
                .frame(width: size, height: size)

            backgroundSignals
            glyph
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var backgroundSignals: some View {
        ZStack {
            Capsule()
                .fill(DesignSystem.Colors.accent.opacity(0.18))
                .frame(width: size * 0.38, height: max(1.2, size * 0.035))
                .rotationEffect(.degrees(-10))
                .offset(x: -size * 0.12, y: -size * 0.24)

            Capsule()
                .fill(DesignSystem.Colors.info.opacity(0.24))
                .frame(width: size * 0.34, height: max(1.4, size * 0.04))
                .rotationEffect(.degrees(-27))
                .offset(x: size * 0.13, y: size * 0.25)
        }
    }

    @ViewBuilder
    private var glyph: some View {
        switch kind {
        case .protectedTime:
            ZStack {
                Circle()
                    .trim(from: 0.08, to: 0.86)
                    .stroke(
                        tint,
                        style: StrokeStyle(lineWidth: max(1.8, size * 0.08), lineCap: .round)
                    )
                    .rotationEffect(.degrees(-56))
                    .frame(width: size * 0.48, height: size * 0.48)

                Capsule()
                    .fill(DesignSystem.Colors.info)
                    .frame(width: size * 0.28, height: max(2, size * 0.07))
                    .rotationEffect(.degrees(-28))
                    .offset(x: size * 0.06, y: size * 0.05)
            }

        case .targetsChecked:
            ReFocusTargetMark(kind: .blocklist, size: size * 0.78, tint: tint)

        case .completed:
            receiptGlyph

        case .strictWins:
            strictLockGlyph

        case .weeklyReceipt:
            focusWindowGlyph

        case .allDevices:
            linkedDevicesGlyph

        case .localDevice:
            localDeviceGlyph

        case .repair:
            repairGlyph
        }
    }

    private var focusWindowGlyph: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .stroke(tint, lineWidth: max(1.6, size * 0.06))
                .frame(width: size * 0.46, height: size * 0.58)

            Circle()
                .fill(DesignSystem.Colors.accent)
                .frame(width: size * 0.18, height: size * 0.18)
                .offset(y: -size * 0.08)

            Circle()
                .fill(DesignSystem.Colors.info)
                .frame(width: size * 0.14, height: size * 0.14)
                .offset(y: size * 0.14)

            Capsule()
                .fill(DesignSystem.Colors.background)
                .frame(width: size * 0.40, height: max(2.2, size * 0.075))
                .rotationEffect(.degrees(-29))
                .offset(x: size * 0.04, y: size * 0.13)

            Capsule()
                .fill(DesignSystem.Colors.info)
                .frame(width: size * 0.32, height: max(2, size * 0.06))
                .rotationEffect(.degrees(-29))
                .offset(x: size * 0.04, y: size * 0.13)
        }
    }

    private var linkedDevicesGlyph: some View {
        ZStack {
            Circle()
                .trim(from: 0.08, to: 0.40)
                .stroke(tint, style: StrokeStyle(lineWidth: max(1.4, size * 0.055), lineCap: .round))
                .rotationEffect(.degrees(-22))
                .frame(width: size * 0.72, height: size * 0.72)

            Circle()
                .trim(from: 0.58, to: 0.90)
                .stroke(DesignSystem.Colors.info, style: StrokeStyle(lineWidth: max(1.4, size * 0.055), lineCap: .round))
                .rotationEffect(.degrees(-22))
                .frame(width: size * 0.72, height: size * 0.72)

            RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                .fill(DesignSystem.Colors.background.opacity(0.90))
                .frame(width: size * 0.22, height: size * 0.38)
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                        .stroke(tint, lineWidth: max(1.2, size * 0.045))
                }
                .offset(x: -size * 0.16, y: size * 0.05)

            RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                .fill(DesignSystem.Colors.background.opacity(0.90))
                .frame(width: size * 0.38, height: size * 0.24)
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                        .stroke(DesignSystem.Colors.info, lineWidth: max(1.2, size * 0.045))
                }
                .offset(x: size * 0.11, y: -size * 0.05)
        }
    }

    private var localDeviceGlyph: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.10, style: .continuous)
                .stroke(tint, lineWidth: max(1.4, size * 0.055))
                .frame(width: size * 0.36, height: size * 0.56)

            Circle()
                .fill(DesignSystem.Colors.info)
                .frame(width: size * 0.13, height: size * 0.13)
                .offset(y: size * 0.11)

            Capsule()
                .fill(DesignSystem.Colors.background)
                .frame(width: size * 0.34, height: max(2, size * 0.065))
                .rotationEffect(.degrees(-28))
                .offset(y: size * 0.11)

            Capsule()
                .fill(tint)
                .frame(width: size * 0.25, height: max(1.8, size * 0.052))
                .rotationEffect(.degrees(-28))
                .offset(y: size * 0.11)
        }
    }

    private var receiptGlyph: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.13, style: .continuous)
                .stroke(tint, lineWidth: max(1.6, size * 0.06))
                .frame(width: size * 0.48, height: size * 0.48)

            VStack(spacing: size * 0.055) {
                Capsule()
                    .fill(tint)
                    .frame(width: size * 0.26, height: max(1.5, size * 0.04))
                Capsule()
                    .fill(DesignSystem.Colors.info)
                    .frame(width: size * 0.18, height: max(1.5, size * 0.04))
            }

            Capsule()
                .fill(DesignSystem.Colors.background)
                .frame(width: size * 0.42, height: max(2.1, size * 0.07))
                .rotationEffect(.degrees(-28))
                .offset(x: size * 0.04, y: size * 0.13)

            Capsule()
                .fill(DesignSystem.Colors.info)
                .frame(width: size * 0.31, height: max(1.8, size * 0.055))
                .rotationEffect(.degrees(-28))
                .offset(x: size * 0.04, y: size * 0.13)
        }
    }

    private var strictLockGlyph: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.10, style: .continuous)
                .fill(DesignSystem.Colors.background.opacity(0.80))
                .frame(width: size * 0.42, height: size * 0.42)
                .offset(y: size * 0.08)
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.10, style: .continuous)
                        .stroke(tint, lineWidth: max(1.5, size * 0.06))
                        .frame(width: size * 0.42, height: size * 0.42)
                        .offset(y: size * 0.08)
                }

            Capsule()
                .stroke(DesignSystem.Colors.info, lineWidth: max(1.4, size * 0.055))
                .frame(width: size * 0.30, height: size * 0.24)
                .offset(y: -size * 0.13)

            Circle()
                .fill(DesignSystem.Colors.accent)
                .frame(width: size * 0.10, height: size * 0.10)
                .offset(y: size * 0.08)
        }
    }

    private var repairGlyph: some View {
        ZStack {
            Capsule()
                .fill(tint)
                .frame(width: size * 0.46, height: max(2.4, size * 0.075))
                .rotationEffect(.degrees(-28))

            Capsule()
                .fill(DesignSystem.Colors.info)
                .frame(width: size * 0.30, height: max(2, size * 0.06))
                .rotationEffect(.degrees(24))
                .offset(x: size * 0.02, y: size * 0.08)

            Circle()
                .fill(DesignSystem.Colors.accent)
                .frame(width: size * 0.12, height: size * 0.12)
                .offset(x: size * 0.18, y: -size * 0.17)
        }
    }

    private var tint: Color {
        switch kind {
        case .protectedTime:
            return DesignSystem.Colors.info
        case .targetsChecked:
            return DesignSystem.Colors.brand
        case .completed:
            return DesignSystem.Colors.success
        case .strictWins:
            return DesignSystem.Colors.warning
        case .weeklyReceipt:
            return DesignSystem.Colors.brand
        case .allDevices:
            return DesignSystem.Colors.info
        case .localDevice:
            return DesignSystem.Colors.accentMuted
        case .repair:
            return DesignSystem.Colors.warning
        }
    }
}

// MARK: - Device Stats Row

struct DeviceStatsRow: View {
    let deviceId: String
    let focusTime: TimeInterval
    let isCurrentDevice: Bool

    private var deviceIcon: String {
        // Try to determine device type from ID
        if deviceId.lowercased().contains("mac") {
            return "laptopcomputer"
        } else if deviceId.lowercased().contains("ipad") {
            return "ipad"
        } else {
            return "iphone"
        }
    }

    private var deviceLabel: String {
        if isCurrentDevice {
            #if os(macOS)
            return "Mac"
            #elseif os(iOS)
            return "iPhone"
            #else
            return "Mac or iPhone"
            #endif
        }
        // Shorten the UUID for display
        let shortId = String(deviceId.prefix(8))
        return "Device \(shortId)"
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            // Device icon
            Image(systemName: deviceIcon)
                .font(.system(size: 16))
                .foregroundStyle(isCurrentDevice ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary)
                .frame(width: 24)

            // Device name
            VStack(alignment: .leading, spacing: 2) {
                Text(deviceLabel)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                if isCurrentDevice {
                    Text("Current")
                        .font(.system(size: 10))
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }

            Spacer()

            // Focus time
            Text(formatTime(focusTime))
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            positions.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            maxX = max(maxX, currentX)
        }

        return (CGSize(width: maxX, height: currentY + lineHeight), positions)
    }
}

#Preview {
    NavigationStack {
        StatsView()
    }
}
