import SwiftUI

/// Settings view for configuring Strict Mode with commitment-based emergency exit
struct HardModeSettingsView: View {
    @StateObject private var hardModeManager = HardModeManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Emergency exit")
                            .font(DesignSystem.Typography.timerSmall)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(1)

                        Text("Used when a Focus is locked.")
                            .font(DesignSystem.Typography.callout)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .padding(.top, DesignSystem.Spacing.sm)

                        commitmentTimeSection
                            .padding(.top, DesignSystem.Spacing.xl)

                        commitmentReceiptSection
                            .padding(.top, DesignSystem.Spacing.xl)

                        if !hardModeManager.exitHistory.isEmpty {
                            historySection
                                .padding(.top, DesignSystem.Spacing.xl)
                        }
                    }
                    .padding(.horizontal, DesignSystem.Spacing.lg)
                    .padding(.vertical, DesignSystem.Spacing.lg)
                    .frame(maxWidth: DesignSystem.Sizes.iOSReadableMaxWidth)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle("")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
            #if os(iOS)
            .presentationBackground(DesignSystem.Colors.background)
            #endif
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Commitment Time Section

    private var commitmentTimeSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                Text("Focus lock")
                    .sectionHeader()

                Text("Choose when a fixed exit becomes available.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }

            // Focus-craft picker: one glass card per tier (selected elevates), not a flat divider stack.
            VStack(spacing: DesignSystem.Spacing.md) {
                ForEach(CommitmentTier.allCases) { tier in
                    commitmentTierRow(tier)
                }
            }

            Text("How long you must focus before emergency exit becomes available. Choose 'Never' for fully locked sessions.")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func commitmentTierRow(_ tier: CommitmentTier) -> some View {
        let isSelected = hardModeManager.config.minimumCommitmentMinutes == tier.rawValue

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                hardModeManager.config.minimumCommitmentMinutes = tier.rawValue
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: commitmentTierIcon(tier))
                    .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .semibold))
                    .foregroundStyle(
                        isSelected
                            ? DesignSystem.Colors.accent.opacity(0.92)
                            : DesignSystem.Colors.textTertiary
                    )
                    .frame(width: 40, height: 40)
                    .background {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .overlay {
                                Circle()
                                    .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
                            }
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(
                                isSelected
                                    ? DesignSystem.Colors.accent.opacity(0.35)
                                    : DesignSystem.Colors.borderSubtle,
                                lineWidth: 1
                            )
                    }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Text(tier.displayName)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.9)

                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
                                .accessibilityHidden(true)
                        }
                    }

                    Text(calmTierDescription(tier))
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.vertical, DesignSystem.Spacing.md)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.lg,
                elevated: isSelected,
                selected: isSelected,
                shadowRadius: isSelected ? 14 : 0
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(tier.displayName). \(calmTierDescription(tier))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func commitmentTierIcon(_ tier: CommitmentTier) -> String {
        switch tier {
        case .fiveMinutes: return "timer"
        case .tenMinutes: return "hourglass"
        case .fifteenMinutes: return "clock.fill"
        case .noExit: return "lock.fill"
        }
    }

    private func calmTierDescription(_ tier: CommitmentTier) -> String {
        switch tier {
        case .fiveMinutes:
            return "Exit available after 5 minutes of focus"
        case .tenMinutes:
            return "Exit available after 10 minutes of focus"
        case .fifteenMinutes:
            return "Exit available after 15 minutes of focus"
        case .noExit:
            return "Session completes on its own — no early exit"
        }
    }

    // MARK: - Commitment Receipt Section

    private var commitmentReceiptSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Lock summary")
                .sectionHeader()

            VStack(spacing: 0) {
                receiptRow(
                    icon: "lock.fill",
                    title: "Minimum lock",
                    detail: hardModeManager.config.minimumCommitmentMinutes == 0
                        ? "No early exit; the session completes naturally."
                        : "\(hardModeManager.config.minimumCommitmentMinutes) minutes before exit is available.",
                    value: hardModeManager.config.minimumCommitmentMinutes == 0
                        ? "Full session"
                        : "\(hardModeManager.config.minimumCommitmentMinutes)m",
                    showsDivider: true
                )

                receiptRow(
                    icon: "creditcard",
                    title: "Fixed $1.99 exit",
                    detail: "Same purchase every time.",
                    value: hardModeManager.config.currentExitPriceFormatted,
                    showsDivider: true
                )

                receiptRow(
                    icon: "checkmark.shield",
                    title: "No price escalation",
                    detail: "Exits are recorded for reflection and support, not used to raise the price.",
                    value: "\(hardModeManager.config.exitsUsedThisMonth) this month",
                    showsDivider: false
                )
            }
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.xl,
                elevated: true,
                shadowRadius: 16
            )
        }
    }

    private func receiptRow(
        icon: String,
        title: String,
        detail: String,
        value: String,
        showsDivider: Bool
    ) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                Image(systemName: icon)
                    .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accentMuted)
                    .frame(width: 28, height: 28)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                            .fill(DesignSystem.Colors.backgroundElevated.opacity(0.9))
                    }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                    Text(title)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(detail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text(value)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.vertical, DesignSystem.Spacing.md)

            if showsDivider {
                // Calm hairline — quiet, inset past the icon column.
                Divider()
                    .overlay(DesignSystem.Colors.borderSubtle.opacity(0.55))
                    .padding(.leading, DesignSystem.Spacing.lg + 28 + DesignSystem.Spacing.md)
            }
        }
    }

    // MARK: - History Section

    private var recentExitHistory: [OverrideRecord] {
        Array(
            hardModeManager.exitHistory
                .sorted { $0.overrideTime > $1.overrideTime }
                .prefix(8)
        )
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                    Text("Exit history")
                        .sectionHeader()

                    Text("Quiet record for reflection — not a scoreboard.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                if !hardModeManager.exitHistory.isEmpty {
                    Button("Clear") {
                        hardModeManager.clearHistory()
                    }
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .buttonStyle(.plain)
                }
            }

            if let warning = hardModeManager.patternWarning {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.caution)
                        .frame(width: 28, height: 28)

                    Text(warning)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(DesignSystem.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 12)
            }

            VStack(spacing: DesignSystem.Spacing.md) {
                historyStatRow(
                    label: "Total emergency exits",
                    value: "\(hardModeManager.exitHistory.count)"
                )

                if let avgRating = hardModeManager.averageRegretRating {
                    historyStatRow(
                        label: "Average rating",
                        value: String(format: "%.1f/5", avgRating)
                    )
                }

                if let regretPct = hardModeManager.regretPercentage {
                    historyStatRow(
                        label: "Regretted",
                        value: "\(Int(regretPct))%"
                    )
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.xl,
                elevated: true,
                shadowRadius: 16
            )

            // Per-exit rows — same Focus list craft as routines (individual glass cards).
            VStack(spacing: DesignSystem.Spacing.md) {
                ForEach(recentExitHistory) { record in
                    historyExitRow(record)
                }
            }
        }
    }

    private func historyStatRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            Spacer()

            Text(value)
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
    }

    private func historyExitRow(_ record: OverrideRecord) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            Image(systemName: "arrow.uturn.backward.circle.fill")
                .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent.opacity(0.88))
                .frame(width: 40, height: 40)
                .background {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Circle()
                                .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
                        }
                }
                .overlay {
                    Circle()
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxxs) {
                Text(historyExitDateLabel(record.overrideTime))
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(historyExitDetailLabel(record))
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text(formattedExitPrice(record.purchaseAmount))
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "Exit on \(historyExitDateLabel(record.overrideTime)). \(historyExitDetailLabel(record)). \(formattedExitPrice(record.purchaseAmount))"
        )
    }

    private func historyExitDateLabel(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func historyExitDetailLabel(_ record: OverrideRecord) -> String {
        var parts = ["Focused \(record.focusedTimeFormatted)"]
        if let rating = record.regretRating {
            parts.append("Rated \(rating)/5")
        } else if record.shouldPromptForFeedback {
            parts.append("Reflection pending")
        }
        return parts.joined(separator: " · ")
    }

    private func formattedExitPrice(_ amount: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: amount as NSDecimalNumber) ?? "$\(amount)"
    }
}

#Preview {
    HardModeSettingsView()
}
