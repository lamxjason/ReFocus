#if os(macOS)
import AppKit
import SwiftUI

// MARK: - Menu bar (always-available Focus)

/// Compact menu-bar place: remaining time, one action, quiet sync.
/// Craft bar: Opal Focus clarity + Calm restraint — one Start Focus action.
struct MacMenuBarExtraScene: Scene {
    @ObservedObject private var timerSyncManager = TimerSyncManager.shared
    @ObservedObject private var supabaseManager = SupabaseManager.shared
    @ObservedObject private var websiteSyncManager = WebsiteSyncManager.shared
    @ObservedObject private var syncCoordinator = SyncCoordinator.shared

    var body: some Scene {
        MenuBarExtra {
            MacMenuBarPanel()
                .environmentObject(timerSyncManager)
                .environmentObject(supabaseManager)
                .environmentObject(websiteSyncManager)
                .environmentObject(syncCoordinator)
                .environmentObject(BlockEnforcementManager.shared)
        } label: {
            MacMenuBarLabel(timerSyncManager: timerSyncManager)
        }
        .menuBarExtraStyle(.window)
    }
}

private struct MacMenuBarLabel: View {
    @ObservedObject var timerSyncManager: TimerSyncManager

    private var isActive: Bool {
        timerSyncManager.timerState?.isActive == true
    }

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xxs + 1) {
            Image(systemName: isActive ? "timer" : "circle.dashed")
                .font(DesignSystem.Typography.label)

            if isActive {
                Text(menuBarRemainingString)
                    .font(DesignSystem.Typography.label)
                    .monospacedDigit()
            }
        }
        .accessibilityLabel(
            isActive
                ? "Re:Focus, \(menuBarRemainingString) remaining"
                : "Re:Focus"
        )
    }

    private var menuBarRemainingString: String {
        let total = Int(max(0, timerSyncManager.displayRemainingTime))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }
}

enum MacMenuBarPreviewState: String {
    case idle
    case activeSoft
    case activeStrict
    case setupRequired

    var isActive: Bool {
        self == .activeSoft || self == .activeStrict
    }

    var isStrict: Bool {
        self == .activeStrict
    }

    var remainingTime: TimeInterval {
        isActive ? 24 * 60 + 37 : 25 * 60
    }

    var syncPresence: ReFocusSyncPresence {
        switch self {
        case .setupRequired:
            return .needsAttention("Set up Mac")
        case .idle, .activeSoft, .activeStrict:
            // Preview has no live domains, so it must not name both devices.
            return .magic([])
        }
    }
}

