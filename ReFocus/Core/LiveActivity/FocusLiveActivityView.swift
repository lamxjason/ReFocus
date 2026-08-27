#if os(iOS)
import ActivityKit
import SwiftUI
import WidgetKit

// MARK: - Local tokens (match DesignSystem; extension-safe)

/// Hex tokens mirrored from `DesignSystem.Colors` so Live Activity / widget
/// surfaces stay on-brand without importing the full DesignSystem module.
private enum LiveActivityPalette {
    static let background = Color(laHex: 0x0B0C0F)
    static let surface = Color(laHex: 0x16171C)
    static let textPrimary = Color(laHex: 0xF2F3F7)
    static let textSecondary = Color(laHex: 0x9AA1AE)
    static let textTertiary = Color(laHex: 0x8B919E)
    static let accent = Color(laHex: 0xF2F3F7)
    static let ringTrack = Color(laHex: 0x2A2C34)
    static let border = Color(laHex: 0x2E3038)
    /// Quiet destructive — same calm “Leave early” tone as the in-app session UI.
    static let leaveEarly = Color(laHex: 0xC47884)
}

private extension Color {
    init(laHex: UInt32) {
        self.init(
            red: Double((laHex >> 16) & 0xFF) / 255,
            green: Double((laHex >> 8) & 0xFF) / 255,
            blue: Double(laHex & 0xFF) / 255
        )
    }
}

// MARK: - Shared session actions (unfinished session chrome)

@available(iOS 16.2, *)
private struct LiveActivityLeaveEarlyLink: View {
    let isStrict: Bool

    var body: some View {
        Link(destination: URL(string: isStrict ? "refocus://open?screen=focus" : "refocus://stop")!) {
            Text(isStrict ? "Open ReFocus" : "Leave early")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LiveActivityPalette.leaveEarly.opacity(0.78))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(LiveActivityPalette.leaveEarly.opacity(0.08), in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(LiveActivityPalette.leaveEarly.opacity(0.16), lineWidth: 1)
                )
        }
        .accessibilityLabel(isStrict ? "Open ReFocus" : "Leave early")
        .accessibilityHint(isStrict ? "Opens ReFocus without ending a locked session" : "Ends the current focus session")
    }
}

@available(iOS 16.2, *)
private struct LiveActivityExtendLink: View {
    var body: some View {
        Link(destination: URL(string: "refocus://extend?minutes=5")!) {
            Text("+5 min")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LiveActivityPalette.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(LiveActivityPalette.accent, in: Capsule())
        }
        .accessibilityLabel("Add five minutes")
    }
}

/// Leave early + extend — only meaningful while the session is still unfinished.
@available(iOS 16.2, *)
private struct LiveActivityUnfinishedActions: View {
    let isUnfinished: Bool
    var isStrict: Bool = false
    var compact: Bool = false

    var body: some View {
        if isUnfinished {
            HStack(spacing: compact ? 12 : 10) {
                LiveActivityLeaveEarlyLink(isStrict: isStrict)
                LiveActivityExtendLink()
            }
        }
    }
}

// MARK: - Live Activity Widget Configuration

@available(iOS 16.2, *)
struct FocusLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            LockScreenView(context: context)
                .activityBackgroundTint(LiveActivityPalette.background)
                .activitySystemActionForegroundColor(LiveActivityPalette.textPrimary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: context.attributes.focusModeIcon)
                            .font(.system(size: 16, weight: .semibold))
                        Text(context.state.modeName)
                            .font(.system(size: 13, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(LiveActivityPalette.textSecondary)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.attributes.totalDurationMinutes)m")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(LiveActivityPalette.textTertiary)
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.endTime, style: .timer)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(LiveActivityPalette.textPrimary)
                            .minimumScaleFactor(0.8)

                        Text(context.state.isPaused ? "Paused" : "Focusing")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(LiveActivityPalette.textTertiary)
                            .textCase(.uppercase)
                            .tracking(0.6)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    LiveActivityUnfinishedActions(
                        isUnfinished: context.state.remainingSeconds > 0,
                        isStrict: context.state.isStrict,
                        compact: true
                    )
                }
            } compactLeading: {
                Image(systemName: "timer")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LiveActivityPalette.accent)
            } compactTrailing: {
                Text(context.state.endTime, style: .timer)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(LiveActivityPalette.accent)
                    .frame(minWidth: 44)
            } minimal: {
                Image(systemName: "timer")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LiveActivityPalette.accent)
            }
        }
    }
}

