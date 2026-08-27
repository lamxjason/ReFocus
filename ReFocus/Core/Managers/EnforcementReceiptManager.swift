import Combine
import Foundation
import Supabase
#if os(iOS)
import UIKit
#endif

/// Privacy-safe result for one local enforcement layer.
///
/// The outcome deliberately carries only a target count. Opaque Screen Time
/// tokens, bundle identifiers, app names, and browsing data never leave the
/// device.
struct LocalEnforcementLayerOutcome: Equatable, Sendable {
    let targetCount: Int
    let state: EnforcementState
    let reasonCode: EnforcementReasonCode

    static func inactive(previousTargetCount: Int = 0) -> Self {
        Self(targetCount: previousTargetCount, state: .inactive, reasonCode: .none)
    }
}

/// A verified, local-only snapshot returned after the platform APIs have
/// accepted (or rejected) the requested app and website policy.
struct LocalEnforcementSnapshot: Equatable, Sendable {
    let sessionId: UUID
    let websitePolicyFingerprint: String
    let localAppCount: Int
    let websiteCount: Int
    let appEnforcementState: EnforcementState
    let websiteEnforcementState: EnforcementState
    let reasonCode: EnforcementReasonCode
    let verifiedAt: Date

    var isFullyInactive: Bool {
        appEnforcementState == .inactive &&
            websiteEnforcementState == .inactive
    }

    init(
        sessionId: UUID,
        activeWebsiteDomains: Set<String>,
        appOutcome: LocalEnforcementLayerOutcome,
        websiteOutcome: LocalEnforcementLayerOutcome,
        verifiedAt: Date = Date()
    ) {
        let policy = WebsitePolicySnapshot(domains: activeWebsiteDomains, updatedAt: verifiedAt)
        self.sessionId = sessionId
        websitePolicyFingerprint = policy.fingerprint
        localAppCount = max(0, appOutcome.targetCount)
        websiteCount = max(0, websiteOutcome.targetCount)
        appEnforcementState = appOutcome.state
        websiteEnforcementState = websiteOutcome.state
        reasonCode = Self.preferredReason(app: appOutcome, website: websiteOutcome)
        self.verifiedAt = verifiedAt
    }

    private static func preferredReason(
        app: LocalEnforcementLayerOutcome,
        website: LocalEnforcementLayerOutcome
    ) -> EnforcementReasonCode {
        if app.reasonCode != .none {
            return app.reasonCode
        }
        return website.reasonCode
    }
}

/// Keeps platform-specific API behavior behind a testable reporting boundary.
/// A caller cannot publish an "active" receipt until one of these async
/// methods returns its verified snapshot.
@MainActor
protocol PlatformEnforcementReporting {
    func activate(for session: SharedTimerState) async -> LocalEnforcementSnapshot
    func refresh(for session: SharedTimerState) async -> LocalEnforcementSnapshot
    func deactivate(sessionId: UUID) async -> LocalEnforcementSnapshot
}

@MainActor
final class EnforcementReceiptManager: ObservableObject {
    static let shared = EnforcementReceiptManager()

    @Published private(set) var localSnapshot: LocalEnforcementSnapshot?
    @Published private(set) var receipts: [EnforcementReceipt] = []

    private let supabase = SupabaseManager.shared
    private let premium = PremiumManager.shared
    private let tableName = "session_device_receipts"
    private var activeSession: SharedTimerState?
    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var subscriptionID = UUID()

    private init() {}

    /// Publish intent before any asynchronous platform configuration begins.
    /// The supplied snapshot is produced locally and contains counts only.
    func publishPreparing(
        _ snapshot: LocalEnforcementSnapshot,
        for session: SharedTimerState
    ) async {
        activeSession = session
        localSnapshot = snapshot
        receipts.removeAll { $0.sessionId != session.sessionId }
        await persist(snapshot, for: session)
    }

    /// Publish only a snapshot returned by `PlatformEnforcementReporting`.
    func publish(
        _ snapshot: LocalEnforcementSnapshot,
        for session: SharedTimerState
    ) async {
        guard snapshot.sessionId == session.sessionId else { return }
        activeSession = session
        localSnapshot = snapshot
        await persist(snapshot, for: session)
    }

