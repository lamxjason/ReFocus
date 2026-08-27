import Foundation
import WatchConnectivity

enum WatchConnectivityClientError: LocalizedError {
    case unavailable
    case invalidReply
    case phoneRequiresAttention(String)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "The paired iPhone is not reachable."
        case .invalidReply:
            return "The iPhone returned an unreadable session."
        case .phoneRequiresAttention(let message):
            return message
        }
    }
}

@MainActor
final class WatchConnectivityClient: NSObject, ObservableObject, WCSessionDelegate {
    private struct Reply: @unchecked Sendable {
        let propertyList: [String: Any]
    }

    private struct Failure: @unchecked Sendable {
        let error: Error
    }

    static let shared = WatchConnectivityClient()

    @Published private(set) var isReachable = false
    @Published private(set) var latestOwnerId: UUID?
    var onSnapshot: ((WatchSessionSnapshot) -> Void)?
    var onReachabilityChanged: ((Bool) -> Void)?

    private let session: WCSession?

    private override init() {
        session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
        session?.delegate = self
        session?.activate()
        isReachable = session?.isReachable == true
    }

    func start(
        durationSeconds: Int,
        expectedOwnerId: UUID
    ) async throws -> WatchSessionSnapshot {
        try await request([
            "action": "start",
            "duration_seconds": max(60, durationSeconds),
            "expected_owner_id": expectedOwnerId.uuidString,
        ])
    }

    func extend(
        seconds: Int,
        expectedSessionId: UUID,
        expectedVersion: Int64
    ) async throws -> WatchSessionSnapshot {
        try await request([
            "action": "extend",
            "extension_seconds": max(1, seconds),
            "expected_session_id": expectedSessionId.uuidString,
            "expected_version": NSNumber(value: expectedVersion),
        ])
    }

    func stopSoftSession(
        expectedSessionId: UUID,
        expectedVersion: Int64
    ) async throws -> WatchSessionSnapshot {
        try await request([
            "action": "stop_soft",
            "expected_session_id": expectedSessionId.uuidString,
            "expected_version": NSNumber(value: expectedVersion),
        ])
    }

    func refresh() async throws -> WatchSessionSnapshot {
        try await request(["action": "refresh"])
    }

    func continueStrictExitOnIPhone() async throws {
        _ = try await requestReply(["action": "continue_strict_exit"])
    }

    private func request(_ message: [String: Any]) async throws -> WatchSessionSnapshot {
        let reply = try await requestReply(message)
        if let error = reply["error"] as? String {
            throw WatchConnectivityClientError.phoneRequiresAttention(error)
        }
        guard let payload = reply["session"] as? [String: Any],
              let snapshot = WatchSessionSnapshot(propertyList: payload) else {
            throw WatchConnectivityClientError.invalidReply
        }
        latestOwnerId = snapshot.ownerId
        return snapshot
    }

    private func requestReply(_ message: [String: Any]) async throws -> [String: Any] {
        guard let session, session.isReachable else {
            throw WatchConnectivityClientError.unavailable
        }

        let reply = try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Reply, Error>) in
            let replyHandler: @Sendable ([String: Any]) -> Void = { propertyList in
                let reply = Reply(propertyList: propertyList)
                Task { @MainActor in
                    continuation.resume(returning: reply)
                }
            }
            let errorHandler: @Sendable (Error) -> Void = { error in
                let failure = Failure(error: error)
                Task { @MainActor in
                    continuation.resume(throwing: failure.error)
                }
            }

            session.sendMessage(
                message,
                replyHandler: replyHandler,
                errorHandler: errorHandler
            )
        }
        return reply.propertyList
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        let reachable = activationState == .activated && session.isReachable
        Task { @MainActor [weak self] in
            guard let self else { return }
            if activationState == .activated {
                try? self.session?.updateApplicationContext(["watchReady": true])
            }
            isReachable = reachable
            onReachabilityChanged?(reachable)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in
            isReachable = reachable
            onReachabilityChanged?(reachable)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveApplicationContext applicationContext: [String: Any]
    ) {
        guard let payload = applicationContext["session"] as? [String: Any],
              let snapshot = WatchSessionSnapshot(propertyList: payload) else {
            return
        }
        Task { @MainActor in
            latestOwnerId = snapshot.ownerId
            onSnapshot?(snapshot)
        }
    }
}

extension WatchSessionSnapshot {
    init?(propertyList: [String: Any]) {
        guard let isActive = propertyList["is_active"] as? Bool else { return nil }

        self.init(
            ownerId: (propertyList["user_id"] as? String).flatMap(UUID.init),
            isActive: isActive,
            startTime: Self.date(propertyList["start_time"]),
            endTime: Self.date(propertyList["end_time"]),
            activeSessionId: (propertyList["active_session_id"] as? String).flatMap(UUID.init),
            stateVersion: (propertyList["state_version"] as? NSNumber)?.int64Value ?? 0,
            protectionLevel: propertyList["protection_level"] as? String ?? "soft",
            modeName: propertyList["mode_name"] as? String
        )
    }

    var propertyList: [String: Any] {
        var value: [String: Any] = [
            "is_active": isActive,
            "state_version": NSNumber(value: stateVersion),
            "protection_level": protectionLevel,
        ]
        if let ownerId { value["user_id"] = ownerId.uuidString }
        if let startTime { value["start_time"] = Self.iso8601String(from: startTime) }
        if let endTime { value["end_time"] = Self.iso8601String(from: endTime) }
        if let activeSessionId { value["active_session_id"] = activeSessionId.uuidString }
        if let modeName { value["mode_name"] = modeName }
        return value
    }

    private static func date(_ value: Any?) -> Date? {
        guard let string = value as? String else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: string)
    }

    private static func iso8601String(from date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }
}
