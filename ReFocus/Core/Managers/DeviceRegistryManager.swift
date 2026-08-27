import Combine
import Foundation
import Supabase

/// Registers and displays the devices attached to the current sync account.
@MainActor
final class DeviceRegistryManager: ObservableObject {
    static let shared = DeviceRegistryManager()

    @Published private(set) var devices: [DeviceInfo] = []
    @Published private(set) var isRegistering = false
    @Published private(set) var isLoading = false
    @Published private(set) var registryError: Error?
    @Published private(set) var lastRegisteredAt: Date?
    @Published private(set) var deviceIdBeingRemoved: String?
    @Published private(set) var isUsingPreviewDevicesForQA = false

    /// Presence for "Mac · iPhone" magic — 36h, not a week of stale ghosts.
    static let recentDeviceThreshold: TimeInterval = 36 * 60 * 60

    private let supabase = SupabaseManager.shared
    private var realtimeChannel: RealtimeChannelV2?
    private var realtimeTask: Task<Void, Never>?
    private var heartbeatTask: Task<Void, Never>?
    private var subscriptionID = UUID()
    /// Keep last_seen honest so "Mac · iPhone" magic stays true.
    private static let heartbeatInterval: TimeInterval = 15 * 60

    private init() {}

    var currentDevice: DeviceInfo? {
        devices.first { $0.deviceId == DeviceInfo.currentDeviceId }
    }

    var currentDeviceIsRegistered: Bool {
        currentDevice != nil
    }

    var otherDevices: [DeviceInfo] {
        devices.filter { $0.deviceId != DeviceInfo.currentDeviceId }
    }

    var hasOtherDevices: Bool {
        !otherDevices.isEmpty
    }

    var recentOtherDevices: [DeviceInfo] {
        otherDevices.filter { isRecentlySeen($0) }
    }

    var hasRecentlySeenOtherDevice: Bool {
        !recentOtherDevices.isEmpty
    }

    var recentWebsitePolicyMatchedDevices: [DeviceInfo] {
        recentOtherDevices.filter { websitePolicyMatches($0) }
    }

    var recentWebsitePolicyMismatchedDevices: [DeviceInfo] {
        guard let currentDevice,
              currentDevice.hasWebsitePolicySnapshot else {
            return []
        }

        return recentOtherDevices.filter { device in
            guard device.hasWebsitePolicySnapshot else { return false }
            return device.websitePolicyDomainCount != currentDevice.websitePolicyDomainCount ||
                device.websitePolicyFingerprint != currentDevice.websitePolicyFingerprint
        }
    }

    var recentWebsitePolicyUnknownDevices: [DeviceInfo] {
        guard let currentDevice,
              currentDevice.hasWebsitePolicySnapshot else {
            return recentOtherDevices
        }

        return recentOtherDevices.filter { !$0.hasWebsitePolicySnapshot }
    }

    var hasRecentWebsitePolicyMatch: Bool {
        !recentWebsitePolicyMatchedDevices.isEmpty
    }

    var hasRecentWebsitePolicyMismatch: Bool {
        !recentWebsitePolicyMismatchedDevices.isEmpty
    }

    var hasRecentWebsitePolicyUnknown: Bool {
        !recentWebsitePolicyUnknownDevices.isEmpty
    }

    var mostRecentOtherDevice: DeviceInfo? {
        otherDevices.sorted { $0.lastSeenAt > $1.lastSeenAt }.first
    }

    var mostRecentWebsitePolicyMatchedDevice: DeviceInfo? {
        recentWebsitePolicyMatchedDevices.sorted { $0.lastSeenAt > $1.lastSeenAt }.first
    }

    func isRecentlySeen(_ device: DeviceInfo, at date: Date = Date()) -> Bool {
        date.timeIntervalSince(device.lastSeenAt) <= Self.recentDeviceThreshold
    }

    func websitePolicyMatches(_ device: DeviceInfo) -> Bool {
        guard let currentDevice,
              currentDevice.hasWebsitePolicySnapshot,
              device.hasWebsitePolicySnapshot else {
            return false
        }

        return device.websitePolicyDomainCount == currentDevice.websitePolicyDomainCount &&
            device.websitePolicyFingerprint == currentDevice.websitePolicyFingerprint
    }

