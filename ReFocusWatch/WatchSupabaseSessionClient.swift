import Foundation
import Supabase

enum WatchSupabaseSessionClientError: LocalizedError {
    case premiumRequired

    var errorDescription: String? {
        "An active yearly plan is required to sync across devices."
    }
}

private struct WatchSessionCommandResult: Decodable {
    let state: WatchSessionSnapshot

    enum CodingKeys: String, CodingKey {
        case state = "timer_state"
    }
}

private struct WatchBlockedWebsiteRow: Decodable {
    let domain: String
    let deletedAt: String?

    enum CodingKeys: String, CodingKey {
        case domain
        case deletedAt = "deleted_at"
    }
}

@MainActor
final class WatchSupabaseSessionClient {
    static let shared = WatchSupabaseSessionClient()

    private let client = SupabaseClient(
        supabaseURL: URL(string: "https://trtysmntvmxawafvedyt.supabase.co")!,
        supabaseKey: "sb_publishable_pAJFvkv8ZYqGuqxup1GnHg_nx9TfOMf"
    )
    private let deviceId: String

    private init() {
        let key = "watch.device.identifier"
        if let saved = UserDefaults.standard.string(forKey: key) {
            deviceId = saved
        } else {
            let created = "watch-\(UUID().uuidString.lowercased())"
            UserDefaults.standard.set(created, forKey: key)
            deviceId = created
        }
    }

    var authenticatedUserId: UUID? {
        get async {
            try? await client.auth.session.user.id
        }
    }

    func signInWithApple(idToken: String, nonce: String) async throws {
        _ = try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: idToken, nonce: nonce)
        )
    }

    func fetchCurrent() async throws -> WatchSessionSnapshot {
        do {
            let snapshot: WatchSessionSnapshot = try await client
                .rpc("get_or_create_timer_state")
                .execute()
                .value

            guard snapshot.isActive,
                  let endTime = snapshot.endTime,
                  endTime <= Date() else {
                return snapshot
            }
            return try await command(
                rpc: "reconcile_expired_focus_session",
                params: [
                    "command_id": .string(UUID().uuidString),
                    "device_id": .string(deviceId),
                ]
            )
        } catch {
            throw Self.mapped(error)
        }
    }

    func start(durationSeconds: Int) async throws -> WatchSessionSnapshot {
        let domains = try await fetchActiveWebsiteDomains()
        return try await command(
            rpc: "start_focus_session",
            params: [
                "command_id": .string(UUID().uuidString),
                "session_id": .string(UUID().uuidString),
                "duration_seconds": .integer(max(60, durationSeconds)),
                "mode_id": .null,
                "mode_name": .string("Watch Focus"),
                "mode_icon": .string("applewatch"),
                "active_website_domains": .array(domains.map(AnyJSON.string)),
                "protection_level": .string("soft"),
                "minimum_exit_at": .null,
                "origin_device_id": .string(deviceId),
            ]
        )
    }

    private func fetchActiveWebsiteDomains() async throws -> [String] {
        let rows: [WatchBlockedWebsiteRow]
        do {
            rows = try await client
                .from("blocked_websites")
                .select("domain,deleted_at")
                .execute()
                .value
        } catch {
            throw Self.mapped(error)
        }

        return Array(Set(
            rows
                .filter { $0.deletedAt == nil }
                .map(\.domain)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty }
        ))
        .sorted()
    }

    func extend(
        seconds: Int,
        expectedSessionId: UUID,
        expectedVersion: Int64
    ) async throws -> WatchSessionSnapshot {
        return try await command(
            rpc: "extend_focus_session",
            params: [
                "command_id": .string(UUID().uuidString),
                "expected_session_id": .string(expectedSessionId.uuidString),
                "expected_version": .integer(Int(expectedVersion)),
                "extension_seconds": .integer(max(1, seconds)),
                "device_id": .string(deviceId),
            ]
        )
    }

    func stopSoftSession(
        expectedSessionId: UUID,
        expectedVersion: Int64
    ) async throws -> WatchSessionSnapshot {
        return try await command(
            rpc: "stop_focus_session",
            params: [
                "command_id": .string(UUID().uuidString),
                "expected_session_id": .string(expectedSessionId.uuidString),
                "expected_version": .integer(Int(expectedVersion)),
                "completion_reason": .string("user_ended"),
                "device_id": .string(deviceId),
            ]
        )
    }

    private func command(rpc: String, params: JSONObject) async throws -> WatchSessionSnapshot {
        do {
            let results: [WatchSessionCommandResult] = try await client
                .rpc(rpc, params: params)
                .execute()
                .value
            guard let result = results.first else {
                throw WatchConnectivityClientError.invalidReply
            }
            return result.state
        } catch {
            throw Self.mapped(error)
        }
    }

    private static func mapped(_ error: Error) -> Error {
        let description = "\(error.localizedDescription) \(String(describing: error))"
        if description.localizedCaseInsensitiveContains("Active Premium entitlement required") {
            return WatchSupabaseSessionClientError.premiumRequired
        }
        return error
    }
}
