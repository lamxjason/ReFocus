import Foundation

/// Persisted record of a device-local (non-synced) focus session.
///
/// Countdown ownership lives on `TimerSyncManager` (survives tab/sidebar
/// switches). Screen Time shields still persist across process death, so this
/// record lets the next launch either resume the running session or clear
/// stale enforcement and still credit the completed session.
struct LocalSessionRecord: Codable, Equatable {
    let id: UUID
    let startTime: Date
    let endTime: Date
    let plannedDurationSeconds: Int
    let isStrict: Bool
    let modeName: String?
    let blockedWebsiteCount: Int
    let blockedAppCount: Int
    let blockedWebsites: [String]
    let enforcementOverallState: EnforcementState?

    var hasEnded: Bool { Date() >= endTime }

    static let storageKey = "localActiveSessionRecord"

    static func load() -> LocalSessionRecord? {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let record = try? JSONDecoder().decode(LocalSessionRecord.self, from: data) else {
            return nil
        }
        return record
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }
}
