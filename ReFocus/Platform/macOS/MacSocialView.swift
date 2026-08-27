import SwiftUI

#if os(macOS)
struct MacSocialView: View {
    @StateObject private var socialManager = SocialManager.shared
    @StateObject private var familyManager = FamilyManager.shared
    @StateObject private var blockEnforcementManager = BlockEnforcementManager.shared
    @StateObject private var supabaseManager = SupabaseManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @State private var selectedTab: SocialTab = .friends
    @State private var usernameToAdd = ""
    @State private var familyName = ""
    @State private var familyInviteCode = ""
    @State private var showingCreateFamily = false
    @State private var showingJoinFamily = false
    @State private var showingPaywall = false
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    enum SocialTab: String, CaseIterable {
        case friends = "People"
        case family = "Family locks"

        var icon: String {
            switch self {
            case .friends: return "person.2"
            case .family: return "person.3"
            }
        }
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, DesignSystem.Spacing.xl)
                    .padding(.top, DesignSystem.Spacing.xl)
                    .padding(.bottom, DesignSystem.Spacing.lg)

                tabSelector
                    .padding(.horizontal, DesignSystem.Spacing.xl)
                    .padding(.bottom, DesignSystem.Spacing.md)

                Rectangle()
                    .fill(DesignSystem.Colors.borderSubtle)
                    .frame(height: 1)