    /// Keep the final inactive/failed clearing receipt available after the
    /// shared timer row itself becomes inactive.
    func publishDeactivation(
        _ snapshot: LocalEnforcementSnapshot,
        for session: SharedTimerState
    ) async {
        guard snapshot.sessionId == session.sessionId else { return }
        localSnapshot = snapshot
        await persist(snapshot, for: session)
        if activeSession?.sessionId == session.sessionId {
            activeSession = nil
        }
    }

    func subscribe() async throws {
        try await subscribe(requiresPaidAccess: true)
    }

    /// Retain only session-scoped receipt visibility after an entitlement
    /// lapse so the final inactive receipt can converge across devices.
    func subscribeForActiveSessionCleanup() async throws {
        try await subscribe(requiresPaidAccess: false)
    }

    private func subscribe(requiresPaidAccess: Bool) async throws {
        await unsubscribe()
        guard supabase.isAuthenticated else { return }
        if requiresPaidAccess {
            guard premium.canUsePremiumSync else { return }
        }

        let userId = try supabase.requireUserId()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        let channel = supabase.client.realtimeV2.channel(
            "session-device-receipts-\(userId.uuidString)"
        )
        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: tableName,
            filter: .eq("user_id", value: userId)
        )

        try await channel.subscribeWithError()
        guard self.subscriptionID == subscriptionID else {
            await channel.unsubscribe()
            return
        }

        realtimeTask = Task { [weak self] in
            for await change in changes {
                await self?.handleRealtimeChange(change)
            }
        }
        realtimeChannel = channel

        if let sessionId = activeSession?.sessionId {
            try await fetchReceipts(for: sessionId, userId: userId)
        }
    }

    func unsubscribe() async {
        subscriptionID = UUID()
        realtimeTask?.cancel()
        realtimeTask = nil
        await realtimeChannel?.unsubscribe()
        realtimeChannel = nil
    }

    func clearLocalState() {
        activeSession = nil
        localSnapshot = nil
        receipts = []
    }

    private func persist(
        _ snapshot: LocalEnforcementSnapshot,
        for session: SharedTimerState
    ) async {
        let matchesActiveSession =
            activeSession?.sessionId == session.sessionId ||
            localSnapshot?.sessionId == session.sessionId
        guard PremiumSyncAccessPolicy.canPersistSessionCleanup(
            authenticated: supabase.isAuthenticated,
            hasAccountScopedPremium: premium.canUsePremiumSync,
            matchesActiveSession: matchesActiveSession
        ) else {
            return
        }

        do {
            let userId = try supabase.requireUserId()
            let receipt = EnforcementReceipt(
                sessionId: session.sessionId,
                deviceId: DeviceInfo.currentDeviceId,
                platform: Self.currentPlatform,
                websitePolicyFingerprint: snapshot.websitePolicyFingerprint,
                localAppCount: snapshot.localAppCount,
                websiteCount: snapshot.websiteCount,
                appEnforcementState: snapshot.appEnforcementState,
                websiteEnforcementState: snapshot.websiteEnforcementState,
                reasonCode: snapshot.reasonCode,
                serverFreshnessAt: nil
            )
            let payload = EnforcementReceiptWrite(
                receipt: receipt,
                userId: userId
            )

            try await supabase.client
                .from("session_device_receipts")
                .upsert(
                    payload,
                    onConflict: "session_id,device_id",
                    returning: .minimal
                )
                .execute()

            try await fetchReceipts(for: session.sessionId, userId: userId)
        } catch {
            // Local truth remains useful even when an offline/local-only
            // session has no authoritative server row to attach to.
        }
    }

    private func fetchReceipts(for sessionId: UUID, userId: UUID) async throws {
        let records: [EnforcementReceipt] = try await supabase.client
            .from(tableName)
            .select()
            .eq("user_id", value: userId.uuidString)
            .eq("session_id", value: sessionId.uuidString)
            .order("server_freshness_at", ascending: false)
            .execute()
            .value

        guard activeSession?.sessionId == sessionId ||
                localSnapshot?.sessionId == sessionId else {
            return
        }
        receipts = uniqueReceipts(records)
    }

    private func handleRealtimeChange(_ change: AnyAction) async {
        switch change {
        case .insert(let action):
            guard let receipt = try? action.decodeRecord(
                as: EnforcementReceipt.self,
                decoder: RealtimeJSONDecoder.decoder
            ) else { return }
            upsertLocalReceipt(receipt)
        case .update(let action):
            guard let receipt = try? action.decodeRecord(
                as: EnforcementReceipt.self,
                decoder: RealtimeJSONDecoder.decoder
            ) else { return }
            upsertLocalReceipt(receipt)
        case .delete(let action):
            guard let sessionId = action.oldRecord["session_id"]?.stringValue,
                  let deviceId = action.oldRecord["device_id"]?.stringValue else {
                return
            }
            receipts.removeAll {
                $0.sessionId.uuidString == sessionId && $0.deviceId == deviceId
            }
        }
    }

    private func upsertLocalReceipt(_ receipt: EnforcementReceipt) {
        guard receipt.sessionId == activeSession?.sessionId ||
                receipt.sessionId == localSnapshot?.sessionId else {
            return
        }

        if let index = receipts.firstIndex(where: {
            $0.sessionId == receipt.sessionId && $0.deviceId == receipt.deviceId
        }) {
            receipts[index] = receipt
        } else {
            receipts.append(receipt)
        }
        receipts = uniqueReceipts(receipts)
    }

    private func uniqueReceipts(_ records: [EnforcementReceipt]) -> [EnforcementReceipt] {
        var seen: Set<String> = []
        return records.filter {
            seen.insert("\($0.sessionId.uuidString):\($0.deviceId)").inserted
        }
    }

    private static var currentPlatform: EnforcementPlatform {
        #if os(iOS)
        return UIDevice.current.userInterfaceIdiom == .pad ? .iPadOS : .iOS
        #elseif os(macOS)
        return .macOS
        #else
        return .iOS
        #endif
    }
}

