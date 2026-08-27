import Foundation
import Supabase
import Combine

/// Manages Accountability Partner feature
/// Responsibilities:
/// - Partner relationships (fetch)
/// - Config management
/// - Cross-device sync coordination
@MainActor
final class AccountabilityManager: ObservableObject {
    static let shared = AccountabilityManager()

    // MARK: - Dependencies

    private var supabase: SupabaseManager { .shared }

    // MARK: - Published State

    @Published private(set) var config: AccountabilityConfig?
    @Published private(set) var partnerships: [AccountabilityPartnership] = []
    @Published private(set) var syncError: Error?
    @Published private(set) var isConnected: Bool = false

    // MARK: - Callbacks for Enforcement

    var onAccountabilityActivated: (() -> Void)?
    var onAccountabilityDeactivated: (() -> Void)?

    // MARK: - Private

    private let configKey = "accountabilityConfig"

    // MARK: - Computed Properties

    var activePartners: [AccountabilityPartnership] {
        partnerships.filter { $0.status == .active }
    }

    // MARK: - Init

    private init() {
        loadLocalState()
    }

    private func loadLocalState() {
        if let data = UserDefaults.standard.data(forKey: configKey),
           let cached = try? JSONDecoder().decode(AccountabilityConfig.self, from: data) {
            config = cached
        }
    }

    private func saveLocalConfig() {
        guard let config = config else { return }
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: configKey)
        }
    }

    // MARK: - Sync Methods

    func subscribe() async throws {
        await unsubscribe()

        guard supabase.isAuthenticated else { return }
        let userId = try supabase.requireUserId()

        await fetchConfig(userId: userId)
        await fetchPartnerships(userId: userId)

        isConnected = true
    }

    func unsubscribe() async {
        isConnected = false
    }

    private func fetchConfig(userId: UUID) async {
        do {
            let response: [AccountabilityConfig] = try await supabase.client
                .from("accountability_config")
                .select()
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value

            if let serverConfig = response.first {
                config = serverConfig
                saveLocalConfig()
            } else {
                config = AccountabilityConfig.defaultConfig(for: userId)
            }
        } catch {
            syncError = error
        }
    }

    private func fetchPartnerships(userId: UUID) async {
        do {
            let response: [AccountabilityPartnership] = try await supabase.client
                .from("accountability_partnerships")
                .select()
                .or("user_id.eq.\(userId.uuidString),partner_user_id.eq.\(userId.uuidString)")
                .execute()
                .value

            partnerships = response
        } catch {
            syncError = error
        }
    }

    // MARK: - Config Management

    func updateConfig(_ newConfig: AccountabilityConfig) async throws {
        guard supabase.isAuthenticated else { return }

        try await supabase.client
            .from("accountability_config")
            .upsert(newConfig, onConflict: "user_id")
            .execute()

        config = newConfig
        saveLocalConfig()

        if newConfig.isEnabled && !activePartners.isEmpty {
            onAccountabilityActivated?()
        } else {
            onAccountabilityDeactivated?()
        }
    }

    func setEnabled(_ enabled: Bool) async throws {
        guard var currentConfig = config else { return }
        currentConfig.isEnabled = enabled
        try await updateConfig(currentConfig)
    }
}
