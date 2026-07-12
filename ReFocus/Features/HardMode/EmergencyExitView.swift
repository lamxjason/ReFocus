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

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    DesignSystem.Colors.background,
                    DesignSystem.Colors.backgroundSubtle
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer()

                // Commitment badge
                commitmentBadge

                // Main message
                VStack(spacing: DesignSystem.Spacing.md) {
                    Text("Emergency Exit")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Use a fixed \(exitPrice) emergency exit, or keep the session protected.")
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }

                Spacer()

                // Pattern warning (if applicable)
                if let warning = hardModeManager.patternWarning {
                    patternWarningBadge(warning)
                }

                priceIntegrityBadge

                // Action buttons
                actionButtons
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.bottom, DesignSystem.Spacing.xl)
        }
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
        #endif
    }

    // MARK: - Commitment Badge

    private var commitmentBadge: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            ZStack {
                Circle()
                    .stroke(DesignSystem.Colors.timerRingBackground, lineWidth: 6)
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: commitmentProgress)
                    .stroke(
                        modeColor,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text(formattedFocusedTime)
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .monospacedDigit()

                    Text("focused")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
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
                            .font(.system(size: 14))
                        Text("Exit for \(exitPrice)")
                    }
                }
            }
            .buttonStyle(FrostedButtonStyle(isProminent: false))
            .disabled(isPurchasing)
        }
    }

    // MARK: - Pattern Warning

    private func patternWarningBadge(_ message: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12))
                .foregroundStyle(DesignSystem.Colors.caution)

            Text(message)
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.caution)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.caution.opacity(0.1))
        }
    }

    // MARK: - Price Integrity Badge

    private var priceIntegrityBadge: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 12))
                .foregroundStyle(DesignSystem.Colors.accent)

            Text("Fixed price. No escalation.")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundCard)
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
        // Use escalating price from config
        return hardModeManager.config.currentExitPriceFormatted
    }

    // MARK: - Actions

    private func purchaseExit() {
        isPurchasing = true

        Task { @MainActor in
            let success = await premiumManager.purchaseEmergencyExit()

            if success {
                // Record the exit usage
                hardModeManager.recordEmergencyExitUsed(
                    sessionId: sessionId,
                    focusedTime: focusedTime,
                    remainingTime: remainingTime
                )

                isPurchasing = false
                onConfirmExit()
            } else {
                isPurchasing = false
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
