import SwiftUI

/// Post-session review prompt - "What did you work on?" + "Was it worth it?"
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
                    .padding(DesignSystem.Spacing.lg)
                    .frame(maxWidth: 620, alignment: .center)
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
        .preferredColorScheme(.light)
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        #endif
    }

    // MARK: - Header

    private var completionCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    Text("Focus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)

                    Text("Session saved")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.76)

                    Text("Review your focus.")
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer(minLength: DesignSystem.Spacing.md)

                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .frame(width: 60, height: 60)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                            .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                    }
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                reviewMetric(icon: session?.wasCompleted == false ? "xmark.circle" : "checkmark.circle", title: completionMetricText)
                reviewMetric(icon: "clock", title: sessionDurationText)
                protectedTargetsMetric
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .fill(
                    LinearGradient(
                        colors: [
                            DesignSystem.Colors.backgroundElevated,
                            DesignSystem.Colors.background
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    // MARK: - Value Proof

    private var valueProofSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            sectionHeader(
                icon: "shield",
                title: "Protected",
                detail: "Sites and apps stayed out of the way."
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

            VStack(spacing: DesignSystem.Spacing.xs) {
                valueProofRow(
                    icon: "target",
                    title: session?.modeName ?? "Focus session",
                    detail: sessionOutcomeDetail,
                    status: session?.wasCompleted == false ? "Stopped" : "Complete",
                    color: session?.wasCompleted == false ? DesignSystem.Colors.warning : DesignSystem.Colors.success
                )

                valueProofRow(
                    icon: session?.isHardMode == true ? "lock.fill" : "lock.open",
                    title: "Commitment",
                    detail: session?.isHardMode == true
                        ? "Hard Mode was on."
                        : "Easy exit was available.",
                    status: session?.isHardMode == true ? "Locked" : "Flexible",
                    color: session?.isHardMode == true ? DesignSystem.Colors.accent : DesignSystem.Colors.textMuted
                )

                valueProofRow(
                    icon: "chart.bar",
                    title: "Activity",
                    detail: "Saved in Activity.",
                    status: "Saved",
                    color: DesignSystem.Colors.success
                )
            }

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
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.backgroundElevated)
                            }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Protected websites: \(session.blockedWebsites.prefix(6).joined(separator: ", "))")
            }
        }
        .reviewCard()
    }

    private var completionMetricText: String {
        session?.wasCompleted == false ? "stopped" : "complete"
    }

    private var sessionDurationText: String {
        guard let session else { return "session" }
        return session.formattedDuration
    }

    private var protectedTargetText: String {
        guard let session else { return "Protected" }
        let count = session.blockedAppCount + session.blockedWebsiteCount
        if count == 0 {
            return "No blockers"
        }
        return "\(count) protected"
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
                .font(.system(size: 12, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(height: 34)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .overlay {
            Capsule()
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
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
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 26, height: 26)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(DesignSystem.Colors.accent.opacity(0.12))
                }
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
            HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.success)
                    .frame(width: 32, height: 32)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                            .fill(DesignSystem.Colors.success.opacity(0.12))
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Blocking check")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Blocking check saved")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("Saved")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.success)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.success.opacity(0.12))
                    }
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                proofReceiptMetric(title: "Check ID", value: proofReceiptID)
                proofReceiptMetric(title: "Duration", value: proofDurationText)
                proofReceiptMetric(title: "Targets", value: "\(session.map { $0.blockedAppCount + $0.blockedWebsiteCount } ?? 0)")
            }

            VStack(spacing: DesignSystem.Spacing.xs) {
                proofReceiptRow(
                    icon: "calendar",
                    title: "Check window",
                    detail: proofReceiptWindowText,
                    status: session?.wasCompleted == false ? "Stopped" : "Complete",
                    color: session?.wasCompleted == false ? DesignSystem.Colors.warning : DesignSystem.Colors.success
                )

                proofReceiptRow(
                    title: "Protected targets",
                    detail: proofProtectionScopeText,
                    status: protectedTargetText,
                    color: DesignSystem.Colors.accent
                ) {
                    protectedWebsiteReceiptIcon
                }

                proofReceiptRow(
                    icon: "laptopcomputer",
                    title: "Device",
                    detail: proofDeviceScopeText,
                    status: "Session",
                    color: DesignSystem.Colors.textMuted
                )
            }

            runtimeProofReceiptActionRow

            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.warning)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Test on Mac and iPhone")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Before ReFocus calls blocking complete, test it on a signed Mac and iPhone.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(DesignSystem.Colors.warning.opacity(0.10))
            }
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
            "Protected sites and apps: \(proofProtectionScopeText)",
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
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(tint.opacity(0.10))
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(tint.opacity(0.22), lineWidth: 1)
        }
    }

    private func proofReceiptMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .lineLimit(1)

            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private func proofReceiptRow(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        proofReceiptRow(title: title, detail: detail, status: status, color: color) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 26, height: 26)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.12))
                }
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

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background {
                    Capsule()
                        .fill(color.opacity(0.12))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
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
            icon()

            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundElevated)
        }
    }

    private func valueProofRow(icon: String, title: String, detail: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 26, height: 26)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background {
                    Capsule()
                        .fill(color.opacity(0.12))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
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
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            Capsule()
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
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
                .padding(DesignSystem.Spacing.lg)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                        .strokeBorder(
                            focusedField == .work ? modeColor.opacity(0.6) : DesignSystem.Colors.border,
                            lineWidth: 1
                        )
                }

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
            .foregroundStyle(ratingColor(for: selectedRating))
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

    private func ratingColor(for rating: Int) -> Color {
        switch rating {
        case 1, 2: return DesignSystem.Colors.destructive
        case 3: return DesignSystem.Colors.warning
        case 4, 5: return DesignSystem.Colors.success
        default: return DesignSystem.Colors.textMuted
        }
    }

    private var ratingIcon: String {
        switch selectedRating {
        case 1, 2: return "arrow.down.forward.circle.fill"
        case 3: return "equal.circle.fill"
        default: return "arrow.up.forward.circle.fill"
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
                    .font(.system(size: 17, weight: .bold))

                Text("\(rating)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .foregroundStyle(isSelected ? .white : (isFilled ? ratingColor(for: selectedRating) : DesignSystem.Colors.textTertiary))
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isSelected ? ratingColor(for: selectedRating) : DesignSystem.Colors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(isSelected ? Color.clear : DesignSystem.Colors.border, lineWidth: 1)
            }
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
                    .font(.system(size: 12))

                Text(tag.rawValue)
                    .font(DesignSystem.Typography.caption)
            }
            .foregroundStyle(isSelected ? .white : DesignSystem.Colors.textSecondary)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .background {
                Capsule()
                    .fill(isSelected ? modeColor : DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                if !isSelected {
                    Capsule()
                        .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
                }
            }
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
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                        .fill(DesignSystem.Colors.backgroundElevated)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                        .strokeBorder(
                            focusedField == .notes ? modeColor.opacity(0.6) : DesignSystem.Colors.border,
                            lineWidth: 1
                        )
                }
        }
        .reviewCard()
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            if !showingNotes {
                Button {
                    withAnimation {
                        showingNotes = true
                    }
                } label: {
                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: "plus")
                            .font(.system(size: 12))
                        Text("Add notes")
                    }
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }

            Button {
                submitReview()
            } label: {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Image(systemName: canSaveReview ? "checkmark" : "lock")
                        .font(.system(size: 13, weight: .bold))

                    Text(isRuntimeProofTestSession ? "Save summary" : "Save")
                }
            }
            .buttonStyle(ColoredPrimaryButtonStyle(color: modeColor))
            .disabled(!canSaveReview)
            .opacity(canSaveReview ? 1 : 0.55)
        }
        .padding(.top, DesignSystem.Spacing.md)
        .padding(.bottom, DesignSystem.Spacing.xxl)
    }

    // MARK: - Components

    private func reviewMetric(icon: String, title: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))

            Text(title)
                .font(.system(size: 12, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(DesignSystem.Colors.textPrimary)
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .frame(height: 34)
        .background {
            Capsule()
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
        .overlay {
            Capsule()
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }

    private func sectionHeader(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(modeColor)
                .frame(width: 30, height: 30)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                        .fill(modeColor.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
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
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
    }
}
