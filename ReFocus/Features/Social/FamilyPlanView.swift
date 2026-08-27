import SwiftUI

struct FamilyPlanView: View {
    @StateObject private var familyManager = FamilyManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var blockEnforcementManager = BlockEnforcementManager.shared
    @State private var showingCreateFamily = false
    @State private var showingJoinFamily = false
    @State private var showingPaywall = false
    @State private var showingLockRequest = false
    @State private var selectedMemberForLock: FamilyMember?
    @State private var errorMessage: String?
    @State private var showingError = false

    private var scrollBottomPadding: CGFloat {
        #if os(iOS)
        220
        #else
        DesignSystem.Spacing.lg
        #endif
    }

    private var familyActionBottomPadding: CGFloat {
        #if os(iOS)
        92
        #else
        DesignSystem.Spacing.sm
        #endif
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    if familyManager.isLoading {
                        SocialLoadingState(
                            title: "Loading family locks",
                            message: "Checking private group and locks."
                        )
                    } else if let group = familyManager.familyGroup {
                        familyDashboard(group)
                    } else {
                        notInFamilyView
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.vertical, DesignSystem.Spacing.lg)
                .padding(.bottom, scrollBottomPadding)
                .refocusReadablePage()
            }
        }
        .navigationTitle("Family locks")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .preferredColorScheme(.dark)
        .safeAreaInset(edge: .bottom) {
            if !familyManager.isLoading && familyManager.familyGroup == nil {
                familyActions
                    .padding(.horizontal, DesignSystem.Spacing.lg)
                    .padding(.top, DesignSystem.Spacing.sm)
                    .padding(.bottom, familyActionBottomPadding)
                    .background {
                        DesignSystem.Colors.background
                            .opacity(0.94)
                            .background(.ultraThinMaterial)
                            .ignoresSafeArea(edges: .bottom)
                    }
            }
        }
        .task {
            await familyManager.fetchFamilyGroup()
            if familyManager.isInFamily {
                await familyManager.subscribe()
            }
        }
        .onDisappear {
            Task {
                await familyManager.unsubscribe()
            }
        }
        .sheet(isPresented: $showingCreateFamily) {
            CreateFamilyGroupSheet(
                onNeedPremium: {
                    showingCreateFamily = false
                    showingPaywall = true
                },
                onError: { message in
                    errorMessage = message
                    showingError = true
                }
            )
        }
        .sheet(isPresented: $showingJoinFamily) {
            JoinFamilyGroupSheet(
                onError: { message in
                    errorMessage = message
                    showingError = true
                }
            )
        }
        .sheet(isPresented: $showingLockRequest) {
            if let member = selectedMemberForLock {
                LockRequestSheet(member: member)
            }
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Something went wrong")
        }
    }

    // MARK: - Not In Family View

    private var notInFamilyView: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            SocialHeroCard(
                icon: "lock.shield",
                eyebrow: "Private protection",
                title: "Family locks",
                subtitle: "Private help when someone asks to stay blocked. No rankings, challenges, or public feed."
            ) {
                SocialMetricPill(
                    icon: "checkmark.seal",
                    value: premiumManager.isPremium ? "Premium" : "Plan",
                    label: premiumManager.isPremium ? "ready" : "needed"
                )
                SocialMetricPill(icon: "lock", value: "consent", label: "first")
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                SocialSectionHeader(title: "How it works", detail: "Calm and private")

                familyTrustRow(
                    icon: "lock.shield.fill",
                    title: "Lock with consent",
                    description: "Trusted members can request a bounded focus lock only when help is needed."
                )

                familyTrustRow(
                    icon: "person.2",
                    title: "Private group",
                    description: "Invite by code. No public profile, leaderboard, or feed."
                )

                familyTrustRow(
                    icon: "checkmark.seal",
                    title: "Protection updates",
                    description: "Activity stays about sessions and locks, not achievements or points."
                )
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)
        }
    }

    private var familyActions: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            Button {
                if premiumManager.isPremium {
                    showingCreateFamily = true
                } else {
                    showingPaywall = true
                }
            } label: {
                Text(premiumManager.isPremium ? "Create group" : "See plan")
                    .font(DesignSystem.Typography.button)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignSystem.Spacing.md)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)

            Button {
                showingJoinFamily = true
            } label: {
                Text("Join with code")
                    .font(DesignSystem.Typography.button)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignSystem.Spacing.md)
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .strokeBorder(DesignSystem.Colors.accent.opacity(0.45), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
        }
    }

    private func familyTrustRow(icon: String, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 34, height: 34)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                        .fill(DesignSystem.Colors.accentSubtle)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(description)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Family Dashboard

    private func familyDashboard(_ group: FamilyGroup) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            familyHeaderCard(group)

            if !familyManager.pendingLocks.isEmpty {
                pendingLocksSection
            }

            if !familyManager.activeLocks.isEmpty {
                activeLocksSection
            }

            membersSection(group)

            if !familyManager.activityFeed.isEmpty {
                activityFeedSection
            }

            if !familyManager.isOwner {
                Button(role: .destructive) {
                    Task { @MainActor in
                        do {
                            try await familyManager.leaveFamily()
                        } catch {
                            errorMessage = error.localizedDescription
                            showingError = true
                        }
                    }
                } label: {
                    Text("Leave group")
                        .font(DesignSystem.Typography.bodyMedium)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignSystem.Spacing.md)
                        .foregroundStyle(DesignSystem.Colors.destructive.opacity(0.78))
                        .background {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .fill(DesignSystem.Colors.destructive.opacity(0.1))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .strokeBorder(DesignSystem.Colors.destructive.opacity(0.28), lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .padding(.top, DesignSystem.Spacing.xs)
            }
        }
    }

    private func familyHeaderCard(_ group: FamilyGroup) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.name)
                        .font(DesignSystem.Typography.title)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("\(group.memberCount)/5 members")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 4) {
                    Text("Invite code")
                        .font(DesignSystem.Typography.label)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                    Text(group.inviteCode)
                        .font(.system(.title3, design: .monospaced).weight(.semibold))
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                SocialMetricPill(icon: "lock.badge.clock", value: "\(familyManager.pendingLocks.count)", label: "pending")
                SocialMetricPill(
                    icon: "lock.fill",
                    value: "\(familyManager.activeLocks.count)",
                    label: ContextApplyHonestyPlanner.familyLockMetricLabel(
                        deviceApplied: blockEnforcementManager.isFamilyLockActive
                    )
                )
            }

            Button {
                #if os(iOS)
                UIPasteboard.general.string = group.inviteCode
                #else
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(group.inviteCode, forType: .string)
                #endif
            } label: {
                Label("Copy invite code", systemImage: "doc.on.doc")
                    .font(DesignSystem.Typography.buttonSmall)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignSystem.Spacing.sm)
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.accentSubtle)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Copy invite code")
        }
        .padding(DesignSystem.Spacing.lg)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)
    }

    private var pendingLocksSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SocialSectionHeader(title: "Pending requests", detail: "\(familyManager.pendingLocks.count)")

            ForEach(familyManager.pendingLocks) { lock in
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                        Image(systemName: "lock.badge.clock")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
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

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("\(lock.requesterName) wants you to focus")
                                .font(DesignSystem.Typography.bodyMedium)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)

                            Text("\(lock.durationMinutes) minute lock")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)

                            if let reason = lock.reason, !reason.isEmpty {
                                Text("“\(reason)”")
                                    .font(DesignSystem.Typography.caption)
                                    .foregroundStyle(DesignSystem.Colors.textMuted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        Spacer(minLength: 0)

                        SocialStatusBadge(text: "Pending", color: DesignSystem.Colors.warning)
                    }

                    HStack(spacing: DesignSystem.Spacing.sm) {
                        Button {
                            Task { @MainActor in
                                do {
                                    try await familyManager.respondToLock(lock.id, approve: false)
                                } catch {
                                    errorMessage = error.localizedDescription
                                    showingError = true
                                }
                            }
                        } label: {
                            Text("Decline")
                                .font(DesignSystem.Typography.buttonSmall)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, DesignSystem.Spacing.sm)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .background {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                        .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
                                }
                                .overlay {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Decline lock request")

                        Button {
                            Task { @MainActor in
                                do {
                                    try await familyManager.respondToLock(lock.id, approve: true)
                                } catch {
                                    errorMessage = error.localizedDescription
                                    showingError = true
                                }
                            }
                        } label: {
                            Text("Approve")
                                .font(DesignSystem.Typography.buttonSmall)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, DesignSystem.Spacing.sm)
                                .foregroundStyle(DesignSystem.Colors.background)
                                .background {
                                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                        .fill(DesignSystem.Colors.accent)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Approve lock request")
                    }
                }
                .padding(DesignSystem.Spacing.lg)
                .focusGlassCard(
                    cornerRadius: DesignSystem.Radius.lg,
                    elevated: true,
                    shadowRadius: 12
                )
            }
        }
    }

    private var activeLocksSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SocialSectionHeader(
                title: ContextApplyHonestyPlanner.familyLockSectionTitle(
                    deviceApplied: blockEnforcementManager.isFamilyLockActive
                ),
                detail: "\(familyManager.activeLocks.count)"
            )

            ForEach(familyManager.activeLocks) { lock in
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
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
                                .strokeBorder(DesignSystem.Colors.accent.opacity(0.28), lineWidth: 1)
                        }

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        Text(
                            ContextApplyHonestyPlanner.familyLockRequesterLine(
                                name: lock.requesterName,
                                deviceApplied: blockEnforcementManager.isFamilyLockActive
                            )
                        )
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        if let expires = lock.expiresAt {
                            Text("Expires \(expires, style: .relative)")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        } else {
                            Text("\(lock.durationMinutes) minute lock")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        }

                        if let reason = lock.reason, !reason.isEmpty {
                            Text("“\(reason)”")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textMuted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Spacer(minLength: 0)

                    SocialStatusBadge(
                        text: ContextApplyHonestyPlanner.familyLockBadge(
                            deviceApplied: blockEnforcementManager.isFamilyLockActive
                        ),
                        color: blockEnforcementManager.isFamilyLockActive
                            ? DesignSystem.Colors.accent
                            : DesignSystem.Colors.warning
                    )
                }
                .padding(DesignSystem.Spacing.lg)
                .focusGlassCard(
                    cornerRadius: DesignSystem.Radius.lg,
                    elevated: true,
                    selected: blockEnforcementManager.isFamilyLockActive,
                    shadowRadius: blockEnforcementManager.isFamilyLockActive ? 14 : 0
                )
            }
        }
    }

    private func membersSection(_ group: FamilyGroup) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SocialSectionHeader(title: "Members", detail: "\(group.memberCount) people")

            ForEach(group.members) { member in
                FamilyMemberRowView(
                    member: member,
                    isCurrentUser: member.oderId == familyManager.currentMember?.oderId,
                    onRequestLock: {
                        selectedMemberForLock = member
                        showingLockRequest = true
                    }
                )
            }
        }
    }

    private var activityFeedSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SocialSectionHeader(title: "Recent updates", detail: nil)

            VStack(spacing: 0) {
                ForEach(Array(familyManager.activityFeed.prefix(10).enumerated()), id: \.element.id) { index, activity in
                    HStack(spacing: DesignSystem.Spacing.md) {
                        activityIcon(for: activity.activityType)
                            .frame(width: 32, height: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(activity.username) \(activity.description)")
                                .font(DesignSystem.Typography.subheadline)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                            Text(activity.createdAt, style: .relative)
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textMuted)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, DesignSystem.Spacing.sm)

                    if index < min(familyManager.activityFeed.count, 10) - 1 {
                        Divider()
                            .background(DesignSystem.Colors.borderSubtle)
                    }
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
        }
    }

    private func activityIcon(for type: FamilyActivity.ActivityType) -> some View {
        let icon: String = {
            switch type {
            case .sessionCompleted, .levelUp, .achievementUnlocked: return "checkmark.circle"
            case .streakMilestone: return "calendar"
            case .memberJoined: return "person.badge.plus"
            case .lockRequested: return "lock.badge.clock"
            case .lockApproved: return "lock"
            }
        }()

        return Image(systemName: icon)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(DesignSystem.Colors.textSecondary)
            .frame(width: 32, height: 32)
            .background {
                Circle()
                    .fill(DesignSystem.Colors.backgroundElevated)
            }
    }

}