struct MacMenuBarPanel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var timerSyncManager: TimerSyncManager
    @EnvironmentObject private var supabaseManager: SupabaseManager
    @EnvironmentObject private var websiteSyncManager: WebsiteSyncManager
    @EnvironmentObject private var syncCoordinator: SyncCoordinator
    @Environment(\.openWindow) private var openWindow

    @ObservedObject private var premiumManager = PremiumManager.shared
    @ObservedObject private var deviceRegistry = DeviceRegistryManager.shared
    @ObservedObject private var modeManager = FocusModeManager.shared
    @ObservedObject private var networkManager = NetworkExtensionManager.shared

    @State private var isActing = false
    @State private var statusNote: String?
    @State private var showingEndDelay = false
    @AppStorage(PreferredFocusDurationPlanner.storageKey) private var preferredDurationSeconds: Double = PreferredFocusDurationPlanner.defaultSeconds

    let previewState: MacMenuBarPreviewState?

    init(previewState: MacMenuBarPreviewState? = nil) {
        self.previewState = previewState
    }

    private var isActive: Bool {
        previewState?.isActive ?? (timerSyncManager.timerState?.isActive == true)
    }

    private var isStrict: Bool {
        previewState?.isStrict ?? timerSyncManager.isCurrentSessionStrict
    }

    private var syncPresence: ReFocusSyncPresence {
        if let previewState {
            return previewState.syncPresence
        }
        if needsMacWebsiteBlockingSetup {
            return .needsAttention(
                networkManager.hasRequiredBlockingEntitlements
                    ? "Set up Mac"
                    : "Signed Mac app needed"
            )
        }
        return ReFocusSyncPresence.current(
            isPremium: premiumManager.isPremium,
            isAuthenticated: supabaseManager.isAuthenticated,
            syncStatus: syncCoordinator.syncStatus,
            hasWebsiteSyncFailure: websiteSyncManager.hasWebsiteSyncFailure,
            hasPendingWebsiteSync: websiteSyncManager.hasPendingWebsiteSync,
            hasRecentPolicyMatch: deviceRegistry.hasRecentWebsitePolicyMatch,
            hasRecentlySeenOtherDevice: deviceRegistry.hasRecentlySeenOtherDevice,
            hasSavedSites: !websiteSyncManager.blockedWebsites.isEmpty,
            hasRecentPolicyMismatch: deviceRegistry.hasRecentWebsitePolicyMismatch,
            domains: Array(websiteSyncManager.domains)
        )
    }

    private var needsMacWebsiteBlockingSetup: Bool {
        if let previewState {
            return previewState == .setupRequired
        }
        return !websiteSyncManager.blockedWebsites.isEmpty && !networkManager.isEnabled
    }

    /// Unfinished setup/refusal chrome elevates; ready Focus stays quiet.
    private var hasUnfinishedChrome: Bool {
        statusNote != nil || !syncPresence.isQuiet
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm + 2) {
            header

            focusTimerBlock

            syncPresenceRow

            if let statusNote {
                Text(statusNote)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.caution)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DesignSystem.Spacing.sm - 2)
                    .padding(.vertical, DesignSystem.Spacing.xs)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .focusGlassCard(
                        cornerRadius: DesignSystem.Radius.sm,
                        elevated: true,
                        shadowRadius: 10
                    )
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                primaryActionButton

                Button {
                    openMainWindow()
                } label: {
                    Text("Open Re:Focus")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignSystem.Spacing.xs)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .frame(width: 288)
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .background {
            DesignSystem.Colors.background
        }
        .sheet(isPresented: $showingEndDelay) {
            EndSessionDelayView(
                onConfirm: {
                    showingEndDelay = false
                    Task { await stopSession() }
                },
                onCancel: {
                    showingEndDelay = false
                }
            )
            .preferredColorScheme(.dark)
        }
    }

    private var header: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            ReFocusBrandIcon(size: 18)

            Text("Re:Focus")
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            Spacer(minLength: 0)

            if isStrict && isActive {
                Image(systemName: "lock.fill")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .accessibilityLabel("Locked Focus")
            }
        }
    }

    private var focusTimerBlock: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs + 2) {
            Text(isActive ? "Remaining" : "Focus")
                .sectionHeader()

            Text(displayTimeString)
                .font(DesignSystem.Typography.timerSmall)
                .monospacedDigit()
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .contentTransition(.numericText())
                .animation(DesignSystem.Animation.standard, value: displayTimeString)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(sessionCaption)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            if !isActive {
                HStack(spacing: DesignSystem.Spacing.xxs + 2) {
                    ForEach([15, 25, 45, 60], id: \.self) { minutes in
                        let isSelected = Int(preferredDuration / 60) == minutes
                        Button {
                            preferredDurationSeconds = Double(minutes * 60)
                        } label: {
                            Text(minutes < 60 ? "\(minutes)m" : "1h")
                                .font(DesignSystem.Typography.label)
                                .foregroundStyle(
                                    isSelected
                                        ? DesignSystem.Colors.background
                                        : DesignSystem.Colors.textSecondary
                                )
                                .padding(.horizontal, DesignSystem.Spacing.xs + 1)
                                .padding(.vertical, DesignSystem.Spacing.xxs + 1)
                                .background {
                                    Capsule()
                                        .fill(
                                            isSelected
                                                ? DesignSystem.Colors.brand
                                                : DesignSystem.Colors.backgroundCard
                                        )
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, DesignSystem.Spacing.xxxs)
            }
        }
    }

    private var syncPresenceRow: some View {
        let presence = syncPresence

        return HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: presence.symbolName)
                .font(DesignSystem.Typography.label)
                .foregroundStyle(presence.tint)

            Text(presence.title)
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(
                    presence.isQuiet
                        ? DesignSystem.Colors.textTertiary
                        : DesignSystem.Colors.textSecondary
                )

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DesignSystem.Spacing.sm - 2)
        .padding(.vertical, DesignSystem.Spacing.xs)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.sm + 2,
            elevated: !presence.isQuiet,
            shadowRadius: presence.isQuiet ? 0 : 12
        )
        .accessibilityLabel(presence.accessibilityLabel)
        .opacity(presence.isMagic && !hasUnfinishedChrome ? 0.85 : 1)
    }

    @ViewBuilder
    private var primaryActionButton: some View {
        if isActive {
            if isStrict {
                Text("Session locked")
                    .font(DesignSystem.Typography.button)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignSystem.Spacing.sm)
                    .background {
                        Capsule().fill(DesignSystem.Colors.backgroundCardHover)
                    }
            } else {
                Button {
                    showingEndDelay = true
                } label: {
                    Text("Leave early")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.destructive.opacity(0.78))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignSystem.Spacing.sm)
                }
                .buttonStyle(.plain)
                .disabled(isActing)
            }
        } else {
            FrostedStartButton(
                title: isActing ? "Starting…" : FocusStartRoutePlanner.startTitle(for: menuBarStartRoute),
                isLocked: false
            ) {
                switch menuBarStartRoute {
                case .allowAccessibility:
                    MacAppBlocker.shared.requestAccessibilityPermission()
                    openMainWindow()
                case .start:
                    Task { await startSession() }
                default:
                    openMainWindow()
                    NotificationCenter.default.post(
                        name: .refocusNavigationRequest,
                        object: nil,
                        userInfo: [
                            ReFocusDeepLinkKey.tab: "focus",
                            ReFocusDeepLinkKey.screen: "start-session"
                        ]
                    )
                }
            }
            .disabled(isActing)
            .opacity(isActing ? 0.72 : 1)
        }
    }

    private var displayTimeString: String {
        let totalSeconds = isActive
            ? Int(max(0, previewState?.remainingTime ?? timerSyncManager.displayRemainingTime))
            : Int(preferredDuration)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var sessionCaption: String {
        if let previewState {
            switch previewState {
            case .activeStrict:
                return "Locked · Focus"
            case .activeSoft:
                return "Focus"
            case .idle, .setupRequired:
                return "25 min · Focus"
            }
        }
        if isActive {
            let name = timerSyncManager.timerState?.modeName ?? modeManager.selectedMode?.displayName
            if let name, !name.isEmpty {
                return isStrict ? "Locked · \(name)" : name
            }
            return isStrict ? "Locked Focus" : "Focusing"
        }
        let minutes = max(1, Int(preferredDuration / 60))
        return "\(minutes) min · \(modeManager.selectedMode?.displayName ?? "Focus")"
    }

    private var preferredDuration: TimeInterval {
        PreferredFocusDurationPlanner.resolved(savedSeconds: preferredDurationSeconds)
    }

    private var menuBarStartRoute: FocusStartRoutePlanner.Route {
        FocusStartRoutePlanner.route(
            FocusStartRoutePlanner.Inputs(
                isTimerIdle: !isActive,
                hasAppTargets: !MacAppBlocker.shared.blockedBundleIds.isEmpty,
                hasWebsiteTargets: !websiteSyncManager.domains.isEmpty,
                screenTimeApproved: true,
                safariEnabled: true,
                isSimulator: false,
                isMac: true,
                macFilterEnabled: networkManager.isEnabled,
                macNeedsSignedBuild: !networkManager.hasRequiredBlockingEntitlements,
                macAccessibilityApproved: MacAppBlocker.shared.hasAccessibilityPermission
            )
        )
    }

    private func openMainWindow() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [ReFocusDeepLinkKey.tab: "focus"]
        )
    }

    @MainActor
    private func startSession() async {
        isActing = true
        statusNote = nil
        defer { isActing = false }

        let minutes = max(1, Int((preferredDuration / 60).rounded()))
        let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(
            durationMinutes: minutes,
            allowEmptyProtection: false
        )

        switch result {
        case .started, .adoptedExisting:
            statusNote = nil
        case .refused(let reason):
            statusNote = menuBarRefusalCopy(reason)
            openMainWindow()
        }
    }

    @MainActor
    private func stopSession() async {
        isActing = true
        statusNote = nil
        defer { isActing = false }

        do {
            try await timerSyncManager.stopTimer(reason: .userEnded)
        } catch {
            await timerSyncManager.stopLocalTimer(reason: .userEnded)
        }
    }

    private func menuBarRefusalCopy(_ reason: FocusTimerStartPolicy.StartRefusalReason) -> String {
        switch reason {
        case .noProtectionTargets:
            return "Choose what to block in Re:Focus first."
        case .safariWebsiteBlockingOff:
            return "Turn on Safari blocking on iPhone."
        case .macWebsiteBlockingOff:
            // Opal plain setup — name Mac, not filter jargon.
            return "Turn on Mac to block sites."
        case .macWebsiteBlockingUnavailable:
            return "Mac needs the signed app to block sites."
        case .macAccessibilityOff:
            return "Allow Accessibility to block apps."
        }
    }
}
#endif