    func registerCurrentDevice() async throws {
        if isUsingPreviewDevicesForQA {
            return
        }

        let userId = try supabase.requireUserId()
        let device = DeviceInfo.current(userId: userId, websiteDomains: WebsiteSyncManager.shared.domains)

        isRegistering = true
        registryError = nil
        defer { isRegistering = false }

        do {
            try await supabase.client.from("devices")
                .upsert(
                    device,
                    onConflict: "user_id,device_id",
                    returning: .minimal
                )
                .execute()

            lastRegisteredAt = Date()
            upsertLocalDevice(device)
            try await fetchDevices()
        } catch {
            if isUsingPreviewDevicesForQA {
                return
            }
            registryError = error
            throw error
        }
    }

    func subscribe() async throws {
        await unsubscribe()
        let subscriptionID = UUID()
        self.subscriptionID = subscriptionID

        if isUsingPreviewDevicesForQA {
            return
        }

        let userId = try supabase.requireUserId()

        let channel = supabase.client.realtimeV2.channel("devices-\(userId.uuidString)")
        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "devices",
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
        do {
            try await EnforcementReceiptManager.shared.subscribe()
        } catch {
            realtimeTask?.cancel()
            realtimeTask = nil
            await channel.unsubscribe()
            realtimeChannel = nil
            throw error
        }
        startPresenceHeartbeat()
        try await fetchDevices(userId: userId)
        await BlockEnforcementManager.shared.refreshActiveEnforcementReceipt()
    }

    func unsubscribe() async {
        subscriptionID = UUID()
        realtimeTask?.cancel()
        realtimeTask = nil
        heartbeatTask?.cancel()
        heartbeatTask = nil
        await realtimeChannel?.unsubscribe()
        realtimeChannel = nil
        await EnforcementReceiptManager.shared.unsubscribe()
    }

