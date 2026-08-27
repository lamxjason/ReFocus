import Combine
import Foundation
import WidgetKit

struct WatchSessionSnapshot: Codable, Equatable, Sendable {
    let ownerId: UUID?
    let isActive: Bool
    let startTime: Date?
    let endTime: Date?
    let activeSessionId: UUID?
    let stateVersion: Int64
    let protectionLevel: String
    let modeName: String?

    enum CodingKeys: String, CodingKey {
        case ownerId = "user_id"
        case isActive = "is_active"
        case startTime = "start_time"
        case endTime = "end_time"
        case activeSessionId = "active_session_id"
        case stateVersion = "state_version"
        case protectionLevel = "protection_level"
        case modeName = "mode_name"
    }

    var isStrict: Bool {
        protectionLevel == "strict"
    }

    static let inactive = WatchSessionSnapshot(
        ownerId: nil,
        isActive: false,
        startTime: nil,
        endTime: nil,
        activeSessionId: nil,
        stateVersion: 0,
        protectionLevel: "soft",
        modeName: nil
    )
}

enum WatchPendingCommand: String, Codable, Equatable, Sendable {
    case start
    case extend
    case stop
    case refresh
}

enum WatchSessionState: Equatable, Sendable {
    case signedOut
    case idle
    case pending(WatchPendingCommand)
    case active(WatchSessionSnapshot)
    case disconnected(WatchSessionSnapshot?)
    case completed
}

@MainActor
protocol WatchFocusSessionControlling: AnyObject {
    var state: WatchSessionState { get }
    func start(durationSeconds: Int) async
    func extend(seconds: Int) async
    func stopSoftSession() async
    func refresh() async
}

@MainActor
final class WatchSessionModel: ObservableObject, WatchFocusSessionControlling {
    private enum SnapshotAdmission {
        case applied
        case stale
        case ownerMismatch
    }

    private static let sameAccountMessage =
        "Sign in with the same Apple Account on iPhone and Apple Watch."

    @Published private(set) var state: WatchSessionState = .idle
    @Published var selectedDurationMinutes: Double = 25
    @Published private(set) var errorMessage: String?

    private let connectivity: WatchConnectivityClient
    private let directClient: WatchSupabaseSessionClient
    private var latestSnapshot: WatchSessionSnapshot?
    private var requestGeneration: UInt64 = 0
    private var hasCompletedInitialRefresh = false
    #if DEBUG
    private var isUsingQAPreviewState = false
    #endif