// MARK: - Lock Screen View

@available(iOS 16.2, *)
struct LockScreenView: View {
    let context: ActivityViewContext<FocusActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                modeMark

                VStack(alignment: .leading, spacing: 3) {
                    Text(context.state.modeName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(LiveActivityPalette.textSecondary)
                        .lineLimit(1)

                    Text(context.state.endTime, style: .timer)
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(LiveActivityPalette.textPrimary)
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)

                    Text(context.state.isPaused ? "Paused" : "Focusing")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(LiveActivityPalette.textTertiary)
                        .textCase(.uppercase)
                        .tracking(0.7)
                }

                Spacer(minLength: 8)

                progressRing
            }

            LiveActivityUnfinishedActions(
                isUnfinished: context.state.remainingSeconds > 0,
                isStrict: context.state.isStrict
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(LiveActivityPalette.background)
    }

    private var modeMark: some View {
        ZStack {
            Circle()
                .fill(LiveActivityPalette.surface)
                .overlay(
                    Circle()
                        .stroke(LiveActivityPalette.border, lineWidth: 1)
                )
                .frame(width: 44, height: 44)

            Image(systemName: context.attributes.focusModeIcon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(LiveActivityPalette.accent)
        }
        .accessibilityHidden(true)
    }

    /// Live-updating ring while unfinished; frozen trim when paused.
    private var progressRing: some View {
        ZStack {
            if context.state.isPaused {
                Circle()
                    .stroke(LiveActivityPalette.ringTrack, lineWidth: 3.5)
                    .frame(width: 42, height: 42)

                Circle()
                    .trim(from: 0, to: frozenProgress)
                    .stroke(
                        LiveActivityPalette.accent,
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                    )
                    .frame(width: 42, height: 42)
                    .rotationEffect(.degrees(-90))

                Image(systemName: "pause.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(LiveActivityPalette.accent)
            } else if context.state.remainingSeconds > 0, let interval = sessionInterval {
                // System timer-interval ProgressView keeps unfinished progress live
                // without push updates (ActivityKit limitation of static Circle.trim).
                ProgressView(timerInterval: interval, countsDown: false)
                    .progressViewStyle(.circular)
                    .tint(LiveActivityPalette.accent)
                    .frame(width: 42, height: 42)

                Image(systemName: "timer")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(LiveActivityPalette.accent)
            } else {
                Circle()
                    .stroke(LiveActivityPalette.ringTrack, lineWidth: 3.5)
                    .frame(width: 42, height: 42)

                Circle()
                    .trim(from: 0, to: 1)
                    .stroke(
                        LiveActivityPalette.accent,
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                    )
                    .frame(width: 42, height: 42)
                    .rotationEffect(.degrees(-90))

                Image(systemName: "timer")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(LiveActivityPalette.accent)
            }
        }
        .accessibilityLabel(context.state.isPaused ? "Paused" : "Session progress")
    }

    private var sessionInterval: ClosedRange<Date>? {
        let total = TimeInterval(context.attributes.totalDurationMinutes * 60)
        guard total > 0 else { return nil }
        let start = context.state.endTime.addingTimeInterval(-total)
        guard start < context.state.endTime else { return nil }
        return start...context.state.endTime
    }

    private var frozenProgress: CGFloat {
        let total = Double(context.attributes.totalDurationMinutes * 60)
        let remaining = Double(context.state.remainingSeconds)
        guard total > 0 else { return 0 }
        return CGFloat(min(1, max(0, 1.0 - (remaining / total))))
    }
}
#endif
