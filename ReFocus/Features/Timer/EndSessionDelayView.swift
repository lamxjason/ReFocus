import SwiftUI

/// Soft leave-early confirmation — calm Opal pause, not a guilt screen.
/// Same background as Focus / Emergency Exit. Keep Focusing stays primary.
enum LeaveEarlyConfirmationKind: Equatable {
    case session

    var title: String { "Leave early?" }

    var pauseDetail: String {
        "A short pause. Keep focusing if you still want the session."
    }

    var readyDetail: String {
        "You can leave quietly, or stay with the session."
    }

    var confirmTitle: String { "Leave early" }
}

struct EndSessionDelayView: View {
    let onConfirm: () -> Void
    let onCancel: () -> Void
    var modeColor: Color = DesignSystem.Colors.accent
    var kind: LeaveEarlyConfirmationKind = .session
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var countdown: Int = 10
    @State private var canEnd = false

    private let delaySeconds = 10

    private var countdownProgress: CGFloat {
        CGFloat(delaySeconds - countdown) / CGFloat(delaySeconds)
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer(minLength: DesignSystem.Spacing.xl)

                leaveEarlyHero

                VStack(spacing: DesignSystem.Spacing.md) {
                    Text(kind.title)
                        .font(DesignSystem.Typography.displayTitle)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(canEnd ? kind.readyDetail : kind.pauseDetail)
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, DesignSystem.Spacing.sm)

                actionButtons
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.bottom, DesignSystem.Spacing.xl)
            .frame(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .preferredColorScheme(.dark)
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .onAppear {
            startCountdown()
        }
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
        .interactiveDismissDisabled()
        #endif
    }

    // MARK: - Glass countdown hero (Focus / Emergency Exit parity)

    private var leaveEarlyHero: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 148, height: 148)
                    .overlay {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundCard.opacity(0.62))
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                    }

                Circle()
                    .stroke(
                        DesignSystem.Colors.timerRingBackground,
                        lineWidth: DesignSystem.Sizes.timerRingStroke + 2
                    )
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: canEnd ? 1 : countdownProgress)
                    .stroke(
                        modeColor.opacity(0.92),
                        style: StrokeStyle(
                            lineWidth: DesignSystem.Sizes.timerRingStroke + 2,
                            lineCap: .round
                        )
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(
                        ReFocusMotion.animation(.linear(duration: 1), reduceMotion: reduceMotion),
                        value: countdown
                    )
                    .animation(
                        ReFocusMotion.animation(ReFocusMotion.smallState, reduceMotion: reduceMotion),
                        value: canEnd
                    )

                if canEnd {
                    Image(systemName: "pause.fill")
                        .font(.system(size: DesignSystem.Sizes.iconSize + 8, weight: .medium))
                        .foregroundStyle(modeColor.opacity(0.92))
                        .transition(ReFocusMotion.transition(reduceMotion: reduceMotion))
                } else {
                    VStack(spacing: DesignSystem.Spacing.xxxs) {
                        countdownLabel

                        Text("pause")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                    }
                    .transition(.opacity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(canEnd ? "Ready to leave early" : "Pause, \(countdown) seconds remaining")

            Text(canEnd ? "Ready when you are" : "Take a breath")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textMuted)
        }
    }

    @ViewBuilder
    private var countdownLabel: some View {
        let label = Text("\(countdown)")
            .font(DesignSystem.Typography.metricSmall)
            .foregroundStyle(DesignSystem.Colors.textPrimary)
            .monospacedDigit()

        if reduceMotion {
            label
        } else {
            label.contentTransition(.numericText(countsDown: true))
        }
    }

    // MARK: - Actions (Keep Focusing paper primary; Leave early quiet like Opal Stop)

    private var actionButtons: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Button {
                onCancel()
            } label: {
                Text("Keep Focusing")
            }
            .buttonStyle(FrostedButtonStyle(isProminent: true))

            if canEnd {
                Button {
                    onConfirm()
                } label: {
                    Text(kind.confirmTitle)
                }
                .buttonStyle(
                    FrostedButtonStyle(
                        isProminent: false,
                        labelColor: DesignSystem.Colors.destructive.opacity(0.78),
                        borderColor: DesignSystem.Colors.borderSubtle
                    )
                )
                .transition(ReFocusMotion.transition(reduceMotion: reduceMotion))
            }
        }
        .animation(
            ReFocusMotion.animation(ReFocusMotion.smallState, reduceMotion: reduceMotion),
            value: canEnd
        )
    }

    // MARK: - Timers

    private func startCountdown() {
        Task { @MainActor in
            while countdown > 0 {
                try? await Task.sleep(for: .seconds(1))
                countdown -= 1
            }
            canEnd = true
        }
    }
}

#Preview("Session") {
    EndSessionDelayView(
        onConfirm: { print("Confirmed leave early") },
        onCancel: { print("Keep focusing") },
        kind: .session
    )
}

