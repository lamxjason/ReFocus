import AuthenticationServices
import CryptoKit
import Security
import SwiftUI

struct SyncSignInSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var supabaseManager = SupabaseManager.shared
    @StateObject private var syncCoordinator = SyncCoordinator.shared
    @StateObject private var deviceRegistry = DeviceRegistryManager.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @State private var showingPaywall = false
    private let startsInSyncRecoveryForQA: Bool

    init(startsInSyncRecoveryForQA: Bool = false) {
        self.startsInSyncRecoveryForQA = startsInSyncRecoveryForQA
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Spacing.md) {
                headerSection
                primarySyncActionSection
                linkedDeviceSnapshotSection

                Button("Not now") {
                    dismiss()
                }
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.textMuted)
                .buttonStyle(.plain)
            }
            .padding(DesignSystem.Spacing.xl)
            .frame(maxWidth: 460)
        }
        .background(DesignSystem.Colors.background)
        #if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
        #endif
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView()
        }
    }

    private var premiumActivationIsAvailable: Bool {
        premiumManager.isPremium || startsInSyncRecoveryForQA
    }

    private var firstSyncNeedsFinish: Bool {
        startsInSyncRecoveryForQA || (supabaseManager.isAuthenticated && syncCoordinator.syncStatus == .error)
    }

    private var savedWebsiteCount: Int {
        websiteSyncManager.blockedWebsites.count
    }

    private var savedWebsiteDomains: [String] {
        websiteSyncManager.blockedWebsites.map(\.domain)
    }

    private var hasSavedWebsites: Bool {
        savedWebsiteCount > 0
    }

    private var savedWebsiteSetupCompleteText: String {
        "Saved."
    }

    private var primarySyncActionTitle: String {
        if !premiumActivationIsAvailable {
            return "See yearly plan"
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in with Apple"
        }

        if firstSyncNeedsFinish {
            return "Save on \(currentDeviceName)"
        }

        if !deviceRegistry.currentDeviceIsRegistered {
            return "Save on \(currentDeviceName)"
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites"
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Done"
        }

        return "Start Focus"
    }

    private var currentDeviceName: String {
        #if os(macOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var otherDeviceName: String {
        #if os(macOS)
        return "iPhone"
        #else
        return "Mac"
        #endif
    }

    private var currentDeviceMarkKind: ReFocusLinkMark.Kind {
        #if os(macOS)
        return .mac
        #else
        return .iphone
        #endif
    }

    private var otherDeviceMarkKind: ReFocusLinkMark.Kind {
        #if os(macOS)
        return .iphone
        #else
        return .mac
        #endif
    }

    private var headerSection: some View {
        VStack(spacing: 6) {
            Text(headerTitle)
                .font(DesignSystem.Typography.title)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .multilineTextAlignment(.center)

            Text(headerSubtitle)
                .font(DesignSystem.Typography.body)
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var headerTitle: String {
        if !premiumActivationIsAvailable {
            return "Saved sites"
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once"
        }

        if firstSyncNeedsFinish || !deviceRegistry.currentDeviceIsRegistered {
            return "Save on \(currentDeviceName)"
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites"
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open \(otherDeviceName)"
        }

        return "Saved sites"
    }

    private var headerSubtitle: String {
        if !premiumActivationIsAvailable {
            return "$99/year. Add sites once."
        }

        if !supabaseManager.isAuthenticated {
            return "Use one account."
        }

        if firstSyncNeedsFinish || !deviceRegistry.currentDeviceIsRegistered {
            if hasSavedWebsites {
                return "Saved here."
            }

            return "Add sites after setup."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites after setup."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open ReFocus on \(otherDeviceName)."
        }

        return savedWebsiteSetupCompleteText
    }

    private var primarySyncActionSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            if !premiumActivationIsAvailable {
                premiumRequiredPanel
            } else {
                SyncAppleSignInButton(
                    onSignedIn: {
                        dismiss()
                    },
                    startsInSyncRecoveryForQA: startsInSyncRecoveryForQA
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var premiumRequiredPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Yearly plan")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("$99/year. Sites on Mac and iPhone.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer(minLength: DesignSystem.Spacing.sm)

                Text("Annual")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }
            }

            Text("Apps stay on each device.")
                .font(DesignSystem.Typography.caption)
                .foregroundStyle(DesignSystem.Colors.textMuted)

            Button {
                showingPaywall = true
            } label: {
                Text("See yearly plan")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var linkedDeviceSnapshotSection: some View {
        VStack(spacing: 1) {
            linkedDeviceSnapshotRow(
                title: "Sites",
                detail: linkedSavedSitesDetail,
                status: linkedSavedSitesStatus,
                kind: .websiteList,
                tone: hasSavedWebsites ? .synced : .idle,
                savedWebsiteDomains: savedWebsiteDomains
            )

            if !currentDeviceSnapshotIsRedundant {
                linkedDeviceSnapshotRow(
                    title: currentDeviceName,
                    detail: linkedThisDeviceDetail,
                    status: linkedThisDeviceStatus,
                    kind: currentDeviceMarkKind,
                    tone: linkedThisDeviceTone
                )
            }

            linkedDeviceSnapshotRow(
                title: otherDeviceName,
                detail: linkedOtherDeviceDetail,
                status: linkedOtherDeviceStatus,
                kind: otherDeviceMarkKind,
                tone: deviceRegistry.hasRecentlySeenOtherDevice ? .synced : .idle
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
    }

    private var currentDeviceSnapshotIsRedundant: Bool {
        premiumActivationIsAvailable &&
            supabaseManager.isAuthenticated &&
            (firstSyncNeedsFinish || !deviceRegistry.currentDeviceIsRegistered)
    }

    private func linkedDeviceSnapshotRow(
        title: String,
        detail: String,
        status: String,
        kind: ReFocusLinkMark.Kind,
        tone: ReFocusLinkMark.Tone,
        savedWebsiteDomains: [String] = []
    ) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            if savedWebsiteDomains.isEmpty {
                ReFocusLinkMark(size: 28, tone: tone, kind: kind)
            } else {
                WebsiteFaviconStack(
                    domains: savedWebsiteDomains,
                    maxVisible: 1,
                    size: 28,
                    spacing: 5,
                    style: .bare
                )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.xs)

            Text(status)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.backgroundSubtle)
                }
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignSystem.Colors.backgroundCard)
    }

    private var linkedSavedSitesDetail: String {
        if hasSavedWebsites && !supabaseManager.isAuthenticated {
            return "Saved here. Sign in once."
        }

        if hasSavedWebsites {
            return savedWebsiteSetupCompleteText
        }

        return "Add sites after setup."
    }

    private var linkedSavedSitesStatus: String {
        if hasSavedWebsites && !supabaseManager.isAuthenticated {
            return "Saved"
        }

        return hasSavedWebsites ? "Saved" : "Add"
    }

    private var linkedThisDeviceDetail: String {
        if !premiumActivationIsAvailable {
            return "Included in yearly plan."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once."
        }

        if firstSyncNeedsFinish {
            if hasSavedWebsites {
                return "Saved here."
            }

            return "Add sites after setup."
        }

        if deviceRegistry.currentDeviceIsRegistered && syncCoordinator.syncStatus == .synced {
            return "Saved on \(currentDeviceName)."
        }

        if hasSavedWebsites {
            return "Saved here."
        }

        return "Add sites once."
    }

    private var linkedThisDeviceStatus: String {
        if !premiumActivationIsAvailable { return "Yearly" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        if firstSyncNeedsFinish { return "Add" }
        if syncCoordinator.syncStatus == .connecting || deviceRegistry.isRegistering { return "Saving" }
        if deviceRegistry.currentDeviceIsRegistered && syncCoordinator.syncStatus == .synced { return "On" }
        return "Add"
    }

    private var linkedThisDeviceTone: ReFocusLinkMark.Tone {
        if firstSyncNeedsFinish { return .idle }
        if premiumSetupHasProblem { return .warning }
        if deviceRegistry.currentDeviceIsRegistered && syncCoordinator.syncStatus == .synced { return .synced }
        return .idle
    }

    private var linkedOtherDeviceDetail: String {
        if !premiumActivationIsAvailable {
            return "Included in yearly plan."
        }

        if !supabaseManager.isAuthenticated {
            return "Sign in once on \(otherDeviceName)."
        }

        if deviceRegistry.hasRecentlySeenOtherDevice {
            return "Opened on \(otherDeviceName)."
        }

        return "Open ReFocus on \(otherDeviceName)."
    }

    private var linkedOtherDeviceStatus: String {
        if deviceRegistry.hasRecentlySeenOtherDevice { return "On" }
        if !premiumActivationIsAvailable { return "Yearly" }
        if !supabaseManager.isAuthenticated { return "Sign in" }
        return "Open"
    }

    private var premiumSetupHasProblem: Bool {
        syncCoordinator.syncStatus == .error || deviceRegistry.registryError != nil
    }
}

struct SyncAppleSignInButton: View {
    @ObservedObject private var supabaseManager = SupabaseManager.shared
    @ObservedObject private var premiumManager = PremiumManager.shared
    @ObservedObject private var syncCoordinator = SyncCoordinator.shared
    @ObservedObject private var deviceRegistry = DeviceRegistryManager.shared
    @ObservedObject private var websiteSyncManager = WebsiteSyncManager.shared
    @State private var currentNonce: String?
    @State private var isSigningIn = false
    @State private var isRetryingSync = false
    @State private var errorMessage: String?
    @State private var recoveryMessage: String?
    @State private var needsSyncRetry = false

    let onSignedIn: () -> Void
    var onSyncNeedsRetry: (() -> Void)? = nil
    var startsInSyncRecoveryForQA = false

    private var currentDeviceName: String {
        #if os(macOS)
        return "Mac"
        #else
        return "iPhone"
        #endif
    }

    private var otherDeviceName: String {
        #if os(macOS)
        return "iPhone"
        #else
        return "Mac"
        #endif
    }

    private var currentDeviceMarkKind: ReFocusLinkMark.Kind {
        #if os(macOS)
        return .mac
        #else
        return .iphone
        #endif
    }

    private var otherDeviceMarkKind: ReFocusLinkMark.Kind {
        #if os(macOS)
        return .iphone
        #else
        return .mac
        #endif
    }

    private var savedWebsiteCount: Int {
        websiteSyncManager.blockedWebsites.count
    }

    private var savedWebsiteSetupCompleteText: String {
        "Saved."
    }

    init(
        onSignedIn: @escaping () -> Void,
        onSyncNeedsRetry: (() -> Void)? = nil,
        startsInSyncRecoveryForQA: Bool = false
    ) {
        self.onSignedIn = onSignedIn
        self.onSyncNeedsRetry = onSyncNeedsRetry
        self.startsInSyncRecoveryForQA = startsInSyncRecoveryForQA
    }

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            if needsSyncRetry, supabaseManager.isAuthenticated {
                syncRecoveryPanel
            } else if supabaseManager.isAuthenticated {
                syncNextStepPanel
            } else {
                signInButton
            }

            if isSigningIn {
                ProgressView()
                    .controlSize(.small)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.warning)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear {
            seedSyncRecoveryPreviewIfNeeded()
        }
    }

    private var signInButton: some View {
        SignInWithAppleButton(.signIn) { request in
            let nonce = AppleSignInNonce.randomNonceString()
            currentNonce = nonce
            errorMessage = nil
            recoveryMessage = nil
            needsSyncRetry = false
            request.requestedScopes = [.email]
            request.nonce = AppleSignInNonce.sha256(nonce)
        } onCompletion: { result in
            Task {
                await handleAuthorization(result)
            }
        }
        .signInWithAppleButtonStyle(.white)
        .frame(height: 48)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
        .disabled(isSigningIn || supabaseManager.isLoading)
    }

    private var syncNextStepPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                ReFocusLinkMark(size: 30, tone: syncNextStepTone, kind: syncNextStepMarkKind)

                VStack(alignment: .leading, spacing: 3) {
                    Text(syncNextStepTitle)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(syncNextStepSubtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            Button {
                Task {
                    await handleSyncNextStep()
                }
            } label: {
                Text(isRetryingSync ? "Adding" : syncNextStepActionTitle)
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
            .disabled(isRetryingSync)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var syncSetupNeedsFinish: Bool {
        syncCoordinator.syncStatus != .synced || !deviceRegistry.currentDeviceIsRegistered
    }

    private var syncNextStepTitle: String {
        if syncSetupNeedsFinish {
            return "Save on \(currentDeviceName)"
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites"
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open \(otherDeviceName)"
        }

        return "Start Focus"
    }

    private var syncNextStepSubtitle: String {
        if syncSetupNeedsFinish {
            if savedWebsiteCount > 0 {
                return "Saved here."
            }

            return "Add sites after setup."
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites once."
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            if savedWebsiteCount > 0 {
                return "Open ReFocus on \(otherDeviceName)."
            }

            return "Sign in once on \(otherDeviceName)."
        }

        return savedWebsiteCount > 0
            ? savedWebsiteSetupCompleteText
            : "Add sites once."
    }

    private var syncNextStepActionTitle: String {
        if syncSetupNeedsFinish {
            return "Save on \(currentDeviceName)"
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            return "Add sites"
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            return "Open \(otherDeviceName)"
        }

        return "Start Focus"
    }

    private var syncNextStepTone: ReFocusLinkMark.Tone {
        syncSetupNeedsFinish ? .idle : .synced
    }

    private var syncNextStepMarkKind: ReFocusLinkMark.Kind {
        if syncSetupNeedsFinish { return currentDeviceMarkKind }
        if websiteSyncManager.blockedWebsites.isEmpty { return .websiteList }
        if !deviceRegistry.hasRecentlySeenOtherDevice { return otherDeviceMarkKind }
        return .websiteList
    }

    private func handleSyncNextStep() async {
        if syncSetupNeedsFinish {
            await retrySyncBootstrap()
            return
        }

        if websiteSyncManager.blockedWebsites.isEmpty {
            continueToRoute(tab: "blocks", screen: "websites")
            return
        }

        if !deviceRegistry.hasRecentlySeenOtherDevice {
            onSignedIn()
            return
        }

        continueToRoute(tab: "focus", screen: "start-session")
    }

    private var syncRecoveryPanel: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                ReFocusLinkMark(size: 30, tone: .idle, kind: currentDeviceMarkKind)

                VStack(alignment: .leading, spacing: 3) {
                    Text(currentDeviceName)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(syncRecoverySubtitle)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            if let recoveryMessage {
                Text(recoveryMessage)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                Task {
                    await retrySyncBootstrap()
                }
            } label: {
                Text(isRetryingSync ? "Saving" : "Save on \(currentDeviceName)")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
            .disabled(isRetryingSync)

            Button {
                continueToDiagnostics()
            } label: {
                Text("Help")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
            }
            .buttonStyle(.plain)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private var syncRecoverySubtitle: String {
        if savedWebsiteCount > 0 {
            return "Saved."
        }

        return "Add sites once."
    }

    private func continueToDiagnostics() {
        continueToRoute(tab: "settings", screen: "protection-diagnostics")
    }

    private func continueToRoute(tab: String, screen: String) {
        onSignedIn()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NotificationCenter.default.post(
                name: .refocusNavigationRequest,
                object: nil,
                userInfo: [
                    ReFocusDeepLinkKey.tab: tab,
                    ReFocusDeepLinkKey.screen: screen
                ]
            )
        }
    }

    private func handleAuthorization(_ result: Result<ASAuthorization, Error>) async {
        guard !isSigningIn else { return }
        guard premiumManager.isPremium || startsInSyncRecoveryForQA else {
            errorMessage = "Saved sites require the yearly plan."
            return
        }

        isSigningIn = true
        defer { isSigningIn = false }

        do {
            let authorization = try result.get()
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let identityToken = credential.identityToken,
                  let idToken = String(data: identityToken, encoding: .utf8),
                  let nonce = currentNonce else {
                errorMessage = "Apple sign-in did not finish. Try again."
                return
            }

            try await supabaseManager.signInWithApple(idToken: idToken, nonce: nonce)
            await finishInitialSyncBootstrap()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func finishInitialSyncBootstrap() async {
        guard premiumManager.isPremium || startsInSyncRecoveryForQA else {
            errorMessage = "See yearly plan for saved sites."
            return
        }

        do {
            try await SyncCoordinator.shared.bootstrapDeviceSync()
            needsSyncRetry = false
            recoveryMessage = nil
        } catch {
            showSyncRecovery()
        }
    }

    private func retrySyncBootstrap() async {
        guard supabaseManager.isAuthenticated else { return }
        guard premiumManager.isPremium || startsInSyncRecoveryForQA else {
            errorMessage = "See yearly plan for saved sites."
            return
        }

        isRetryingSync = true
        defer { isRetryingSync = false }

        await finishInitialSyncBootstrap()
    }

    private func showSyncRecovery() {
        needsSyncRetry = true
        recoveryMessage = nil
        onSyncNeedsRetry?()
    }

    private func seedSyncRecoveryPreviewIfNeeded() {
        #if DEBUG
        guard startsInSyncRecoveryForQA else { return }

        if !supabaseManager.isAuthenticated {
            supabaseManager.seedPreviewAuthenticatedSessionForQA()
        }

        needsSyncRetry = true
        recoveryMessage = nil
        #endif
    }
}

enum AppleSignInNonce {
    static func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)

        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            let status = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
            precondition(status == errSecSuccess, "Unable to generate secure random bytes.")

            for random in randoms where remainingLength > 0 {
                if Int(random) < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }

    static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.map { String(format: "%02x", $0) }.joined()
    }
}
