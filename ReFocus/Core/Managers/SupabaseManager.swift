import Foundation
import Supabase

/// Central Supabase client and authentication manager
@MainActor
final class SupabaseManager: ObservableObject {
    static let shared = SupabaseManager()

    // MARK: - Configuration

    private static let supabaseURL = "https://trtysmntvmxawafvedyt.supabase.co"
    private static let supabaseAnonKey = "sb_publishable_pAJFvkv8ZYqGuqxup1GnHg_nx9TfOMf"

    // MARK: - Published State

    @Published private(set) var isAuthenticated: Bool = false
    @Published private(set) var currentUserId: UUID?
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var authError: String?
    @Published private(set) var isSyncEnabled: Bool

    // MARK: - Supabase Client

    let client: SupabaseClient

    /// Whether the Supabase client was successfully configured
    @Published private(set) var isConfigured: Bool = true

    // MARK: - Initialization

    /// Fallback URL used when configuration is invalid (compile-time constant)
    private static let fallbackURL = URL(string: "https://placeholder.supabase.co")
    private static let offlineSyncMessage = "Sync is not available in this build. You can still use ReFocus on this device."
    private static let syncEnabledKey = "supabase.syncEnabled"

    private init() {
        isSyncEnabled = UserDefaults.standard.bool(forKey: Self.syncEnabledKey)

        // Safely construct URL with proper fallback
        let configuredURL = URL(string: Self.supabaseURL)
        let url: URL
        let hasValidConfiguration = Self.hasValidConfiguration(
            url: configuredURL,
            key: Self.supabaseAnonKey
        )

        if let validURL = configuredURL, hasValidConfiguration {
            url = validURL
        } else {
            // Use fallback - guaranteed to be valid at compile time
            guard let fallback = Self.fallbackURL else {
                // This should never happen, but handle gracefully
                Log.Auth.error("Critical: Fallback URL invalid")
                url = URL(string: "https://example.com")!
                isConfigured = false
                authError = Self.offlineSyncMessage
                client = SupabaseClient(supabaseURL: url, supabaseKey: "invalid")
                return
            }
            url = fallback
            isConfigured = false
            authError = Self.offlineSyncMessage
            Log.Auth.error("Supabase configuration invalid, running in offline mode")
        }

        client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: hasValidConfiguration ? Self.supabaseAnonKey : "invalid"
        )