// MARK: - Member Row

struct FamilyMemberRowView: View {
    let member: FamilyMember
    let isCurrentUser: Bool
    let onRequestLock: () -> Void

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            SocialAvatarView(
                username: member.username,
                isHighlighted: isCurrentUser || member.role == .owner,
                size: 48
            )

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Text(member.username)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    if member.role == .owner {
                        SocialStatusBadge(text: "Owner", color: DesignSystem.Colors.accent)
                    }

                    if isCurrentUser {
                        SocialStatusBadge(text: "You", color: DesignSystem.Colors.textSecondary)
                    }
                }

                Label(member.focusTimeFormatted, systemImage: "clock")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer(minLength: 0)

            if !isCurrentUser {
                Button(action: onRequestLock) {
                    Image(systemName: "lock.badge.clock")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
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
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Request lock for \(member.username)")
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md, elevated: true)
    }
}

// MARK: - Create Family Group Sheet

/// Calm Opal create surface — Premium owner gate, never PRO.
struct CreateFamilyGroupSheet: View {
    let onNeedPremium: () -> Void
    let onError: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var familyManager = FamilyManager.shared
    @StateObject private var premiumManager = PremiumManager.shared

    @State private var familyName = ""
    @State private var isSubmitting = false

    private var trimmedName: String {
        familyName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canCreate: Bool {
        !trimmedName.isEmpty && !isSubmitting
    }

    var body: some View {
        #if os(iOS)
        sheetContent
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(DesignSystem.Colors.background)
            .preferredColorScheme(.dark)
        #else
        sheetContent
            .frame(width: 440, height: 420)
            .preferredColorScheme(.dark)
        #endif
    }

    private var sheetContent: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                HStack {
                    Spacer(minLength: 0)
                    Button("Not now") { dismiss() }
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .buttonStyle(.plain)
                }

                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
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

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        Text("Create a private group")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Trusted locks by invite code. Premium is required for the group owner.")
                            .font(DesignSystem.Typography.callout)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    Text("Group name")
                        .font(DesignSystem.Typography.label)
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    TextField("e.g. Home focus", text: $familyName)
                        .font(DesignSystem.Typography.body)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .padding(DesignSystem.Spacing.md)
                        .background {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                        }
                        #if os(iOS)
                        .textInputAutocapitalization(.words)
                        #endif

                    HStack(spacing: DesignSystem.Spacing.xs) {
                        Image(systemName: premiumManager.isPremium ? "checkmark.seal.fill" : "seal")
                            .font(.system(size: 12, weight: .semibold))
                        Text(premiumManager.isPremium ? "Premium ready" : "Premium needed to create")
                            .font(DesignSystem.Typography.caption)
                    }
                    .foregroundStyle(
                        premiumManager.isPremium
                            ? DesignSystem.Colors.accent
                            : DesignSystem.Colors.textMuted
                    )
                }
                .padding(DesignSystem.Spacing.lg)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)

                VStack(spacing: DesignSystem.Spacing.sm) {
                    Button {
                        createGroup()
                    } label: {
                        Text(isSubmitting ? "Creating…" : (premiumManager.isPremium ? "Create group" : "See plan"))
                    }
                    .buttonStyle(.primary)
                    .disabled(premiumManager.isPremium ? !canCreate : isSubmitting)

                    Button("Cancel") { dismiss() }
                        .buttonStyle(.secondary)
                        .disabled(isSubmitting)
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.xl,
                elevated: true,
                shadowRadius: 16
            )
            .padding(DesignSystem.Spacing.md)
        }
    }

    private func createGroup() {
        guard premiumManager.isPremium else {
            onNeedPremium()
            return
        }
        guard canCreate else { return }

        isSubmitting = true
        Task { @MainActor in
            do {
                _ = try await familyManager.createFamilyGroup(name: trimmedName)
                dismiss()
            } catch {
                isSubmitting = false
                onError(error.localizedDescription)
            }
        }
    }
}