                if supabaseManager.isAuthenticated {
                    ScrollView {
                        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                            if let error = socialManager.error ?? familyManager.error {
                                errorBanner(error.localizedDescription)
                            }

                            switch selectedTab {
                            case .friends:
                                friendsContent
                            case .family:
                                familyContent
                            }
                        }
                        .padding(DesignSystem.Spacing.xl)
                        .frame(maxWidth: 980)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    unauthenticatedState
                        .padding(DesignSystem.Spacing.xl)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await refreshAll()
        }
        .onChange(of: selectedTab) { _, _ in
            Task { await refreshSelectedTab() }
        }
        .alert("Create group", isPresented: $showingCreateFamily) {
            TextField("Group name", text: $familyName)
            Button("Cancel", role: .cancel) { familyName = "" }
            Button(isSubmitting ? "Creating..." : "Create") {
                createFamily()
            }
            .disabled(familyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting)
        } message: {
            Text("Create a private group for trusted locks. Premium is required for the group owner.")
        }
        .alert("Join with code", isPresented: $showingJoinFamily) {
            TextField("Invite code", text: $familyInviteCode)
            Button("Cancel", role: .cancel) { familyInviteCode = "" }
            Button(isSubmitting ? "Joining..." : "Join") {
                joinFamily()
            }
            .disabled(familyInviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting)
        } message: {
            Text("Enter the invite code from the group owner.")
        }
        .alert("Error", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "Something went wrong")
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
        .onDisappear {
            Task { await familyManager.unsubscribe() }
        }
    }

    private var header: some View {
        SocialHeroCard(
            icon: selectedTab == .family ? "lock.shield" : "person.2",
            eyebrow: "Private accountability",
            title: "Trusted people",
            subtitle: selectedTab == .family
                ? "Private help when someone asks to stay blocked. No rankings, challenges, or public feed."
                : "Invite people who help you stay blocked. No rankings, streak races, or public feed."
        ) {
            SocialMetricPill(icon: "person.2", value: "\(socialManager.friends.count)", label: "trusted")
            SocialMetricPill(icon: "lock", value: familyMetricText, label: "family")
        }
    }

    private var tabSelector: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ForEach(SocialTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selectedTab = tab
                    }
                } label: {
                    Label(tab.rawValue, systemImage: tab.icon)
                        .font(DesignSystem.Typography.captionMedium)
                        .foregroundStyle(
                            selectedTab == tab
                                ? DesignSystem.Colors.background
                                : DesignSystem.Colors.textSecondary
                        )
                        .frame(minWidth: 118)
                        .padding(.vertical, 9)
                        .background {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .fill(
                                    selectedTab == tab
                                        ? DesignSystem.Colors.accent
                                        : DesignSystem.Colors.backgroundCard.opacity(0.78)
                                )
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                .strokeBorder(
                                    selectedTab == tab
                                        ? DesignSystem.Colors.accent
                                        : DesignSystem.Colors.borderSubtle,
                                    lineWidth: 1
                                )
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.rawValue)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.sm)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)
    }

    private var friendsContent: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            invitePanel

            if socialManager.isLoading && socialManager.friends.isEmpty {
                MacSocialLoadingRow(title: "Loading people", detail: "Checking trusted accountability.")
            } else if socialManager.friends.isEmpty {
                MacSocialEmptyCard(
                    icon: "person.2",
                    title: "No trusted people yet",
                    message: "Add someone only when shared progress helps.",
                    actionTitle: "Add person"
                ) {
                    addFriend()
                }
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    SocialSectionHeader(title: "Trusted people", detail: "\(socialManager.friends.count) connected")

                    ForEach(socialManager.friends) { friend in
                        friendRow(friend)
                    }
                }
            }
        }
    }

    private var familyContent: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            if familyManager.isLoading {
                MacSocialLoadingRow(title: "Loading family locks", detail: "Checking private group and locks.")
            } else if let group = familyManager.familyGroup {
                familyDashboard(group)
            } else {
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

                MacSocialEmptyCard(
                    icon: "lock.shield",
                    title: "No family locks yet",
                    message: "Yearly plan members can create a private group for trusted focus locks. Members join by invite code.",
                    actionTitle: premiumManager.isPremium ? "Create group" : "See plan"
                ) {
                    if premiumManager.isPremium {
                        showingCreateFamily = true
                    } else {
                        showingPaywall = true
                    }
                }

                Button {
                    showingJoinFamily = true
                } label: {
                    Label("Join with code", systemImage: "number")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(MacSocialSecondaryButtonStyle())
            }
        }
    }

    private var invitePanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            SocialSectionHeader(title: "Your username", detail: "Share with someone you trust.")

            HStack(spacing: DesignSystem.Spacing.md) {
                SocialAvatarView(username: socialManager.currentUsername ?? "Anonymous", isHighlighted: true, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text(socialManager.currentUsername ?? "Anonymous")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Only for trusted invites")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }

                Button {
                    copyUsername()
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
                .foregroundStyle(DesignSystem.Colors.accent)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                        .fill(DesignSystem.Colors.accentSubtle)
                }
                .accessibilityLabel("Copy username")

                Divider()
                    .frame(height: 36)
                    .overlay(DesignSystem.Colors.borderSubtle)

                TextField("Username", text: $usernameToAdd)
                    .textFieldStyle(.plain)
                    .font(DesignSystem.Typography.body)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .padding(.horizontal, DesignSystem.Spacing.sm)
                    .padding(.vertical, DesignSystem.Spacing.sm)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.backgroundCard.opacity(0.72))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                    }
                    .onSubmit(addFriend)

                Button {
                    addFriend()
                } label: {
                    Label(isSubmitting ? "Adding" : "Add person", systemImage: "person.badge.plus")
                }
                .buttonStyle(MacSocialPrimaryButtonStyle())
                .disabled(usernameToAdd.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting)
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)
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

    private func friendRow(_ friend: FocusFriend) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            SocialAvatarView(username: friend.username, isHighlighted: friend.status == .accepted, size: 44)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Text(friend.username)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    SocialStatusBadge(text: friendStatusText(friend.status), color: friendStatusColor(friend.status))
                }

                Text(friendDetailText(friend))
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer(minLength: 0)

            Menu {
                Button(role: .destructive) {
                    Task { @MainActor in
                        do {
                            try await socialManager.removeFriend(friend.id)
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                } label: {
                    Label("Remove person", systemImage: "person.badge.minus")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 32, height: 32)
            }
            .menuStyle(.borderlessButton)
            .accessibilityLabel("Trusted person actions")
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func familyDashboard(_ group: FamilyGroup) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                        Text(group.name)
                            .font(DesignSystem.Typography.title)
                            .foregroundStyle(DesignSystem.Colors.textPrimary)

                        Text("\(group.memberCount)/\(FamilyGroup.maxMembers) members · \(group.availableSlots) slots open")
                            .font(DesignSystem.Typography.caption)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    Spacer(minLength: 0)

                    VStack(alignment: .trailing, spacing: DesignSystem.Spacing.xs) {
                        Text("Invite code")
                            .font(DesignSystem.Typography.label)
                            .foregroundStyle(DesignSystem.Colors.textMuted)

                        HStack(spacing: DesignSystem.Spacing.sm) {
                            Text(group.inviteCode)
                                .font(.system(.body, design: .monospaced).weight(.semibold))
                                .foregroundStyle(DesignSystem.Colors.accent)

                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(group.inviteCode, forType: .string)
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(DesignSystem.Colors.accent)
                            .background {
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous)
                                    .fill(DesignSystem.Colors.accentSubtle)
                            }
                            .accessibilityLabel("Copy family invite code")
                        }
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
            }
            .padding(DesignSystem.Spacing.lg)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)

            if !familyManager.pendingLocks.isEmpty {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    SocialSectionHeader(title: "Pending requests", detail: "\(familyManager.pendingLocks.count) requests")

                    ForEach(familyManager.pendingLocks) { lock in
                        lockRow(lock)
                    }
                }
            }

            if !familyManager.activeLocks.isEmpty {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                    SocialSectionHeader(
                        title: ContextApplyHonestyPlanner.familyLockSectionTitle(
                            deviceApplied: blockEnforcementManager.isFamilyLockActive
                        ),
                        detail: "\(familyManager.activeLocks.count)"
                    )

                    ForEach(familyManager.activeLocks) { lock in
                        activeLockRow(lock)
                    }
                }
            }

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                SocialSectionHeader(title: "Members", detail: "\(group.memberCount) people")

                ForEach(group.members) { member in
                    familyMemberRow(member)
                }
            }
        }
    }

    private func familyMemberRow(_ member: FamilyMember) -> some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            SocialAvatarView(username: member.username, isHighlighted: member.role == .owner, size: 44)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Text(member.username)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    if member.role == .owner {
                        SocialStatusBadge(text: "Owner", color: DesignSystem.Colors.accent)
                    }
                }

                Text(member.focusTimeFormatted)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer(minLength: 0)

            SocialMetricPill(icon: "clock", value: member.focusTimeFormatted, label: "time", compact: true)
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private func lockRow(_ lock: AccountabilityLock) -> some View {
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
                Text("\(lock.requesterName) wants \(lock.targetUserName) to focus")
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
        .padding(DesignSystem.Spacing.lg)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            elevated: true,
            shadowRadius: 12
        )
    }

    private func activeLockRow(_ lock: AccountabilityLock) -> some View {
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

    private var unauthenticatedState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            MacSocialEmptyCard(
                icon: "person.badge.key",
                title: "Sign in first",
                message: "Trusted people use your ReFocus account. Sign in before inviting someone on Mac.",
                actionTitle: "Open Settings"
            ) {
                openSync()
            }
            .frame(maxWidth: 620)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(message)
                .font(DesignSystem.Typography.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(DesignSystem.Colors.destructive.opacity(0.78))
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }

    private var familyMetricText: String {
        if let group = familyManager.familyGroup {
            return "\(group.memberCount)"
        }
        return "off"
    }

    private func friendDetailText(_ friend: FocusFriend) -> String {
        switch friend.status {
        case .accepted:
            return "Can see shared focus progress."
        case .pending:
            return "Invite pending."
        case .blocked:
            return "No longer connected."
        }
    }

    private func refreshAll() async {
        guard supabaseManager.isAuthenticated else { return }
        await socialManager.fetchCurrentUsername()
        await socialManager.fetchFriends()
        await familyManager.fetchFamilyGroup()
        if familyManager.isInFamily {
            await familyManager.subscribe()
        }
    }

    private func refreshSelectedTab() async {
        guard supabaseManager.isAuthenticated else { return }

        switch selectedTab {
        case .friends:
            await socialManager.fetchCurrentUsername()
            await socialManager.fetchFriends()
        case .family:
            await familyManager.fetchFamilyGroup()
        }
    }

    private func addFriend() {
        let username = usernameToAdd.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !username.isEmpty else { return }
        isSubmitting = true

        Task { @MainActor in
            do {
                try await socialManager.sendFriendRequestByUsername(username)
                usernameToAdd = ""
                await socialManager.fetchFriends()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSubmitting = false
        }
    }

    private func createFamily() {
        let name = familyName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        isSubmitting = true

        Task { @MainActor in
            do {
                _ = try await familyManager.createFamilyGroup(name: name)
                familyName = ""
            } catch {
                errorMessage = error.localizedDescription
            }
            isSubmitting = false
        }
    }

    private func joinFamily() {
        let code = familyInviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }
        isSubmitting = true

        Task { @MainActor in
            do {
                try await familyManager.joinFamilyByCode(code)
                familyInviteCode = ""
            } catch {
                errorMessage = error.localizedDescription
            }
            isSubmitting = false
        }
    }

    private func copyUsername() {
        let username = socialManager.currentUsername ?? "Anonymous"
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(username, forType: .string)
    }

    private func openSync() {
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [ReFocusDeepLinkKey.screen: "sync"]
        )
    }

    private func friendStatusText(_ status: FocusFriend.FriendStatus) -> String {
        switch status {
        case .accepted:
            return "Connected"
        case .pending:
            return "Pending"
        case .blocked:
            return "Blocked"
        }
    }

    private func friendStatusColor(_ status: FocusFriend.FriendStatus) -> Color {
        switch status {
        case .accepted:
            return DesignSystem.Colors.success
        case .pending:
            return DesignSystem.Colors.warning
        case .blocked:
            return DesignSystem.Colors.destructive
        }
    }
}

