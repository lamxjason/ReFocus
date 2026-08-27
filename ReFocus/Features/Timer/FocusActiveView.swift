import SwiftUI

struct FocusActiveView: View {
    struct DisplayState: Equatable, Sendable {
        enum Exit: Equatable, Sendable {
            case leaveEarly
            case emergencyExit(detail: String?)
            case locked(detail: String)
            case hidden
        }

        let timeAccessibilityLabel: String
        let endTime: Date?
        let protection: FocusProtectionSummaryView.DisplayState
        let exit: Exit
        let isWorking: Bool
    }

    enum Action: Equatable, Sendable {
        case extend
        case openProtection
        case leaveEarly
        case emergencyExit
    }

    let state: DisplayState
    let protectionMark: AnyView?
    let onAction: (Action) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        state: DisplayState,
        protectionMark: AnyView? = nil,
        onAction: @escaping (Action) -> Void
    ) {
        self.state = state
        self.protectionMark = protectionMark
        self.onAction = onAction
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: DesignSystem.Spacing.xl)

            VStack(spacing: DesignSystem.Spacing.sm) {
                remainingTime

                Button {
                    onAction(.extend)
                } label: {
                    Text("Extend")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(minHeight: 44)
                }
                .buttonStyle(FocusPressButtonStyle())
                .disabled(state.isWorking)
                .accessibilityLabel("Extend Focus by 5 minutes")
            }

            Spacer(minLength: DesignSystem.Spacing.lg)

            FocusProtectionSummaryView(
                state: state.protection,
                leadingMark: protectionMark
            ) { _ in
                onAction(.openProtection)
            }

            Spacer(minLength: DesignSystem.Spacing.xl)

            exitControl

            Spacer(minLength: DesignSystem.Spacing.md)
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .frame(maxWidth: DesignSystem.Sizes.instrumentMaxWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var remainingTime: some View {
        FocusCountdownLabel(
            endTime: state.endTime,
            idleSeconds: 0,
            isActive: true,
            font: DesignSystem.Typography.timerLarge,
            countsDown: !reduceMotion
        )
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.54)
        .tracking(-2)
        .accessibilityLabel(state.timeAccessibilityLabel)
    }

    @ViewBuilder
    private var exitControl: some View {
        switch state.exit {
        case .leaveEarly:
            Button("Leave early") {
                onAction(.leaveEarly)
            }
            .font(DesignSystem.Typography.captionMedium)
            .foregroundStyle(DesignSystem.Colors.textTertiary)
            .frame(minHeight: 44)
            .buttonStyle(.plain)
            .accessibilityHint("Opens the leave-early confirmation")

        case .emergencyExit(let detail):
            VStack(spacing: 2) {
                Button("Emergency Exit") {
                    onAction(.emergencyExit)
                }
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .frame(minHeight: 44)
                .buttonStyle(.plain)
                .accessibilityHint("Opens the Premium emergency exit flow")

                if let detail {
                    Text(detail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .multilineTextAlignment(.center)
                }
            }

        case .locked(let detail):
            Text(detail)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .multilineTextAlignment(.center)
                .frame(minHeight: 44)

        case .hidden:
            EmptyView()
        }
    }
}