// MARK: - Join Family Group Sheet

/// Calm Opal invite-code join — private, no rankings.
struct JoinFamilyGroupSheet: View {
    let onError: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var familyManager = FamilyManager.shared

    @State private var joinCode = ""
    @State private var isSubmitting = false

    private var trimmedCode: String {
        joinCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private var canJoin: Bool {
        !trimmedCode.isEmpty && !isSubmitting
    }

    var body: some View {
        #if os(iOS)
        sheetContent
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(DesignSystem.Colors.background)
            .preferredColorScheme(.dark)
        #else
        sheetContent
            .frame(width: 440, height: 400)
            .preferredColorScheme(.dark)
        #endif
    }

    private var sheetContent: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                HStack {
                    Spacer(minLength: 0)
                    Button("Not now") { dismiss() }
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .buttonStyle(.plain)
                }

                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    Image(systemName: "person.badge.key")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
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

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        Text("Join with invite code")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("Enter the code from the group owner. Private locks only — no public feed.")
                            .font(DesignSystem.Typography.callout)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    Text("Invite code")
                        .font(DesignSystem.Typography.label)
                        .foregroundStyle(DesignSystem.Colors.textMuted)

                    TextField("ABCD1234", text: $joinCode)
                        .font(.system(.body, design: .monospaced).weight(.medium))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .padding(DesignSystem.Spacing.md)
                        .background {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .strokeBorder(DesignSystem.Colors.accent.opacity(0.28), lineWidth: 1)
                        }
                        #if os(iOS)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        #endif
                }
                .padding(DesignSystem.Spacing.lg)
                .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)

                VStack(spacing: DesignSystem.Spacing.sm) {
                    Button {
                        joinGroup()
                    } label: {
                        Text(isSubmitting ? "Joining…" : "Join group")
                    }
                    .buttonStyle(.primary)
                    .disabled(!canJoin)

                    Button("Cancel") { dismiss() }
                        .buttonStyle(.secondary)
                        .disabled(isSubmitting)
                }
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.xl,
                elevated: true,
                shadowRadius: 16
            )
            .padding(DesignSystem.Spacing.md)
        }
    }

    private func joinGroup() {
        guard canJoin else { return }

        isSubmitting = true
        Task { @MainActor in
            do {
                try await familyManager.joinFamilyByCode(trimmedCode)
                dismiss()
            } catch {
                isSubmitting = false
                onError(error.localizedDescription)
            }
        }
    }
}

