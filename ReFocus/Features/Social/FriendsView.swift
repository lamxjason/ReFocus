import SwiftUI

struct FriendsView: View {
    @StateObject private var socialManager = SocialManager.shared
    @State private var showingAddFriend = false
    @State private var usernameToAdd = ""
    @State private var errorMessage: String?
    @State private var showingError = false
    @State private var isAddingFriend = false

    private var bottomContentPadding: CGFloat {
        #if os(iOS)
        140
        #else
        DesignSystem.Spacing.lg
        #endif
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    friendsHeader
                    inviteCard

                    if socialManager.isLoading {
                        SocialLoadingState(title: "Loading people", message: "Checking trusted accountability.")
                    } else if socialManager.friends.isEmpty {
                        emptyFriendsCard
                    } else {
                        friendsListSection
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.vertical, DesignSystem.Spacing.lg)
                .padding(.bottom, bottomContentPadding)
                .refocusReadablePage()
            }
        }
        .navigationTitle("Trusted people")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .preferredColorScheme(.dark)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddFriend = true
                } label: {
                    Image(systemName: "person.badge.plus")
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
                .accessibilityLabel("Add person")
            }
        }
        .alert("Add trusted person", isPresented: $showingAddFriend) {
            TextField("Username", text: $usernameToAdd)
            Button("Cancel", role: .cancel) { usernameToAdd = "" }
            Button(isAddingFriend ? "Adding..." : "Add") {
                addFriend()
            }
            .disabled(usernameToAdd.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isAddingFriend)
        } message: {
            Text("Invite someone you trust. They only see shared focus progress.")
        }
        .task {
            await socialManager.fetchCurrentUsername()
            await socialManager.fetchFriends()
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Something went wrong")
        }
    }

    private var hasTrustedPeople: Bool {
        !socialManager.friends.isEmpty
    }

    private var friendsHeader: some View {
        SocialHeroCard(
            icon: "lock.shield",
            eyebrow: "Private accountability",
            title: "Trusted people",
            subtitle: "Invite people who help you stay blocked. No rankings, streak races, or public feed."
        ) {
            if hasTrustedPeople {
                SocialMetricPill(icon: "person.2", value: "\(socialManager.friends.count)", label: "trusted")
            }
            SocialMetricPill(icon: "lock", value: "private", label: "circle")
        }
    }

    private var inviteCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            SocialSectionHeader(title: "Your username", detail: "Share with someone you trust.")

            HStack(spacing: DesignSystem.Spacing.md) {
                SocialAvatarView(
                    username: socialManager.currentUsername ?? "Anonymous",
                    isHighlighted: true,
                    size: 46
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(socialManager.currentUsername ?? "Anonymous")
                        .font(DesignSystem.Typography.headline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    Text("Only for trusted invites")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                }

                Spacer()

                Button {
                    copyUsername()
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .foregroundStyle(DesignSystem.Colors.accent)
                .background {
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.Colors.accentSubtle)
                }
                .accessibilityLabel("Copy username")
            }

            // When empty, the empty-state card owns the single Add person CTA.
            if hasTrustedPeople {
                Button {
                    showingAddFriend = true
                } label: {
                    Label("Add person", systemImage: "person.badge.plus")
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
                .accessibilityLabel("Add person")
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 16)
    }

    private var friendsListSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SocialSectionHeader(title: "Trusted people", detail: "\(socialManager.friends.count) connected")

            LazyVStack(spacing: DesignSystem.Spacing.sm) {
                ForEach(socialManager.friends) { friend in
                    FriendRowView(friend: friend)
                }
            }
        }
    }

    private var emptyFriendsCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SocialSectionHeader(title: "Trusted people", detail: "Invite when ready")

            VStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: "person.2")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
                    .frame(width: 52, height: 52)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.accentSubtle)
                    }

                VStack(spacing: DesignSystem.Spacing.xs) {
                    Text("No trusted people yet")
                        .font(DesignSystem.Typography.headline)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .multilineTextAlignment(.center)

                    Text("Add someone only when shared progress helps.")
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("They only see shared focus progress.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }

                Button {
                    showingAddFriend = true
                } label: {
                    Label("Add person", systemImage: "person.badge.plus")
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
                .accessibilityLabel("Add person")
                .padding(.top, DesignSystem.Spacing.xs)
            }
            .frame(maxWidth: .infinity)
            .padding(DesignSystem.Spacing.xl)
            .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true, shadowRadius: 16)
            .accessibilityElement(children: .contain)
        }
    }

    private func copyUsername() {
        let username = socialManager.currentUsername ?? "Anonymous"
        #if os(iOS)
        UIPasteboard.general.string = username
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(username, forType: .string)
        #endif
    }

    private func addFriend() {
        let username = usernameToAdd.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !username.isEmpty else { return }

        isAddingFriend = true

        Task {
            do {
                try await socialManager.sendFriendRequestByUsername(username)
                await socialManager.fetchFriends()
            } catch {
                errorMessage = error.localizedDescription
                showingError = true
            }

            isAddingFriend = false
            usernameToAdd = ""
        }
    }
}

