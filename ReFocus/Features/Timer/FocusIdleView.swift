import SwiftUI

struct FocusIdleView: View {
    struct DisplayState: Equatable, Sendable {
        let durationText: String
        let durationAccessibilityLabel: String
        let durationChoiceText: String
        let protection: FocusProtectionSummaryView.DisplayState
        let lockChoice: HowStrictPlanner.SessionChoice
        let startActionTitle: String
        let startAccessibilityLabel: String
        let isStarting: Bool
        let showsTargetStatus: Bool
    }

    enum Action: Equatable, Sendable {
        case editDuration
        case configureTargets
        case chooseSoft
        case chooseLocked
        case start
    }

    let state: DisplayState
    let protectionMark: AnyView?
    let onAction: (Action) -> Void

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
                Text(state.durationText)
                    .font(DesignSystem.Typography.timerLarge)
                    .monospacedDigit()
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.54)
                    .tracking(-2)
                    .accessibilityLabel(state.durationAccessibilityLabel)

                Button {
                    onAction(.editDuration)
                } label: {
                    Text(state.durationChoiceText)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(minHeight: 44)
                }
                .buttonStyle(FocusPressButtonStyle())
                .accessibilityLabel("Duration, \(state.durationChoiceText)")
                .accessibilityHint("Changes session length")

                HStack(spacing: DesignSystem.Spacing.lg) {
                    lockChoiceButton(
                        title: HowStrictPlanner.softTitle,
                        selected: state.lockChoice == .soft
                    ) {
                        onAction(.chooseSoft)
                    }
                    lockChoiceButton(
                        title: HowStrictPlanner.lockedTitle,
                        selected: state.lockChoice == .locked
                    ) {
                        onAction(.chooseLocked)
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("How strict")
            }

            Spacer(minLength: DesignSystem.Spacing.lg)

            if state.showsTargetStatus {
                FocusProtectionSummaryView(
                    state: state.protection,
                    leadingMark: protectionMark
                ) { _ in
                    onAction(.configureTargets)
                }
            }

            Spacer(minLength: DesignSystem.Spacing.xl)

            Button {
                onAction(.start)
            } label: {
                Group {
                    if state.isStarting {
                        ProgressView()
                            .tint(DesignSystem.Colors.background)
                    } else {
                        Text(state.startActionTitle)
                            .font(DesignSystem.Typography.button)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                }
                .foregroundStyle(DesignSystem.Colors.background)
                .frame(width: DesignSystem.Sizes.primaryActionWidth)
                .frame(minHeight: DesignSystem.Sizes.buttonHeight)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.textPrimary)
                }
            }
            .buttonStyle(FocusPressButtonStyle())
            .disabled(state.isStarting)
            .accessibilityLabel(state.startAccessibilityLabel)

            Spacer(minLength: DesignSystem.Spacing.md)
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .frame(maxWidth: DesignSystem.Sizes.instrumentMaxWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func lockChoiceButton(
        title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(
                    selected
                        ? DesignSystem.Colors.textPrimary
                        : DesignSystem.Colors.textTertiary
                )
                .frame(minHeight: 44)
        }
        .buttonStyle(FocusPressButtonStyle())
        .accessibilityLabel("How strict, \(title)")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityHint(
            title == HowStrictPlanner.lockedTitle
                ? "Keeps Focus on until time ends"
                : "Allows leaving early"
        )
    }
}