// MARK: - Lock Request Sheet

/// Calm Opal lock request — SoftStrict / Focus craft, Premium never PRO.
struct LockRequestSheet: View {
    let member: FamilyMember
    @Environment(\.dismiss) private var dismiss
    @StateObject private var familyManager = FamilyManager.shared

    @State private var durationMinutes = 30
    @State private var reason = ""
    @State private var isSubmitting = false

    private let durationOptions: [(label: String, minutes: Int)] = [
        ("15 min", 15),
        ("30 min", 30),
        ("1 hr", 60),
        ("2 hr", 120)
    ]

    var body: some View {
        #if os(iOS)
        sheetContent
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(DesignSystem.Colors.background)
            .preferredColorScheme(.dark)
        #else
        sheetContent
            .frame(width: 440, height: 560)
            .preferredColorScheme(.dark)
        #endif
    }

    private var sheetContent: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    HStack {
                        Spacer(minLength: 0)
                        Button("Not now") { dismiss() }
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                            .buttonStyle(.plain)
                            .disabled(isSubmitting)
                    }

                    HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                        Image(systemName: "lock.badge.clock")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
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

                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                            Text("Request a focus lock")
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundStyle(DesignSystem.Colors.textPrimary)

                            Text("Ask \(member.username) to accept a trusted lock. Soft stays available until they approve.")
                                .font(DesignSystem.Typography.callout)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Duration")
                            .font(DesignSystem.Typography.label)
                            .foregroundStyle(DesignSystem.Colors.textMuted)