    init(
        connectivity: WatchConnectivityClient = .shared,
        directClient: WatchSupabaseSessionClient = .shared
    ) {
        self.connectivity = connectivity
        self.directClient = directClient
        connectivity.onSnapshot = { [weak self] snapshot in
            Task { @MainActor [weak self] in
                await self?.receivePassiveSnapshot(snapshot)
            }
        }
        connectivity.onReachabilityChanged = { [weak self] reachable in
            guard reachable else { return }
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }

    func start(durationSeconds: Int) async {
        let expectedOwnerId = latestSnapshot?.ownerId ?? connectivity.latestOwnerId
        let hasMatchingPhoneTransport = await shouldUsePhoneTransport(for: latestSnapshot)
        let usePhone = expectedOwnerId != nil && hasMatchingPhoneTransport
        await perform(.start) {
            if usePhone, let expectedOwnerId {
                return try await self.connectivity.start(
                    durationSeconds: durationSeconds,
                    expectedOwnerId: expectedOwnerId
                )
            }
            return try await self.directClient.start(durationSeconds: durationSeconds)
        }
    }

    func extend(seconds: Int) async {
        guard case .active(let snapshot) = state,
              let sessionId = snapshot.activeSessionId else {
            return
        }
        let usePhone = await shouldUsePhoneTransport(for: snapshot)
        await perform(.extend) {
            if usePhone {
                return try await self.connectivity.extend(
                    seconds: seconds,
                    expectedSessionId: sessionId,
                    expectedVersion: snapshot.stateVersion
                )
            }
            return try await self.directClient.extend(
                seconds: seconds,
                expectedSessionId: sessionId,
                expectedVersion: snapshot.stateVersion
            )
        }
    }

    func stopSoftSession() async {
        guard case .active(let snapshot) = state,
              !snapshot.isStrict,
              let sessionId = snapshot.activeSessionId else {
            return
        }
        let usePhone = await shouldUsePhoneTransport(for: snapshot)
        await perform(.stop) {
            if usePhone {
                return try await self.connectivity.stopSoftSession(
                    expectedSessionId: sessionId,
                    expectedVersion: snapshot.stateVersion
                )
            }
            return try await self.directClient.stopSoftSession(
                expectedSessionId: sessionId,
                expectedVersion: snapshot.stateVersion
            )
        }
    }

    func continueStrictExitOnIPhone() async {
        guard case .active(let snapshot) = state,
              await shouldUsePhoneTransport(for: snapshot) else {
            errorMessage = Self.sameAccountMessage
            return
        }
        do {
            try await connectivity.continueStrictExitOnIPhone()
            errorMessage = nil
        } catch {
            errorMessage = "Open ReFocus on iPhone to leave a locked session."
        }
    }

    func dismissCompletion() {
        state = .idle
        errorMessage = nil
    }

    func refresh() async {
        #if DEBUG
        guard !isUsingQAPreviewState else { return }
        #endif

        let generation = beginRequest()
        let previousState = state
        state = .pending(.refresh)
        errorMessage = nil

        do {
            let directOwnerId = await directClient.authenticatedUserId
            guard generation == requestGeneration else { return }

            let snapshot: WatchSessionSnapshot
            let expectedOwnerId: UUID?
            let allowOwnerRebinding: Bool
            var hasAccountMismatch = false

            if connectivity.isReachable {
                let phoneSnapshot = try await connectivity.refresh()
                guard generation == requestGeneration else { return }

                if let directOwnerId, phoneSnapshot.ownerId != directOwnerId {
                    snapshot = try await directClient.fetchCurrent()
                    expectedOwnerId = directOwnerId
                    allowOwnerRebinding = false
                    hasAccountMismatch = true
                } else {
                    snapshot = phoneSnapshot
                    expectedOwnerId = directOwnerId
                    allowOwnerRebinding = directOwnerId == nil
                }
            } else if let directOwnerId {
                snapshot = try await directClient.fetchCurrent()
                expectedOwnerId = directOwnerId
                allowOwnerRebinding = false
            } else {
                guard generation == requestGeneration else { return }
                latestSnapshot = nil
                state = .signedOut
                hasCompletedInitialRefresh = true
                WatchComplicationSnapshotStore.save(.inactive)
                return
            }
            guard generation == requestGeneration else { return }
            hasCompletedInitialRefresh = true

            switch adopt(
                snapshot,
                expectedOwnerId: expectedOwnerId,
                allowOwnerRebinding: allowOwnerRebinding,
                previousState: previousState
            ) {
            case .applied:
                if hasAccountMismatch {
                    errorMessage = Self.sameAccountMessage
                }
            case .stale:
                restoreAuthoritativeStateAfterRejection(previousState: previousState)
                errorMessage = "A newer focus is already confirmed."
            case .ownerMismatch:
                restoreAuthoritativeStateAfterRejection(previousState: previousState)
                errorMessage = Self.sameAccountMessage
            }
        } catch WatchSupabaseSessionClientError.premiumRequired {
            guard generation == requestGeneration else { return }
            hasCompletedInitialRefresh = true
            restoreAuthoritativeStateAfterRejection(previousState: previousState)
            errorMessage = "An active yearly plan is required to sync across devices."
        } catch {
            guard generation == requestGeneration else { return }
            hasCompletedInitialRefresh = true
            state = .disconnected(latestSnapshot)
            errorMessage = "Session status is temporarily unavailable."
        }
    }

    func completeAppleSignIn(idToken: String, nonce: String) async throws {
        try await directClient.signInWithApple(idToken: idToken, nonce: nonce)
        _ = beginRequest()
        latestSnapshot = nil
        hasCompletedInitialRefresh = false
        WatchComplicationSnapshotStore.save(.inactive)
        await refresh()
    }

    #if DEBUG
    func applyQAPreviewState(_ previewState: String) {
        isUsingQAPreviewState = true
        let activeSnapshot = WatchSessionSnapshot(
            ownerId: UUID(uuidString: "11111111-2222-4333-8444-555555555555"),
            isActive: true,
            startTime: Date().addingTimeInterval(-8 * 60),
            endTime: Date().addingTimeInterval(17 * 60),
            activeSessionId: UUID(uuidString: "E3FB71E5-EB13-4EBB-A2F2-E2B912C1C2F0"),
            stateVersion: 42,
            protectionLevel: previewState == "active-strict" ? "strict" : "soft",
            modeName: "Deep work"
        )

        errorMessage = nil
        switch previewState {
        case "signed-out":
            state = .signedOut
        case "pending":
            state = .pending(.start)
        case "active-soft", "active-strict":
            latestSnapshot = activeSnapshot
            state = .active(activeSnapshot)
        case "disconnected":
            latestSnapshot = activeSnapshot
            state = .disconnected(activeSnapshot)
            errorMessage = "Session status is temporarily unavailable."
        case "completed":
            state = .completed
        default:
            state = .idle
        }
    }
    #endif

    private func perform(
        _ command: WatchPendingCommand,
        operation: () async throws -> WatchSessionSnapshot
    ) async {
        let generation = beginRequest()
        let previousState = state
        let expectedOwnerId = latestSnapshot?.ownerId
        state = .pending(command)
        errorMessage = nil

        do {
            let snapshot = try await operation()
            guard generation == requestGeneration else { return }
            switch adopt(
                snapshot,
                expectedOwnerId: expectedOwnerId,
                previousState: previousState
            ) {
            case .applied:
                break
            case .stale:
                restoreAuthoritativeStateAfterRejection(previousState: previousState)
                errorMessage = "Focus changed on another device. Refresh ReFocus."
            case .ownerMismatch:
                restoreAuthoritativeStateAfterRejection(previousState: previousState)
                errorMessage = Self.sameAccountMessage
            }
        } catch WatchConnectivityClientError.phoneRequiresAttention(let message) {
            guard generation == requestGeneration else { return }
            restoreAuthoritativeStateAfterRejection(previousState: previousState)
            errorMessage = message
        } catch WatchSupabaseSessionClientError.premiumRequired {
            guard generation == requestGeneration else { return }
            restoreAuthoritativeStateAfterRejection(previousState: previousState)
            errorMessage = "An active yearly plan is required to sync across devices."
        } catch {
            guard generation == requestGeneration else { return }
            state = .disconnected(latestSnapshot)
            errorMessage = "The command was not confirmed. Pull down to refresh."
        }
    }

    private func beginRequest() -> UInt64 {
        requestGeneration &+= 1
        return requestGeneration
    }

    private func shouldUsePhoneTransport(for snapshot: WatchSessionSnapshot?) async -> Bool {
        guard connectivity.isReachable,
              let phoneOwnerId = connectivity.latestOwnerId else {
            return false
        }

        if let directOwnerId = await directClient.authenticatedUserId {
            guard phoneOwnerId == directOwnerId else { return false }
            return snapshot?.ownerId.map { $0 == directOwnerId } ?? true
        }

        if let snapshotOwnerId = snapshot?.ownerId {
            return snapshotOwnerId == phoneOwnerId
        }
        return true
    }

    private func receivePassiveSnapshot(_ snapshot: WatchSessionSnapshot) async {
        guard hasCompletedInitialRefresh else { return }
        if case .pending = state { return }

        let generation = requestGeneration
        let directOwnerId = await directClient.authenticatedUserId
        guard generation == requestGeneration else { return }

        if let directOwnerId, snapshot.ownerId != directOwnerId {
            errorMessage = Self.sameAccountMessage
            return
        }

        let previousState = state
        switch adopt(
            snapshot,
            expectedOwnerId: directOwnerId,
            allowOwnerRebinding: directOwnerId == nil,
            previousState: previousState
        ) {
        case .applied:
            errorMessage = nil
        case .stale:
            restoreAuthoritativeStateAfterRejection(previousState: previousState)
        case .ownerMismatch:
            restoreAuthoritativeStateAfterRejection(previousState: previousState)
            errorMessage = Self.sameAccountMessage
        }
    }

    private func restoreAuthoritativeStateAfterRejection(previousState: WatchSessionState) {
        if case .completed = previousState {
            state = .completed
            return
        }
        if let latestSnapshot, latestSnapshot.isActive {
            state = .active(latestSnapshot)
        } else if case .signedOut = previousState, latestSnapshot == nil {
            state = .signedOut
        } else {
            state = .idle
        }
    }

    @discardableResult
    private func adopt(
        _ snapshot: WatchSessionSnapshot,
        expectedOwnerId: UUID? = nil,
        allowOwnerRebinding: Bool = false,
        previousState: WatchSessionState? = nil
    ) -> SnapshotAdmission {
        if let expectedOwnerId, snapshot.ownerId != expectedOwnerId {
            return .ownerMismatch
        }

        let ownerChanged = latestSnapshot.map { $0.ownerId != snapshot.ownerId } ?? false
        if ownerChanged, !allowOwnerRebinding {
            return .ownerMismatch
        }
        if let latestSnapshot,
           !ownerChanged,
           snapshot.stateVersion < latestSnapshot.stateVersion {
            return .stale
        }

        let wasActive = !ownerChanged && latestSnapshot?.isActive == true
        let wasShowingCompletion: Bool
        if !ownerChanged, case .completed = previousState ?? state {
            wasShowingCompletion = true
        } else {
            wasShowingCompletion = false
        }
        latestSnapshot = snapshot
        WatchComplicationSnapshotStore.save(snapshot)

        if snapshot.isActive {
            state = .active(snapshot)
        } else if wasActive || wasShowingCompletion {
            state = .completed
        } else {
            state = .idle
        }
        return .applied
    }
}

private enum WatchComplicationSnapshotStore {
    static func save(_ snapshot: WatchSessionSnapshot) {
        let defaults = UserDefaults(suiteName: "group.com.refocus.shared")
        defaults?.set(snapshot.isActive, forKey: "watch.complication.isActive")
        defaults?.set(snapshot.endTime, forKey: "watch.complication.endTime")
        defaults?.set(snapshot.isStrict, forKey: "watch.complication.isStrict")
        defaults?.set(Date(), forKey: "watch.complication.updatedAt")
        WidgetCenter.shared.reloadTimelines(ofKind: "ReFocusWatchWidget")
    }
}
