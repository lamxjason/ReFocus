import Foundation
import Supabase

struct StartFocusSessionRequest: Sendable {
    let commandId: UUID
    let sessionId: UUID
    let durationSeconds: Int
    let modeId: UUID?
    let modeName: String?
    let modeIcon: String?
    let activeWebsiteDomains: [String]
    let protectionLevel: FocusProtectionLevel
    let minimumExitAt: Date?
    let originDeviceId: String
}

struct ExtendFocusSessionRequest: Sendable {
    let commandId: UUID
    let expectedSessionId: UUID
    let expectedVersion: Int64
    let extensionSeconds: Int
    let deviceId: String
}

struct StopFocusSessionRequest: Sendable {
    let commandId: UUID
    let expectedSessionId: UUID
    let expectedVersion: Int64
    let completionReason: FocusSessionEndReason
    let deviceId: String
}

struct FocusSessionCommandResult: Codable, Equatable, Sendable {
    let outcome: FocusSessionCommandOutcome
    let state: SharedTimerState

    enum CodingKeys: String, CodingKey {
        case outcome
        case state = "timer_state"
    }
}

@MainActor
protocol FocusSessionRemoteClient {
    func start(_ request: StartFocusSessionRequest) async throws -> FocusSessionCommandResult
    func extend(_ request: ExtendFocusSessionRequest) async throws -> FocusSessionCommandResult
    func stop(_ request: StopFocusSessionRequest) async throws -> FocusSessionCommandResult
    func reconcileExpiry(commandId: UUID, deviceId: String) async throws -> FocusSessionCommandResult
    func fetchCurrent() async throws -> SharedTimerState
}

enum FocusSessionRemoteClientError: LocalizedError {
    case missingCommandResult

    var errorDescription: String? {
        switch self {
        case .missingCommandResult:
            return "The focus service did not return an authoritative session."
        }
    }
}

@MainActor
final class SupabaseFocusSessionRemoteClient: FocusSessionRemoteClient {
    private let supabase: SupabaseManager

    init(supabase: SupabaseManager = .shared) {
        self.supabase = supabase
    }

    func start(_ request: StartFocusSessionRequest) async throws -> FocusSessionCommandResult {
        try await commandResult(
            rpc: "start_focus_session",
            params: [
                "command_id": .string(request.commandId.uuidString),
                "session_id": .string(request.sessionId.uuidString),
                "duration_seconds": .integer(request.durationSeconds),
                "mode_id": request.modeId.map { .string($0.uuidString) } ?? .null,
                "mode_name": request.modeName.map(AnyJSON.string) ?? .null,
                "mode_icon": request.modeIcon.map(AnyJSON.string) ?? .null,
                "active_website_domains": .array(request.activeWebsiteDomains.map(AnyJSON.string)),
                "protection_level": .string(request.protectionLevel.rawValue),
                "minimum_exit_at": request.minimumExitAt.map {
                    .string(Self.iso8601.string(from: $0))
                } ?? .null,
                "origin_device_id": .string(request.originDeviceId),
            ]
        )
    }

    func extend(_ request: ExtendFocusSessionRequest) async throws -> FocusSessionCommandResult {
        try await commandResult(
            rpc: "extend_focus_session",
            params: [
                "command_id": .string(request.commandId.uuidString),
                "expected_session_id": .string(request.expectedSessionId.uuidString),
                "expected_version": .integer(Int(request.expectedVersion)),
                "extension_seconds": .integer(request.extensionSeconds),
                "device_id": .string(request.deviceId),
            ]
        )
    }

    func stop(_ request: StopFocusSessionRequest) async throws -> FocusSessionCommandResult {
        try await commandResult(
            rpc: "stop_focus_session",
            params: [
                "command_id": .string(request.commandId.uuidString),
                "expected_session_id": .string(request.expectedSessionId.uuidString),
                "expected_version": .integer(Int(request.expectedVersion)),
                "completion_reason": .string(request.completionReason.rawValue),
                "device_id": .string(request.deviceId),
            ]
        )
    }

    func reconcileExpiry(
        commandId: UUID,
        deviceId: String
    ) async throws -> FocusSessionCommandResult {
        try await commandResult(
            rpc: "reconcile_expired_focus_session",
            params: [
                "command_id": .string(commandId.uuidString),
                "device_id": .string(deviceId),
            ]
        )
    }

    func fetchCurrent() async throws -> SharedTimerState {
        try await supabase.client
            .rpc("get_or_create_timer_state")
            .execute()
            .value
    }

    private func commandResult(
        rpc: String,
        params: JSONObject
    ) async throws -> FocusSessionCommandResult {
        let results: [FocusSessionCommandResult] = try await supabase.client
            .rpc(rpc, params: params)
            .execute()
            .value
        guard let result = results.first else {
            throw FocusSessionRemoteClientError.missingCommandResult
        }
        return result
    }

    private static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}
