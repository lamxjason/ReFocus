import SwiftUI

/// Full-screen blocking overlay shown when a guard time is active.
struct RegretPreventionView: View {
    @StateObject private var regretManager = RegretPreventionManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var breatheScale: CGFloat = 1.0
    @State private var currentQuote: Quote = MotivationalQuotes.randomForDelay()
    @State private var quoteOpacity: Double = 1.0
    @State private var displayedRemaining: String = ""

    private let quoteChangeInterval: TimeInterval = 8

    var body: some View {
        ZStack {
            protectionGradient
                .ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer()

                protectionIcon

                headerSection

                Spacer()

                quoteSection

                Spacer()

                actionSection
            }
            .padding(DesignSystem.Spacing.lg)
        }
        .onAppear {
            startBreathingAnimation()
            startQuoteRotation()
            startRemainingTimeUpdates()
        }
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .interactiveDismissDisabled()
        #endif
    }

    // MARK: - Protection Icon

    private var protectionIcon: some View {
        ZStack {
            Circle()
                .fill(protectionColor.opacity(0.15))
                .frame(width: 150, height: 150)
                .scaleEffect(breatheScale)
                .blur(radius: 10)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                protectionColor.opacity(0.4),
                                protectionColor.opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 110, height: 110)

                Circle()
                    .strokeBorder(protectionColor.opacity(0.5), lineWidth: 2)
                    .frame(width: 110, height: 110)

                Image(systemName: regretManager.activeProtection?.icon ?? "shield")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.accent)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Text("Guard time")
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .textCase(.uppercase)

            Text(headerTitle)
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            Text(regretManager.activeProtection?.message ?? "Protection is active")
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DesignSystem.Spacing.lg)

            // Remaining time badge (for post-session)
            if !displayedRemaining.isEmpty {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "clock")
                        .font(.system(size: 12))

                    Text(displayedRemaining)
                        .font(DesignSystem.Typography.captionMedium)
                }
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .padding(.horizontal, DesignSystem.Spacing.md)
                .padding(.vertical, DesignSystem.Spacing.xs)
                .background {
                    Capsule()
                        .fill(DesignSystem.Colors.backgroundCard)
                }
                .padding(.top, DesignSystem.Spacing.xs)
            }
        }
    }

    private var headerTitle: String {
        "Blocks are on"
    }

    private var protectionColor: Color {
        DesignSystem.Colors.accentMuted
    }

    private var protectionGradient: some View {
        LinearGradient(
            colors: [
                DesignSystem.Colors.background,
                DesignSystem.Colors.backgroundSubtle,
                DesignSystem.Colors.backgroundCardHover.opacity(0.42)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Quote Section

    private var quoteSection: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            Text(currentQuote.text)
                .font(.system(size: 17, weight: .medium, design: .serif))
                .italic()
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)

            if let author = currentQuote.author {
                Text("— \(author)")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.xl)
        .opacity(quoteOpacity)
        .frame(height: 100)
    }

    // MARK: - Action Section

    private var actionSection: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            // Info text based on protection type
            infoText

            // Actions
            if isPostSessionProtection {
                // Can dismiss post-session early (but discouraged)
                Button {
                    regretManager.cancelPostSessionProtection()
                    dismiss()
                } label: {
                Text("Turn Off Guard")
            }
            .buttonStyle(.secondary)
        }

            // Acknowledge button (doesn't dismiss for time windows)
            Button {
                if isPostSessionProtection {
                    dismiss()
                }
                // For time windows, this just acknowledges but keeps protection active
            } label: {
                Text("Keep Guard On")
            }
            .buttonStyle(.primary)
        }
        .padding(.bottom, DesignSystem.Spacing.xxl)
    }

    private var infoText: some View {
        Group {
            if let protection = regretManager.activeProtection {
                switch protection.reason {
                case .timeWindow:
                    VStack(spacing: DesignSystem.Spacing.xxs) {
                        Text("This guard time is scheduled.")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textMuted)

                        if let window = regretManager.config.windows.first(where: { $0.id == protection.window.id }),
                           let endTime = window.endTime {
                            Text("Blocks stay on until \(endTime.displayString).")
                                .font(DesignSystem.Typography.captionMedium)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        }
                    }

                case .postSession:
                    Text("Blocks stay on while you come down from focus.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private var isPostSessionProtection: Bool {
        if case .postSession = regretManager.activeProtection?.reason {
            return true
        }
        return false
    }

    // MARK: - Animations

    private func startBreathingAnimation() {
        withAnimation(
            .easeInOut(duration: 4)
            .repeatForever(autoreverses: true)
        ) {
            breatheScale = 1.15
        }
    }

    private func startQuoteRotation() {
        Task { @MainActor in
            while regretManager.isProtectionActive {
                try? await Task.sleep(for: .seconds(quoteChangeInterval))
                guard regretManager.isProtectionActive else { break }

                withAnimation(.easeInOut(duration: 0.4)) {
                    quoteOpacity = 0
                }

                try? await Task.sleep(for: .milliseconds(400))
                currentQuote = MotivationalQuotes.randomForDelay()

                withAnimation(.easeInOut(duration: 0.4)) {
                    quoteOpacity = 1
                }
            }
        }
    }

    private func startRemainingTimeUpdates() {
        Task { @MainActor in
            while regretManager.isProtectionActive {
                displayedRemaining = regretManager.formattedPostSessionRemaining ?? ""
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

#Preview {
    RegretPreventionView()
}