                        HStack(spacing: DesignSystem.Spacing.sm) {
                            ForEach(durationOptions, id: \.minutes) { option in
                                let isSelected = durationMinutes == option.minutes
                                Button {
                                    durationMinutes = option.minutes
                                } label: {
                                    Text(option.label)
                                        .font(DesignSystem.Typography.captionMedium)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, DesignSystem.Spacing.sm)
                                        .foregroundStyle(
                                            isSelected
                                                ? DesignSystem.Colors.accent
                                                : DesignSystem.Colors.textSecondary
                                        )
                                        .background {
                                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                                .fill(
                                                    isSelected
                                                        ? DesignSystem.Colors.accentSubtle
                                                        : DesignSystem.Colors.backgroundCard.opacity(0.72)
                                                )
                                        }
                                        .overlay {
                                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                                .strokeBorder(
                                                    isSelected
                                                        ? DesignSystem.Colors.accent.opacity(0.42)
                                                        : DesignSystem.Colors.borderSubtle,
                                                    lineWidth: 1
                                                )
                                        }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("\(option.label) lock")
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                            }
                        }
                    }
                    .padding(DesignSystem.Spacing.lg)
                    .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        HStack {
                            Text("Message")
                                .font(DesignSystem.Typography.label)
                                .foregroundStyle(DesignSystem.Colors.textMuted)
                            Spacer(minLength: 0)
                            Text("Optional")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textTertiary)
                        }

                        TextField("Add a calm note", text: $reason, axis: .vertical)
                            .font(DesignSystem.Typography.body)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                            .lineLimit(3...5)
                            .padding(DesignSystem.Spacing.md)
                            .background {
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                    .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                    .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                            }
                    }
                    .padding(DesignSystem.Spacing.lg)
                    .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)

                    Text("When \(member.username) accepts, ReFocus prepares the trusted lock for the selected duration; their device still has to prove blocking.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: DesignSystem.Spacing.sm) {
                        Button {
                            sendRequest()
                        } label: {
                            Text(isSubmitting ? "Sending…" : "Send request")
                        }
                        .buttonStyle(.primary)
                        .disabled(isSubmitting)

                        Button("Cancel") { dismiss() }
                            .buttonStyle(.secondary)
                            .disabled(isSubmitting)
                    }
                }
                .padding(DesignSystem.Spacing.lg)
                .focusGlassCard(
                    cornerRadius: DesignSystem.Radius.xl,
                    elevated: true,
                    shadowRadius: 16
                )
                .padding(DesignSystem.Spacing.md)
            }
        }
    }

    private func sendRequest() {
        isSubmitting = true
        Task { @MainActor in
            do {
                try await familyManager.requestLock(
                    for: member.oderId,
                    durationMinutes: durationMinutes,
                    reason: reason.isEmpty ? nil : reason
                )
                dismiss()
            } catch {
                isSubmitting = false
            }
        }
    }
}

#Preview {
    NavigationStack {
        FamilyPlanView()
    }
}