    private func startPresenceHeartbeat() {
        heartbeatTask?.cancel()
        heartbeatTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(Self.heartbeatInterval * 1_000_000_000))
                guard !Task.isCancelled else { return }
                guard let self else { return }
                guard self.supabase.isAuthenticated, PremiumManager.shared.canUsePremiumSync else { continue }
                try? await self.registerCurrentDevice()
            }
        }
    }

    func updateCurrentDeviceWebsitePolicy(domains: Set<String>) async {
        guard !isUsingPreviewDevicesForQA else { return }
        guard supabase.isAuthenticated, PremiumManager.shared.canUsePremiumSync else { return }

        do {
            let userId = try supabase.requireUserId()
            let device = DeviceInfo.current(userId: userId, websiteDomains: domains)

            try await supabase.client.from("devices")
                .upsert(
                    device,
                    onConflict: "user_id,device_id",
                    returning: .minimal
                )
                .execute()

            lastRegisteredAt = Date()
            upsertLocalDevice(device)
        } catch {
            registryError = error
        }
    }

    func fetchDevices() async throws {
        if isUsingPreviewDevicesForQA {
            return
        }

        let userId = try supabase.requireUserId()
        try await fetchDevices(userId: userId)
    }

    private func fetchDevices(userId: UUID) async throws {
        isLoading = true
        registryError = nil
        defer { isLoading = false }

        do {
            let records: [DeviceInfo] = try await supabase.client
                .from("devices")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("last_seen_at", ascending: false)
                .execute()
                .value

            devices = records
        } catch {
            if isUsingPreviewDevicesForQA {
                return
            }
            registryError = error
            throw error
        }
    }

    private func handleRealtimeChange(_ change: AnyAction) async {
        switch change {
        case .insert(let action):
            if let device = try? action.decodeRecord(as: DeviceInfo.self, decoder: RealtimeJSONDecoder.decoder) {
                upsertLocalDevice(device)
            }
        case .update(let action):
            if let device = try? action.decodeRecord(as: DeviceInfo.self, decoder: RealtimeJSONDecoder.decoder) {
                upsertLocalDevice(device)
            }
        case .delete(let action):
            let oldRecord = action.oldRecord
            if let deviceId = oldRecord["device_id"]?.stringValue {
                devices.removeAll { $0.deviceId == deviceId }
            }
        }
    }

    func removeDevice(_ device: DeviceInfo) async throws {
        guard device.deviceId != DeviceInfo.currentDeviceId else {
            throw DeviceRegistryError.cannotRemoveCurrentDevice
        }

        if isUsingPreviewDevicesForQA {
            devices.removeAll { $0.deviceId == device.deviceId }
            return
        }

        let userId = try supabase.requireUserId()

        deviceIdBeingRemoved = device.deviceId
        registryError = nil
        defer { deviceIdBeingRemoved = nil }

        do {
            try await supabase.client.from("devices")
                .delete()
                .eq("user_id", value: userId.uuidString)
                .eq("device_id", value: device.deviceId)
                .execute()

            devices.removeAll { $0.deviceId == device.deviceId }
        } catch {
            registryError = error
            throw error
        }
    }

    func clearLocalState() {
        devices = []
        registryError = nil
        lastRegisteredAt = nil
        isRegistering = false
        isLoading = false
        deviceIdBeingRemoved = nil
        realtimeChannel = nil
        isUsingPreviewDevicesForQA = false
        EnforcementReceiptManager.shared.clearLocalState()
    }

    #if DEBUG
    func seedPreviewDevicesForQA(includePolicyMismatch: Bool = true) {
        let userId = SupabaseManager.shared.currentUserId
            ?? UUID(uuidString: "11111111-2222-4333-8444-555555555555")!
        let policySnapshot = WebsitePolicySnapshot(domains: ["youtube.com", "instagram.com", "reddit.com"], updatedAt: Date(timeIntervalSinceNow: -180))
        let stalePolicySnapshot = WebsitePolicySnapshot(domains: ["youtube.com"], updatedAt: Date(timeIntervalSinceNow: -172_800))
        let phonePolicySnapshot = includePolicyMismatch ? stalePolicySnapshot : policySnapshot
        let current = DeviceInfo.current(userId: userId, websiteDomains: ["youtube.com", "instagram.com", "reddit.com"])
        let pairedMac = DeviceInfo(
            rowId: UUID(uuidString: "22222222-3333-4444-8555-666666666666"),
            deviceId: "qa-macbook-pro",
            userId: userId,
            deviceName: "Jason's MacBook Pro",
            platform: .macos,
            osVersion: "15.6",
            lastSeenAt: Date(timeIntervalSinceNow: -240),
            websitePolicyDomainCount: policySnapshot.domainCount,
            websitePolicyFingerprint: policySnapshot.fingerprint,
            websitePolicyUpdatedAt: policySnapshot.updatedAt,
            createdAt: Date(timeIntervalSinceNow: -86400)
        )
        let pairedPhone = DeviceInfo(
            rowId: UUID(uuidString: "33333333-4444-4555-8666-777777777777"),
            deviceId: "qa-iphone",
            userId: userId,
            deviceName: "iPhone 17",
            platform: .ios,
            osVersion: "26.5",
            lastSeenAt: Date(timeIntervalSinceNow: -7200),
            websitePolicyDomainCount: phonePolicySnapshot.domainCount,
            websitePolicyFingerprint: phonePolicySnapshot.fingerprint,
            websitePolicyUpdatedAt: phonePolicySnapshot.updatedAt,
            createdAt: Date(timeIntervalSinceNow: -172800)
        )

        devices = [current, pairedMac, pairedPhone].sorted { $0.lastSeenAt > $1.lastSeenAt }
        registryError = nil
        lastRegisteredAt = Date()
        deviceIdBeingRemoved = nil
        isRegistering = false
        isLoading = false
        isUsingPreviewDevicesForQA = true
    }
    #endif

    private func upsertLocalDevice(_ device: DeviceInfo) {
        if let index = devices.firstIndex(where: { $0.deviceId == device.deviceId }) {
            devices[index] = device
        } else {
            devices.insert(device, at: 0)
        }

        devices.sort { $0.lastSeenAt > $1.lastSeenAt }
    }
}

enum DeviceRegistryError: LocalizedError {
    case cannotRemoveCurrentDevice

    var errorDescription: String? {
        switch self {
        case .cannotRemoveCurrentDevice:
            return "Sign out before removing the current Mac or iPhone from Connected Devices."
        }
    }
}
