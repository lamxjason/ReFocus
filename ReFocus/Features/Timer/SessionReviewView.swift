import SwiftUI

/// Post-session review — calm Opal saved record, not a reward or proof console.
struct SessionReviewView: View {
    @StateObject private var reviewManager = SessionReviewManager.shared
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: ReviewField?

    let session: FocusSession?
    @State private var whatWorkedOn: String = ""
    @State private var selectedRating: Int = 3
    @State private var selectedTags: Set<String> = []
    @State private var notes: String = ""
    @State private var showingNotes = false
    @State private var runtimeProofReceiptCopiedAt: Date?

    var modeColor: Color = DesignSystem.Colors.accent

    private enum ReviewField {
        case work
        case notes
    }

    private var canSaveReview: Bool {
        isRuntimeProofTestSession ||
        !whatWorkedOn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isRuntimeProofTestSession: Bool {
        session?.modeName == "Runtime Proof Test"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                        completionCard
                        valueProofSection

                        if isRuntimeProofTestSession {
                            runtimeProofReceiptSection
                        }

                        workDescriptionSection
                        ratingSection
                        tagsSection

                        if showingNotes {
                            notesSection
                        }

                        actionButtons
                    }
                    .padding(.horizontal, DesignSystem.Spacing.lg)
                    .padding(.vertical, DesignSystem.Spacing.md)
                    .frame(maxWidth: DesignSystem.Sizes.iOSFocusedMaxWidth, alignment: .center)
                    .frame(maxWidth: .infinity)
                }
                #if os(iOS)
                .scrollDismissesKeyboard(.interactively)
                #endif
            }
            .navigationTitle("Session Summary")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") {
                        dismiss()
                    }
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
        }
        .preferredColorScheme(.dark)
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
        #endif
    }

    // MARK: - Header (Focus hero parity)

    private var completionCard: some View {
        VStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 72, height: 72)
                    .overlay {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundCard.opacity(0.62))
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                    }

                Image(systemName: session?.wasCompleted == false ? "pause.fill" : "checkmark")
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(modeColor.opacity(0.92))
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text("Focus")
                    .font(DesignSystem.Typography.label)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                    .tracking(1.2)
                    .textCase(.uppercase)

                Text(sessionDurationText)
                    .font(DesignSystem.Typography.metric)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text("Session saved")
                    .font(DesignSystem.Typography.displayHeadline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Review your focus.")
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                reviewMetric(icon: session?.wasCompleted == false ? "xmark.circle" : "checkmark.circle", title: completionMetricText)
                protectedTargetsMetric
            }
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.lg)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.xl,
            elevated: true,
            shadowRadius: 18
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Session saved. \(sessionDurationText). Review your focus.")
    }

    // MARK: - Value Proof

    private var valueProofSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "shield",
                title: SessionProtectionHonestyPlanner.reviewSectionTitle(
                    countsAsProtected: reviewCountsAsProtected
                ),
                detail: SessionProtectionHonestyPlanner.reviewSectionDetail(
                    countsAsProtected: reviewCountsAsProtected
                )
            )

            HStack(spacing: DesignSystem.Spacing.sm) {
                valueProofMetric(
                    icon: "clock",
                    value: sessionDurationText,
                    label: "focused"
                )
                valueProofMetric(
                    icon: ReFocusIconography.Setup.localApps,
                    value: "\(session?.blockedAppCount ?? 0)",
                    label: "apps"
                )
                valueProofMetric(
                    value: "\(session?.blockedWebsiteCount ?? 0)",
                    label: "sites"
                ) {
                    protectedWebsiteMetricIcon
                }
            }

            VStack(spacing: 0) {
                valueProofRow(
                    icon: "target",
                    title: session?.modeName ?? "Focus session",
                    detail: sessionOutcomeDetail,
                    status: session?.wasCompleted == false ? "Stopped" : "Complete",
                    color: session?.wasCompleted == false ? DesignSystem.Colors.caution : DesignSystem.Colors.textSecondary
                )

                valueProofDivider

                valueProofRow(
                    icon: session?.isHardMode == true ? "lock.fill" : "lock.open",
                    title: "Commitment",
                    detail: session?.isHardMode == true
                        ? "Hard Mode was on."
                        : "Easy exit was available.",
                    status: session?.isHardMode == true ? "Locked" : "Flexible",
                    color: session?.isHardMode == true ? DesignSystem.Colors.caution : DesignSystem.Colors.textMuted
                )

                valueProofDivider

                valueProofRow(
                    icon: "chart.bar",
                    title: "Activity",
                    detail: "Saved in Activity.",
                    status: "Saved",
                    color: DesignSystem.Colors.textSecondary
                )
            }
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)

            if let session, !session.blockedWebsites.isEmpty {
                FlowLayout(spacing: DesignSystem.Spacing.xs) {
                    ForEach(Array(session.blockedWebsites.prefix(6)), id: \.self) { domain in
                        protectedDomainChip(domain)
                    }

                    if session.blockedWebsites.count > 6 {
                        Text("+\(session.blockedWebsites.count - 6)")
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                            .padding(.horizontal, DesignSystem.Spacing.sm)
                            .padding(.vertical, DesignSystem.Spacing.xs)
                            .focusGlassCard(cornerRadius: DesignSystem.Radius.full)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(SessionProtectionHonestyPlanner.reviewSectionTitle(countsAsProtected: reviewCountsAsProtected)) websites: \(session.blockedWebsites.prefix(6).joined(separator: ", "))")
            }
        }
        .reviewCard()
    }

    private var valueProofDivider: some View {
        Divider()
            .overlay(DesignSystem.Colors.border.opacity(0.45))
            .padding(.leading, 48)
    }

    private var completionMetricText: String {
        session?.wasCompleted == false ? "stopped" : "complete"
    }

    private var sessionDurationText: String {
        guard let session else { return "session" }
        return session.formattedDuration
    }

    private var reviewCountsAsProtected: Bool {
        guard let session else { return false }
        return SessionProtectionHonestyPlanner.countsAsProtected(.init(session))
    }

    private var protectedTargetText: String {
        guard let session else {
            return SessionProtectionHonestyPlanner.reviewSectionTitle(countsAsProtected: false)
        }
        return SessionProtectionHonestyPlanner.reviewTargetText(
            countsAsProtected: reviewCountsAsProtected,
            appCount: session.blockedAppCount,
            websiteCount: session.blockedWebsiteCount
        )
    }

    private var protectedWebsiteDomains: [String] {
        guard let session else { return [] }
        return session.blockedWebsites
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var protectedTargetsMetric: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            protectedTargetMetricIcon

            Text(protectedTargetText)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(height: 34)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.full)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(protectedTargetText). \(protectedWebsiteDomains.prefix(3).joined(separator: ", "))")
    }

    @ViewBuilder
    private var protectedTargetMetricIcon: some View {
        if protectedWebsiteDomains.isEmpty {
            Image(systemName: "shield")
                .font(.system(size: 11, weight: .bold))
        } else {
            WebsiteFaviconStack(
                domains: protectedWebsiteDomains,
                maxVisible: 2,
                size: 18,
                spacing: -5,
                style: .compact
            )
            .frame(width: protectedWebsiteDomains.count > 1 ? 30 : 18, height: 18, alignment: .leading)
        }
    }

    @ViewBuilder
    private var protectedWebsiteMetricIcon: some View {
        if protectedWebsiteDomains.isEmpty {
            Image(systemName: ReFocusIconography.Website.policy)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(modeColor)
        } else {
            WebsiteFaviconStack(
                domains: protectedWebsiteDomains,
                maxVisible: 3,
                size: 18,
                spacing: -5,
                style: .compact
            )
            .frame(width: min(CGFloat(protectedWebsiteDomains.count), 3) * 13 + 5, height: 18, alignment: .leading)
        }
    }

    @ViewBuilder
    private var protectedWebsiteReceiptIcon: some View {
        if protectedWebsiteDomains.isEmpty {
                Image(systemName: "lock")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .frame(width: 28, height: 28)
        } else {
            WebsiteFaviconStack(
                domains: protectedWebsiteDomains,
                maxVisible: 3,
                size: 26,
                spacing: -7,
                style: .compact
            )
            .frame(width: min(CGFloat(protectedWebsiteDomains.count), 3) * 19 + 7, height: 26, alignment: .leading)
        }
    }

    private var sessionOutcomeDetail: String {
        guard let session else {
            return "This review will be attached to the completed focus session."
        }

        let planned = formatDuration(TimeInterval(session.plannedDurationSeconds))
        if session.wasCompleted {
            return "Completed \(session.formattedDuration) of planned \(planned)."
        }

        return "Recorded \(session.formattedDuration) before the planned \(planned) finish."
    }

    // MARK: - Blocking Check Summary

    private var runtimeProofReceiptSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "checkmark.circle",
                title: "Blocking check",
                detail: "Blocking check saved"
            )

            HStack(spacing: DesignSystem.Spacing.sm) {
                proofReceiptMetric(title: "Check ID", value: proofReceiptID)
                proofReceiptMetric(title: "Duration", value: proofDurationText)
                proofReceiptMetric(title: "Targets", value: "\(session.map { $0.blockedAppCount + $0.blockedWebsiteCount } ?? 0)")
            }

            VStack(spacing: 0) {
                proofReceiptRow(
                    icon: "calendar",
                    title: "Check window",
                    detail: proofReceiptWindowText,
                    status: session?.wasCompleted == false ? "Stopped" : "Complete",
                    color: session?.wasCompleted == false ? DesignSystem.Colors.caution : DesignSystem.Colors.textSecondary
                )

                valueProofDivider

                proofReceiptRow(
                    title: SessionProtectionHonestyPlanner.reviewTargetsRowTitle(
                        countsAsProtected: reviewCountsAsProtected
                    ),
                    detail: proofProtectionScopeText,
                    status: protectedTargetText,
                    color: DesignSystem.Colors.textSecondary
                ) {
                    protectedWebsiteReceiptIcon
                }

                valueProofDivider

                proofReceiptRow(
                    icon: "laptopcomputer",
                    title: "Device",
                    detail: proofDeviceScopeText,
                    status: "Session",
                    color: DesignSystem.Colors.textMuted
                )
            }
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)

            runtimeProofReceiptActionRow

            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.caution)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Test on Mac and iPhone")
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Before ReFocus calls blocking complete, test it on a signed Mac and iPhone.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(DesignSystem.Spacing.sm)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
        }
        .reviewCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Blocking check. Blocking check saved. \(proofProtectionScopeText). \(proofDeviceScopeText). Test on Mac and iPhone.")
    }

    private var proofReceiptID: String {
        guard let session else { return "Pending" }
        return String(session.id.uuidString.prefix(8)).uppercased()
    }

    private var proofDurationText: String {
        guard let session else { return "Pending" }
        return "\(formatDuration(TimeInterval(session.actualDurationSeconds ?? session.plannedDurationSeconds))) of \(formatDuration(TimeInterval(session.plannedDurationSeconds)))"
    }

    private var proofReceiptWindowText: String {
        guard let session else { return "No time saved yet." }
        let start = formatReceiptTimestamp(session.startTime)
        let end = formatReceiptTimestamp(session.endTime ?? session.startTime.addingTimeInterval(session.duration))
        return "\(start) to \(end)"
    }

    private var proofProtectionScopeText: String {
        guard let session else { return "No sites or apps saved yet." }
        let total = session.blockedAppCount + session.blockedWebsiteCount
        if total == 0 {
            return "No apps or websites were selected for this check."
        }
        return "\(session.blockedAppCount) app\(session.blockedAppCount == 1 ? "" : "s") and \(session.blockedWebsiteCount) website\(session.blockedWebsiteCount == 1 ? "" : "s") were part of this check."
    }

    private var proofDeviceScopeText: String {
        guard let session else { return "No device saved yet." }
        let deviceId = session.deviceId.trimmingCharacters(in: .whitespacesAndNewlines)
        if deviceId.isEmpty || deviceId == "local" || deviceId == "unknown-device" {
            return "Saved on this \(sessionReviewCurrentDeviceName)."
        }
        return "Saved from another device."
    }

    private var sessionReviewCurrentDeviceName: String {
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
            "Check ID: \(proofReceiptID)",
            "Status: Blocking check saved",
            "Check window: \(proofReceiptWindowText)",
            "Duration: \(proofDurationText)",
            "\(SessionProtectionHonestyPlanner.reviewTargetsRowTitle(countsAsProtected: reviewCountsAsProtected)): \(proofProtectionScopeText)",
            "Device: \(proofDeviceScopeText)",
            "Mac and iPhone test: still needed",
            "Test on a signed Mac and iPhone before claiming live Screen Time, Safari, or Network Filter blocking."
        ].joined(separator: "\n")
    }

    private var runtimeProofReviewSummary: String {
        let trimmed = whatWorkedOn.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return trimmed
        }
        if isRuntimeProofTestSession {
            return "Blocking check saved"
        }
        return trimmed
    }

    private var runtimeProofReceiptActionRow: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Button {
                    copyRuntimeProofReceipt()
                } label: {
                    proofReceiptActionLabel("Copy summary", icon: "doc.on.clipboard")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy summary")

                ShareLink(item: runtimeProofReceiptText) {
                    proofReceiptActionLabel("Share summary", icon: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Share summary")
            }

            Button {
                openRuntimeProofDiagnostics()
            } label: {
                proofReceiptActionLabel("Help", icon: "questionmark.circle", tint: DesignSystem.Colors.warning)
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
        .accessibilityElement(children: .contain)
    }

    private func proofReceiptActionLabel(_ title: String, icon: String, tint: Color = DesignSystem.Colors.accent) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))

            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 0)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(maxWidth: .infinity)
        .frame(height: 36)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func proofReceiptMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(DesignSystem.Typography.label)
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .lineLimit(1)

            Text(value)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.sm)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func proofReceiptRow(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        proofReceiptRow(title: title, detail: detail, status: status, color: color) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
        }
    }

    private func proofReceiptRow<Icon: View>(
        title: String,
        detail: String,
        status: String,
        color: Color,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            icon()

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text(status)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 14)
    }

    private func valueProofMetric(icon: String, value: String, label: String) -> some View {
        valueProofMetric(value: value, label: label) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(modeColor)
        }
    }

    private func valueProofMetric<Icon: View>(
        value: String,
        label: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                icon()
                Text(label)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            }

            Text(value)
                .font(DesignSystem.Typography.subheadline)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.sm)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func valueProofRow(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            Text(status)
                .font(DesignSystem.Typography.callout)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(status), \(detail)")
    }

    private func protectedDomainChip(_ domain: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xxs) {
            WebsiteFavicon(domain: domain, size: 16, style: .compact)

            Text(domain)
                .font(DesignSystem.Typography.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(DesignSystem.Colors.textSecondary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, DesignSystem.Spacing.xs)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.full)
    }

    // MARK: - Work Description

    private var workDescriptionSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "pencil",
                title: "Accomplishment",
                detail: isRuntimeProofTestSession ? "Optional for blocking checks." : "One line is enough."
            )

            TextField(isRuntimeProofTestSession ? "Optional note" : "What did you work on?", text: $whatWorkedOn, axis: .vertical)
                .textFieldStyle(.plain)
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(2...4)
                .focused($focusedField, equals: .work)
                .submitLabel(.done)
                .padding(DesignSystem.Spacing.md)
                .focusGlassCard(
                    cornerRadius: DesignSystem.Radius.lg,
                    selected: focusedField == .work
                )

            if !canSaveReview {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: "exclamationmark.circle")
                        .font(.system(size: 12, weight: .semibold))

                    Text("Add a short outcome to save.")
                        .font(DesignSystem.Typography.caption)
                }
                .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
        }
        .reviewCard()
    }

    // MARK: - Rating

    private var ratingSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "star.circle",
                title: "Worth it",
                detail: "Quick signal for next time."
            )

            HStack(spacing: DesignSystem.Spacing.xs) {
                ForEach(1...5, id: \.self) { rating in
                    ratingButton(rating)
                }
            }

            HStack(spacing: DesignSystem.Spacing.xs) {
                Image(systemName: ratingIcon)
                    .font(.system(size: 13, weight: .semibold))

                Text(ratingDescription)
                    .font(DesignSystem.Typography.captionMedium)
            }
            .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
        .reviewCard()
    }

    private var ratingDescription: String {
        switch selectedRating {
        case 1: return "Not worth it"
        case 2: return "Barely worth it"
        case 3: return "Useful"
        case 4: return "Productive"
        case 5: return "Deep work"
        default: return ""
        }
    }

    private var ratingIcon: String {
        switch selectedRating {
        case 1, 2: return "arrow.down.forward.circle"
        case 3: return "equal.circle"
        default: return "arrow.up.forward.circle"
        }
    }

    private func ratingButton(_ rating: Int) -> some View {
        let isSelected = selectedRating == rating
        let isFilled = rating <= selectedRating

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                selectedRating = rating
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: isFilled ? "star.fill" : "star")
                    .font(.system(size: 17, weight: .semibold))

                Text("\(rating)")
                    .font(DesignSystem.Typography.captionMedium)
            }
            .foregroundStyle(
                isFilled
                    ? DesignSystem.Colors.textPrimary
                    : DesignSystem.Colors.textTertiary
            )
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .padding(.vertical, 2)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.md,
                selected: isSelected
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Worth it rating \(rating)")
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
    }

    // MARK: - Tags

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "tag",
                title: "Work type",
                detail: "Optional."
            )

            FlowLayout(spacing: DesignSystem.Spacing.sm) {
                ForEach(SessionTag.allCases) { tag in
                    tagButton(tag)
                }
            }
        }
        .reviewCard()
    }

    private func tagButton(_ tag: SessionTag) -> some View {
        let isSelected = selectedTags.contains(tag.rawValue)

        return Button {
            withAnimation(DesignSystem.Animation.quick) {
                if isSelected {
                    selectedTags.remove(tag.rawValue)
                } else {
                    selectedTags.insert(tag.rawValue)
                }
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.xxs) {
                Image(systemName: tag.icon)
                    .font(.system(size: 12, weight: .semibold))

                Text(tag.rawValue)
                    .font(DesignSystem.Typography.captionMedium)
            }
            .foregroundStyle(isSelected ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.full,
                selected: isSelected
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(tag.rawValue) tag")
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
    }

    // MARK: - Notes

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "note.text",
                title: "Notes",
                detail: "Optional."
            )

            TextField("Additional context", text: $notes, axis: .vertical)
                .textFieldStyle(.plain)
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(3...6)
                .focused($focusedField, equals: .notes)
                .padding(DesignSystem.Spacing.md)
                .focusGlassCard(
                    cornerRadius: DesignSystem.Radius.lg,
                    selected: focusedField == .notes
                )
        }
        .reviewCard()
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            if !showingNotes {
                Button {
                    withAnimation(DesignSystem.Animation.standard) {
                        showingNotes = true
                    }
                } label: {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Add notes")
                    }
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }

            Button {
                submitReview()
            } label: {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: canSaveReview ? "checkmark" : "lock")
                        .font(.system(size: 13, weight: .semibold))

                    Text(isRuntimeProofTestSession ? "Save summary" : "Save")
                }
            }
            .buttonStyle(ColoredPrimaryButtonStyle(color: modeColor))
            .disabled(!canSaveReview)
            .opacity(canSaveReview ? 1 : 0.55)
        }
        .padding(.top, DesignSystem.Spacing.sm)
        .padding(.bottom, DesignSystem.Spacing.xl)
    }

    // MARK: - Components

    private func reviewMetric(icon: String, title: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))

            Text(title)
                .font(DesignSystem.Typography.captionMedium)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(height: 34)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.full)
    }

    private func sectionHeader(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(modeColor.opacity(0.92))
                .frame(width: 28, height: 28)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                        .fill(modeColor.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Actions

    private func submitReview() {
        reviewManager.saveReview(
            sessionId: session?.id ?? UUID(),
            whatWorkedOn: runtimeProofReviewSummary,
            worthItRating: selectedRating,
            tags: Array(selectedTags),
            notes: notes.isEmpty ? nil : notes
        )
        dismiss()
    }

    private func copyRuntimeProofReceipt() {
        copyToPasteboard(runtimeProofReceiptText)
        runtimeProofReceiptCopiedAt = Date()
    }

    private func openRuntimeProofDiagnostics() {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: "settings",
                    ReFocusDeepLinkKey.screen: "protection-diagnostics"
                ]
            )
        }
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

    private func formatReceiptTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    SessionReviewView(
        session: FocusSession(
            userId: UUID(),
            deviceId: "preview",
            plannedDurationSeconds: 25 * 60,
            actualDurationSeconds: 25 * 60,
            wasCompleted: true,
            blockedWebsiteCount: 3,
            blockedAppCount: 5,
            blockedWebsites: ["youtube.com", "x.com", "reddit.com"],
            modeName: "Deep Work",
            isHardMode: true
        )
    )
}

private extension View {
    func reviewCard() -> some View {
        self
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.xl,
                elevated: false,
                shadowRadius: 12
            )
    }
}