        // Check for existing session on launch only after sync was explicitly enabled.
        // An unexpired Premium cache also recovers a Keychain session that a
        // previous transient disableSync left behind (isSyncEnabled false).
        if isConfigured && (isSyncEnabled || Self.hasHonorablePremiumCache()) {
            Task {
                await checkExistingSession(reenableSyncFromCache: !isSyncEnabled)
            }
        }
    }

    #if DEBUG
    /// Seeds an in-memory authenticated state so routed UI QA can inspect sync recovery.
    /// This intentionally does not persist `isSyncEnabled` or create a real Supabase session.
    func seedPreviewAuthenticatedSessionForQA() {
        currentUserId = UUID(uuidString: "11111111-2222-4333-8444-555555555555")
        isAuthenticated = true
        isSyncEnabled = true
        isLoading = false
        authError = nil
    }
    #endif

    // MARK: - Auth Methods

    /// Sign in with Apple
    func signInWithApple(idToken: String, nonce: String) async throws {
        isLoading = true
        authError = nil

        do {
            let response = try await client.auth.signInWithIdToken(
                credentials: .init(
                    provider: .apple,
                    idToken: idToken,
                    nonce: nonce
                )
            )
            currentUserId = response.user.id
            isAuthenticated = true
            setSyncEnabled(true)
            isLoading = false
        } catch {
            authError = error.localizedDescription
            isLoading = false
            throw error
        }
    }

    /// Sign out
    func signOut() async throws {
        isLoading = true

        do {
            try await client.auth.signOut()
            currentUserId = nil
            isAuthenticated = false
            setSyncEnabled(false)
            isLoading = false
        } catch {
            isLoading = false
            throw error
        }
    }

    /// Delete the current Supabase auth account and synced ReFocus data.
    func deleteAccount() async throws {
        isLoading = true
        authError = nil

        do {
            _ = try requireUserId()
            let request = DeleteAccountRequest(confirmDeleteAccount: true)
            let response: DeleteAccountResponse = try await client.functions.invoke(
                "delete-account",
                options: FunctionInvokeOptions(body: request)
            )

            guard response.success else {
                throw SupabaseError.accountDeletionFailed
            }

            currentUserId = nil
            isAuthenticated = false
            setSyncEnabled(false)
            isLoading = false
        } catch {
            authError = error.localizedDescription
            isLoading = false
            throw error
        }
    }

    /// Enable sync by reusing an existing cross-device session.
    func enableSync() async throws {
        if isAuthenticated {
            setSyncEnabled(true)
            return
        }

        do {
            try await refreshSession()
        } catch {
            authError = "Sign in with Apple to sync ReFocus across Mac and iPhone."
            setSyncEnabled(false)
            throw SupabaseError.signInRequired
        }
    }

    /// Disable cloud sync on this device.
    func disableSync() async {
        setSyncEnabled(false)

        guard isAuthenticated else {
            currentUserId = nil
            return
        }

        do {
            try await signOut()
        } catch {
            authError = error.localizedDescription
            currentUserId = nil
            isAuthenticated = false
        }
    }

    // MARK: - Session Management

    /// Check for existing session on app launch
    private func checkExistingSession(reenableSyncFromCache: Bool = false) async {
        isLoading = true

        do {
            let session = try await client.auth.session
            currentUserId = session.user.id
            isAuthenticated = true
            if reenableSyncFromCache {
                let cache = PremiumEntitlementCacheStore.load()
                if let cache,
                   PremiumEntitlementContinuityPolicy.shouldHonorCache(
                    cache,
                    currentUserId: session.user.id,
                    now: Date()
                   ) {
                    setSyncEnabled(true)
                }
            }
        } catch {
            // No existing session, user needs to sign in
            isAuthenticated = false
            currentUserId = nil
        }

        isLoading = false
    }

    private static func hasHonorablePremiumCache() -> Bool {
        guard let cache = PremiumEntitlementCacheStore.load() else { return false }
        return PremiumEntitlementContinuityPolicy.isUnexpired(cache, now: Date())
    }

    /// Refresh the current session if needed
    func refreshSession() async throws {
        let session = try await client.auth.session
        currentUserId = session.user.id
        isAuthenticated = true
        setSyncEnabled(true)
    }

    // MARK: - Database Helpers

    /// Get the current user ID, throwing if not authenticated
    func requireUserId() throws -> UUID {
        guard let userId = currentUserId else {
            throw SupabaseError.notAuthenticated
        }
        return userId
    }

    private func setSyncEnabled(_ enabled: Bool) {
        isSyncEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.syncEnabledKey)
    }

    private static func hasValidConfiguration(url: URL?, key: String) -> Bool {
        guard let url,
              url.scheme == "https",
              let host = url.host?.lowercased(),
              !host.isEmpty,
              !host.contains("placeholder"),
              !key.isEmpty,
              key.hasPrefix("sb_publishable_") || key.hasPrefix("eyJ") else {
            return false
        }

        return true
    }
}

// MARK: - Errors

enum SupabaseError: LocalizedError {
    case notAuthenticated
    case invalidConfiguration
    case signInRequired
    case accountDeletionFailed

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "You must be signed in to perform this action."
        case .invalidConfiguration:
            return "Sync is not available in this build."
        case .signInRequired:
            return "Sign in with Apple to sync ReFocus across Mac and iPhone."
        case .accountDeletionFailed:
            return "ReFocus could not delete this account. Try again or contact support."
        }
    }
}

private struct DeleteAccountRequest: Encodable {
    let confirmDeleteAccount: Bool
}

private struct DeleteAccountResponse: Decodable {
    let success: Bool
}
