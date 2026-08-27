#if os(iOS)
import Combine
import Foundation
import WatchConnectivity

@MainActor
final class PhoneWatchConnectivityBridge: NSObject, ObservableObject, WCSessionDelegate {
    private struct IncomingMessage: @unchecked Sendable {
        let propertyList: [String: Any]
    }

    private struct MessageReply: @unchecked Sendable {
        let send: ([String: Any]) -> Void
    }

    static let shared = PhoneWatchConnectivityBridge()

    private let timerManager = TimerSyncManager.shared
    private let websiteManager = WebsiteSyncManager.shared
    private var session: WCSession?
    private var timerStateCancellable: AnyCancellable?
    private var hasStarted = false

    private override init() {
        super.init()
    }

    func start() {
        guard !hasStarted, WCSession.isSupported() else { return }
        hasStarted = true

        let session = WCSession.default
        self.session = session
        session.delegate = self
        session.activate()

        timerStateCancellable = timerManager.$timerState
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.publishCurrentSession()
                }
            }
        publishCurrentSession()
    }

    private func handle(_ message: [String: Any]) async -> [String: Any] {
        guard let action = message["action"] as? String else {
            return ["error": "Unknown Watch command."]
        }

        do {
            switch action {
            case "start":
                if let error = validateExpectedOwner(message) {
                    return ["error": error]
                }
                let duration = max(60, message["duration_seconds"] as? Int ?? 25 * 60)
                try await timerManager.startTimer(
                    duration: TimeInterval(duration),
                    modeName: "Watch Focus",
                    modeIcon: "applewatch",
                    activeWebsiteDomains: websiteManager.blockedWebsites.map(\.domain).sorted(),
                    isStrict: false
                )
                if let message = timerManager.lastAdoptedStartMessage, !message.isEmpty {
                    publishCurrentSession()
                    return [
                        "session": currentSessionPropertyList,
                        "message": message
                    ]
                }
            case "extend":
                if let error = validateCommandTarget(message) {
                    return ["error": error]
                }
                let seconds = max(1, message["extension_seconds"] as? Int ?? 5 * 60)
                try await timerManager.extendTimer(by: TimeInterval(seconds))
            case "stop_soft":
                if let error = validateCommandTarget(message) {
                    return ["error": error]
                }
                guard !timerManager.isCurrentSessionStrict else {
                    return ["error": "Continue on iPhone to leave a locked session."]
                }
                try await timerManager.stopTimer(reason: .userEnded)
            case "continue_strict_exit":
                queueStrictExitOnIPhone()
            case "refresh":
                break
            default:
                return ["error": "Unknown Watch command."]
            }
        } catch {
            return ["error": error.localizedDescription]
        }

        publishCurrentSession()
        return ["session": currentSessionPropertyList]
    }

    private func validateExpectedOwner(_ message: [String: Any]) -> String? {
        guard let expectedOwnerIdValue = message["expected_owner_id"] as? String,
              let expectedOwnerId = UUID(uuidString: expectedOwnerIdValue) else {
            return "Refresh ReFocus on Apple Watch before starting Focus."
        }
        guard SupabaseManager.shared.isAuthenticated,
              let currentOwnerId = SupabaseManager.shared.currentUserId else {
            return "Sign in on iPhone before starting Focus from Apple Watch."
        }
        guard currentOwnerId == expectedOwnerId else {
            return "Sign in with the same Apple Account on iPhone and Apple Watch."
        }
        return nil
    }

    private func validateCommandTarget(_ message: [String: Any]) -> String? {
        guard let expectedSessionIdValue = message["expected_session_id"] as? String,
              let expectedSessionId = UUID(uuidString: expectedSessionIdValue),
              let expectedVersion = (message["expected_version"] as? NSNumber)?.int64Value else {
            return "Refresh ReFocus on Apple Watch before changing this session."
        }
        guard let state = timerManager.timerState, state.isActive else {
            return "This focus has already ended. Refresh ReFocus on Apple Watch."
        }

        let activeSessionId = state.activeSessionId ?? state.id
        guard activeSessionId == expectedSessionId,
              state.stateVersion == expectedVersion else {
            return "Focus changed on another device. Refresh ReFocus on Apple Watch."
        }
        return nil
    }

    private func queueStrictExitOnIPhone() {
        UserDefaults.standard.set("focus", forKey: ReFocusDeepLinkKey.pendingTab)
        UserDefaults.standard.set("focus", forKey: ReFocusDeepLinkKey.pendingScreen)
        NotificationCenter.default.post(
            name: .refocusNavigationRequest,
            object: nil,
            userInfo: [
                ReFocusDeepLinkKey.tab: "focus",
                ReFocusDeepLinkKey.screen: "focus",
            ]
        )
    }

    private func publishCurrentSession() {
        guard let session, session.activationState == .activated else { return }
        try? session.updateApplicationContext(["session": currentSessionPropertyList])
    }

    private var currentSessionPropertyList: [String: Any] {
        guard let state = timerManager.timerState else {
            var value: [String: Any] = [
                "is_active": false,
                "state_version": NSNumber(value: 0),
                "protection_level": "soft",
            ]
            if let userId = SupabaseManager.shared.currentUserId {
                value["user_id"] = userId.uuidString
            }
            return value
        }

        var value: [String: Any] = [
            "user_id": state.userId.uuidString,
            "is_active": state.isActive,
            "state_version": NSNumber(value: state.stateVersion),
            "protection_level": state.protectionLevel.rawValue,
        ]
        if let startTime = state.startTime {
            value["start_time"] = Self.iso8601String(from: startTime)
        }
        if let endTime = state.endTime {
            value["end_time"] = Self.iso8601String(from: endTime)
        }
        if let activeSessionId = state.activeSessionId {
            value["active_session_id"] = activeSessionId.uuidString
        }
        if let modeName = state.modeName {
            value["mode_name"] = modeName
        }
        return value
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            publishCurrentSession()
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        let incoming = IncomingMessage(propertyList: message)
        let reply = MessageReply(send: replyHandler)
        Task { @MainActor in
            reply.send(await handle(incoming.propertyList))
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    private static func iso8601String(from date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }
}
#endif