private struct EnforcementReceiptWrite: Encodable {
    let sessionId: UUID
    let userId: UUID
    let deviceId: String
    let platform: EnforcementPlatform
    let websitePolicyFingerprint: String
    let localAppCount: Int
    let websiteCount: Int
    let appEnforcementState: EnforcementState
    let websiteEnforcementState: EnforcementState
    let overallState: EnforcementState
    let reasonCode: EnforcementReasonCode

    enum CodingKeys: String, CodingKey {
        case sessionId = "session_id"
        case userId = "user_id"
        case deviceId = "device_id"
        case platform
        case websitePolicyFingerprint = "website_policy_fingerprint"
        case localAppCount = "local_app_count"
        case websiteCount = "website_count"
        case appEnforcementState = "app_enforcement_state"
        case websiteEnforcementState = "website_enforcement_state"
        case overallState = "overall_state"
        case reasonCode = "reason_code"
    }

    init(receipt: EnforcementReceipt, userId: UUID) {
        sessionId = receipt.sessionId
        self.userId = userId
        deviceId = receipt.deviceId
        platform = receipt.platform
        websitePolicyFingerprint = receipt.websitePolicyFingerprint
        localAppCount = receipt.localAppCount
        websiteCount = receipt.websiteCount
        appEnforcementState = receipt.appEnforcementState
        websiteEnforcementState = receipt.websiteEnforcementState
        overallState = receipt.overallState
        reasonCode = receipt.reasonCode
    }
}

enum EnforcementReportingError: LocalizedError {
    case failed(EnforcementReasonCode)

    var errorDescription: String? {
        switch self {
        case .failed(let reason):
            return switch reason {
            case .screenTimeDenied:
                "Screen Time permission is needed to block selected apps."
            case .safariExtensionDisabled:
                "Enable the ReFocus Safari extension to block saved websites."
            case .accessibilityDenied:
                "Accessibility permission is needed to block selected Mac apps."
            case .networkFilterUnavailable:
                "The Mac website filter is not available in this build."
            case .policyMismatch:
                "This device has not applied the latest website policy yet."
            case .internalError:
                "This device could not verify protection."
            case .none:
                "Protection is ready."
            }
        }
    }
}