struct FriendRowView: View {
    let friend: FocusFriend
    @StateObject private var socialManager = SocialManager.shared

    private var statusColor: Color {
        switch friend.status {
        case .accepted: return DesignSystem.Colors.success
        case .pending: return DesignSystem.Colors.warning
        case .blocked: return DesignSystem.Colors.destructive
        }
    }

    private var statusText: String {
        switch friend.status {
        case .accepted: return "Connected"
        case .pending: return "Pending"
        case .blocked: return "Blocked"
        }
    }

    private var detailText: String {
        switch friend.status {
        case .accepted: return "Can see shared focus progress."
        case .pending: return "Invite pending."
        case .blocked: return "No longer connected."
        }
    }

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            SocialAvatarView(username: friend.username, isHighlighted: friend.status == .accepted, size: 48)

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    Text(friend.username)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    SocialStatusBadge(text: statusText, color: statusColor)
                }

                Text(detailText)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            if friend.status != .pending {
                Menu {
                    Button(role: .destructive) {
                        Task {
                            try? await socialManager.removeFriend(friend.id)
                        }
                    } label: {
                        Label("Remove person", systemImage: "person.badge.minus")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(width: 36, height: 36)
                }
                .menuStyle(.borderlessButton)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.md)
    }
}

// MARK: - Shared Social UI

struct SocialHeroCard<Metrics: View>: View {
    let icon: String
    let eyebrow: String
    let title: String
    let subtitle: String
    @ViewBuilder var metrics: Metrics

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent.opacity(0.92))
                    .frame(width: 44, height: 44)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.Colors.accentSubtle)
                    }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    Text(eyebrow)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .tracking(1.1)
                        .textCase(.uppercase)

                    Text(title)
                        .font(DesignSystem.Typography.title)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(subtitle)
                        .font(DesignSystem.Typography.callout)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                metrics
            }
        }
        .padding(DesignSystem.Spacing.lg)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)
    }
}

struct SocialSectionHeader: View {
    let title: String
    let detail: String?

    init(title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            Text(title.uppercased())
                .font(DesignSystem.Typography.label)
                .foregroundStyle(DesignSystem.Colors.textMuted)

            Spacer()

            if let detail {
                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
        }
    }
}

struct SocialMetricPill: View {
    let icon: String
    let value: String
    let label: String
    var compact: Bool = false

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
            Text(value)
                .font(DesignSystem.Typography.captionMedium)
            if !compact {
                Text(label)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }
        }
        .foregroundStyle(DesignSystem.Colors.textSecondary)
        .padding(.horizontal, compact ? DesignSystem.Spacing.sm : 10)
        .padding(.vertical, compact ? 5 : 6)
        .background {
            Capsule(style: .continuous)
                .fill(DesignSystem.Colors.backgroundCard.opacity(0.78))
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
    }
}

struct SocialStatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(DesignSystem.Typography.captionMedium)
            .foregroundStyle(color.opacity(0.92))
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, 3)
            .background {
                Capsule(style: .continuous)
                    .fill(color.opacity(0.12))
            }
    }
}

struct SocialAvatarView: View {
    let username: String
    var isHighlighted: Bool = false
    var size: CGFloat = 44

    var body: some View {
        Circle()
            .fill(isHighlighted ? DesignSystem.Colors.accentSubtle : DesignSystem.Colors.backgroundCard.opacity(0.78))
            .frame(width: size, height: size)
            .overlay {
                Text(String(username.prefix(1)).uppercased())
                    .font(.system(size: size * 0.34, weight: .semibold))
                    .foregroundStyle(isHighlighted ? DesignSystem.Colors.accent : DesignSystem.Colors.textSecondary)
            }
            .overlay {
                Circle()
                    .strokeBorder(
                        isHighlighted
                            ? DesignSystem.Colors.accent.opacity(0.28)
                            : DesignSystem.Colors.borderSubtle,
                        lineWidth: 1
                    )
            }
    }
}

struct SocialLoadingState: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            ProgressView()
                .controlSize(.regular)
                .tint(DesignSystem.Colors.accent)

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(message)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Spacing.xxl)
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .focusGlassCard(cornerRadius: DesignSystem.Radius.lg, elevated: true)
    }
}

#Preview {
    NavigationStack {
        FriendsView()
    }
}