private struct MacSocialEmptyCard: View {
    let icon: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
                .frame(width: 52, height: 52)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                }

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text(title)
                    .font(DesignSystem.Typography.headline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(message)
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: action) {
                Text(actionTitle)
            }
            .buttonStyle(MacSocialPrimaryButtonStyle())
            .padding(.top, DesignSystem.Spacing.xs)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignSystem.Spacing.xl)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)
    }
}

private struct MacSocialLoadingRow: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            ProgressView()
                .controlSize(.small)
                .tint(DesignSystem.Colors.accent)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }

            Spacer(minLength: 0)
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md, elevated: true)
    }
}

private struct MacSocialPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignSystem.Typography.buttonSmall)
            .foregroundStyle(DesignSystem.Colors.background)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(DesignSystem.Colors.accent.opacity(configuration.isPressed ? 0.78 : 1))
            }
    }
}

private struct MacSocialSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DesignSystem.Typography.buttonSmall)
            .foregroundStyle(DesignSystem.Colors.accent)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(DesignSystem.Colors.backgroundCard.opacity(configuration.isPressed ? 0.72 : 0.88))
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .strokeBorder(DesignSystem.Colors.accent.opacity(0.45), lineWidth: 1)
            }
    }
}

#Preview {
    MacSocialView()
        .frame(width: 980, height: 720)
}
#endif
