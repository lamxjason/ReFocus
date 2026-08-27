import SwiftUI

/// Clean emergency exit confirmation for strict mode sessions
/// Psychology: Not guilt-tripping, just factual. User has committed, and the exit price stays fixed.
struct EmergencyExitView: View {
    let sessionId: UUID
    let focusedTime: TimeInterval
    let remainingTime: TimeInterval
    let onConfirmExit: () -> Void
    let onCancel: () -> Void
    var modeColor: Color = DesignSystem.Colors.accent

    @StateObject private var hardModeManager = HardModeManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @State private var isPurchasing = false
    @State private var showConfirmation = false
    @State private var purchaseFailureMessage: String?

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer(minLength: DesignSystem.Spacing.xl)

                commitmentBadge

                VStack(spacing: DesignSystem.Spacing.md) {
                    Text("Emergency exit")
                        .font(DesignSystem.Typography.displayTitle)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Use a fixed \(exitPrice) emergency exit, or keep the session protected.")
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, DesignSystem.Spacing.sm)

                Spacer(minLength: DesignSystem.Spacing.md)

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    if let warning = hardModeManager.patternWarning {
                        patternWarningRow(warning)
                    }

                    priceIntegrityRow
                }
                .padding(DesignSystem.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .focusGlassCard(
                    cornerRadius: DesignSystem.Radius.xl,
                    elevated: true,
                    shadowRadius: 16
                )

                actionButtons
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.bottom, DesignSystem.Spacing.xl)
            .frame(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .preferredColorScheme(.dark)
        .confirmationDialog(
            "Confirm Emergency Exit",
            isPresented: $showConfirmation,
            titleVisibility: .visible
        ) {
            Button("Pay \(exitPrice) to Exit", role: .destructive) {
                purchaseExit()
            }
            Button("Keep Focusing", role: .cancel) {}
        } message: {
            Text("You'll be charged \(exitPrice). This action cannot be undone.")
        }
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
        .interactiveDismissDisabled()
        #endif
    }

    // MARK: - Commitment Badge

    private var commitmentBadge: some View {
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
                    .trim(from: 0, to: commitmentProgress)
                    .stroke(
                        modeColor.opacity(0.92),
                        style: StrokeStyle(
                            lineWidth: DesignSystem.Sizes.timerRingStroke + 2,
                            lineCap: .round
                        )
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: DesignSystem.Spacing.xxxs) {
                    Text(formattedFocusedTime)
                        .font(DesignSystem.Typography.metricSmall)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .monospacedDigit()

                    Text("focused")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }
            }

            if remainingTime > 0 {
                Text("\(formattedRemainingTime) remaining")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            // Calm primary: stay in session (paper). Exit stays quiet secondary.
            Button {
                onCancel()
            } label: {
                Text("Keep Focusing")
            }
            .buttonStyle(FrostedButtonStyle(isProminent: true))

            Button {
                showConfirmation = true
            } label: {
                if isPurchasing {
                    ProgressView()
                        .tint(DesignSystem.Colors.accent)
                } else {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "escape")
                            .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .medium))
                        Text("Exit for \(exitPrice)")
                    }
                }
            }
            .buttonStyle(
                FrostedButtonStyle(
                    isProminent: false,
                    labelColor: DesignSystem.Colors.textTertiary,
                    borderColor: DesignSystem.Colors.borderSubtle
                )
            )
            .disabled(isPurchasing)

            // A failed exit purchase must never be silent — the user is
            // locked in a strict session and needs to know what happened.
            if let purchaseFailureMessage {
                Text(purchaseFailureMessage)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.caution)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Trust rows

    private func patternWarningRow(_ message: String) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.caution)

            Text(message)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
    }

    private var priceIntegrityRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.accentMuted)

            Text("Fixed price. No escalation.")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            Spacer(minLength: 0)
        }
    }

    // MARK: - Computed Properties

    private var commitmentProgress: Double {
        let total = focusedTime + remainingTime
        guard total > 0 else { return 0 }
        return min(1.0, focusedTime / total)
    }

    private var formattedFocusedTime: String {
        let minutes = Int(focusedTime) / 60
        let hours = minutes / 60
        let mins = minutes % 60

        if hours > 0 {
            return String(format: "%d:%02d", hours, mins)
        }
        return "\(minutes)m"
    }

    private var formattedRemainingTime: String {
        let minutes = Int(remainingTime) / 60
        let hours = minutes / 60
        let mins = minutes % 60

        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(minutes) min"
    }

    private var exitPrice: String {
        hardModeManager.config.currentExitPriceFormatted
    }

    // MARK: - Actions

    private func purchaseExit() {
        isPurchasing = true
        purchaseFailureMessage = nil

        Task { @MainActor in
            let success = await premiumManager.purchaseEmergencyExit()

            if success {
                hardModeManager.recordEmergencyExitUsed(
                    sessionId: sessionId,
                    focusedTime: focusedTime,
                    remainingTime: remainingTime
                )

                isPurchasing = false
                onConfirmExit()
            } else {
                isPurchasing = false
                purchaseFailureMessage = premiumManager.purchaseError
                    ?? "Payment didn't finish. You weren't charged — try again."
            }
        }
    }
}

#Preview {
    EmergencyExitView(
        sessionId: UUID(),
        focusedTime: 12 * 60,  // 12 minutes focused
        remainingTime: 18 * 60,  // 18 minutes remaining
        onConfirmExit: { print("Exit confirmed") },
        onCancel: { print("Cancelled") }
    )
}
