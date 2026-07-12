import SwiftUI

struct FamilyPlanView: View {
    @StateObject private var familyManager = FamilyManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @State private var showingCreateFamily = false
    @State private var showingJoinFamily = false
    @State private var showingPaywall = false
    @State private var joinCode = ""
    @State private var familyName = ""
    @State private var showingLockRequest = false
    @State private var selectedMemberForLock: FamilyMember?
    @State private var errorMessage: String?
    @State private var showingError = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if familyManager.isLoading {
                    ProgressView()
                        .padding(.vertical, 60)
                } else if let group = familyManager.familyGroup {
                    // In a family - show dashboard
                    familyDashboard(group)
                } else {
                    // Not in family - show join/create options
                    notInFamilyView
                }
            }
            .padding()
            .padding(.bottom, scrollBottomPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Family locks")
        .safeAreaInset(edge: .bottom) {
            if !familyManager.isLoading && familyManager.familyGroup == nil {
                familyActions
                    .padding(.horizontal)
                    .padding(.top, 10)
                    .padding(.bottom, familyActionBottomPadding)
                    .background(AppTheme.background.opacity(0.96))
            }
        }
        .task {
            await familyManager.fetchFamilyGroup()
            // Subscribe to real-time updates once we have the family group
            if familyManager.isInFamily {
                await familyManager.subscribe()
            }
        }
        .onDisappear {
            Task {
                await familyManager.unsubscribe()
            }
        }
        .alert("Create Family", isPresented: $showingCreateFamily) {
            TextField("Family Name", text: $familyName)
            Button("Cancel", role: .cancel) { familyName = "" }
            Button("Create") { createFamily() }
        } message: {
            Text("Create a private group for trusted locks. The yearly plan is required for the group owner.")
        }
        .alert("Join Family", isPresented: $showingJoinFamily) {
            TextField("Invite code", text: $joinCode)
            Button("Cancel", role: .cancel) { joinCode = "" }
            Button("Join") { joinFamily() }
        } message: {
            Text("Enter the invite code from the group owner.")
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

    private var scrollBottomPadding: CGFloat {
        #if os(iOS)
        220
        #else
        0
        #endif
    }

    private var familyActionBottomPadding: CGFloat {
        #if os(iOS)
        92
        #else
        0
        #endif
    }

    // MARK: - Not In Family View

    private var notInFamilyView: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            VStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .frame(width: 72, height: 72)
                    .background {
                        Circle()
                            .fill(DesignSystem.Colors.accent.opacity(0.12))
                    }

                VStack(spacing: DesignSystem.Spacing.xs) {
                    Text("Family locks")
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .multilineTextAlignment(.center)

                    Text("Private help when someone asks to stay blocked. No rankings, challenges, or public feed.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, DesignSystem.Spacing.sm)

            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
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
            .padding(DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .fill(DesignSystem.Colors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }
        }
    }

    private var familyActions: some View {
        VStack(spacing: 12) {
            Button {
                if premiumManager.isPremium {
                    showingCreateFamily = true
                } else {
                    showingPaywall = true
                }
            } label: {
                Text(premiumManager.isPremium ? "Create group" : "See plan")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(DesignSystem.Colors.accent)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .cornerRadius(12)
            }

            Button {
                showingJoinFamily = true
            } label: {
                Text("Join with code")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.cardBackground)
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .cornerRadius(12)
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(DesignSystem.Colors.accent, lineWidth: 1)
                    }
            }
        }
    }

    private func familyTrustRow(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 34, height: 34)
                .background {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(DesignSystem.Colors.accent.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(description)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
    }

    // MARK: - Family Dashboard

    private func familyDashboard(_ group: FamilyGroup) -> some View {
        VStack(spacing: 24) {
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
                        .font(.subheadline)
                }
                .padding(.top)
            }
        }
    }

    private func familyHeaderCard(_ group: FamilyGroup) -> some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.name)
                        .font(.title2.bold())
                    Text("\(group.memberCount)/5 members")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Invite code
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Invite code")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(group.inviteCode)
                        .font(.system(.title3, design: .monospaced))
                        .fontWeight(.bold)
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }

            // Copy invite code button
            Button {
                #if os(iOS)
                UIPasteboard.general.string = group.inviteCode
                #else
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(group.inviteCode, forType: .string)
                #endif
            } label: {
                Label("Copy invite code", systemImage: "doc.on.doc")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(DesignSystem.Colors.accent.opacity(0.15))
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .cornerRadius(8)
            }
        }
        .padding()
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(AppTheme.cardBackground)
        }
    }

    private var pendingLocksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Pending Requests", systemImage: "exclamationmark.circle")
                .font(.headline)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            ForEach(familyManager.pendingLocks) { lock in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(lock.requesterName) wants you to focus")
                            .font(.subheadline.weight(.medium))
                        Text("\(lock.durationMinutes) minutes")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let reason = lock.reason, !reason.isEmpty {
                            Text("\"\(reason)\"")
                                .font(.caption)
                                .italic()
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    HStack(spacing: 8) {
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
                            Image(systemName: "xmark")
                                .padding(8)
                                .background(DesignSystem.Colors.negative.opacity(0.12))
                                .clipShape(Circle())
                        }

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
                            Image(systemName: "checkmark")
                                .padding(8)
                                .background(DesignSystem.Colors.brand.opacity(0.12))
                                .clipShape(Circle())
                        }
                    }
                }
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(DesignSystem.Colors.backgroundSubtle)
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
                        }
                }
            }
        }
    }

    private var activeLocksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Active lock", systemImage: "lock.fill")
                .font(.headline)
                .foregroundStyle(DesignSystem.Colors.accent)

            ForEach(familyManager.activeLocks) { lock in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Locked by \(lock.requesterName)")
                            .font(.subheadline.weight(.medium))
                        if let expires = lock.expiresAt {
                            Text("Expires \(expires, style: .relative)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    Image(systemName: "lock.fill")
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(DesignSystem.Colors.accent.opacity(0.1))
                }
            }
        }
    }

    private func membersSection(_ group: FamilyGroup) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MEMBERS")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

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
        VStack(alignment: .leading, spacing: 12) {
            Text("RECENT UPDATES")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            ForEach(familyManager.activityFeed.prefix(10)) { activity in
                HStack(spacing: 12) {
                    activityIcon(for: activity.activityType)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(activity.username) \(activity.description)")
                            .font(.subheadline)
                        Text(activity.createdAt, style: .relative)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 8)
            }
        }
    }

    private func activityIcon(for type: FamilyActivity.ActivityType) -> some View {
        let (icon, color): (String, Color) = {
            switch type {
            case .sessionCompleted: return ("checkmark.circle", DesignSystem.Colors.textSecondary)
            case .streakMilestone: return ("calendar", DesignSystem.Colors.textSecondary)
            case .levelUp: return ("clock", DesignSystem.Colors.textSecondary)
            case .achievementUnlocked: return ("checkmark", DesignSystem.Colors.textSecondary)
            case .memberJoined: return ("person.badge.plus", DesignSystem.Colors.textSecondary)
            case .lockRequested: return ("lock.badge.clock", DesignSystem.Colors.textSecondary)
            case .lockApproved: return ("lock", DesignSystem.Colors.textSecondary)
            }
        }()

        return Image(systemName: icon)
            .foregroundStyle(color)
    }

    // MARK: - Actions

    private func createFamily() {
        guard !familyName.isEmpty else { return }
        guard premiumManager.isPremium else {
            showingPaywall = true
            return
        }

        Task { @MainActor in
            do {
                _ = try await familyManager.createFamilyGroup(name: familyName)
                familyName = ""
            } catch {
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
    }

    private func joinFamily() {
        guard !joinCode.isEmpty else { return }
        Task { @MainActor in
            do {
                try await familyManager.joinFamilyByCode(joinCode)
                joinCode = ""
            } catch {
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
    }
}

// MARK: - Member Row

struct FamilyMemberRowView: View {
    let member: FamilyMember
    let isCurrentUser: Bool
    let onRequestLock: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            Circle()
                .fill(isCurrentUser ? DesignSystem.Colors.accent.opacity(0.3) : Color.secondary.opacity(0.2))
                .frame(width: 50, height: 50)
                .overlay {
                    Text(member.username.prefix(1).uppercased())
                        .font(.title2.bold())
                }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(member.username)
                        .font(.headline)
                    if member.role == .owner {
                        Text("Owner")
                            .font(.caption)
                            .foregroundStyle(DesignSystem.Colors.background)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(DesignSystem.Colors.accent)
                            .cornerRadius(4)
                    }
                    if isCurrentUser {
                        Text("You")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Label(member.focusTimeFormatted, systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Request lock button (only for other members)
            if !isCurrentUser {
                Button {
                    onRequestLock()
                } label: {
                            Image(systemName: "lock")
                        .font(.title3)
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
        }
        .padding()
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.cardBackground)
        }
    }
}

// MARK: - Lock Request Sheet

struct LockRequestSheet: View {
    let member: FamilyMember
    @Environment(\.dismiss) private var dismiss
    @StateObject private var familyManager = FamilyManager.shared

    @State private var durationMinutes = 30
    @State private var reason = ""
    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Request focus lock for")
                        Spacer()
                        Text(member.username)
                            .fontWeight(.semibold)
                    }
                }

                Section("Duration") {
                    Picker("Duration", selection: $durationMinutes) {
                        Text("15 minutes").tag(15)
                        Text("30 minutes").tag(30)
                        Text("1 hour").tag(60)
                        Text("2 hours").tag(120)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Message (optional)") {
                    TextField("Add a note", text: $reason, axis: .vertical)
                        .lineLimit(3)
                }

                Section {
                    Text("When \(member.username) accepts, ReFocus prepares the trusted lock for the selected duration; their device still has to prove blocking.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Request lock")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send") {
                        sendRequest()
                    }
                    .disabled(isSubmitting)
                }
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
                // Error is handled by familyManager.error
            }
        }
    }
}

#Preview {
    NavigationStack {
        FamilyPlanView()
    }
}
