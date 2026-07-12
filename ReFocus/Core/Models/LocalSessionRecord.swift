import Foundation

/// Persisted record of a device-local (non-synced) focus session.
///
/// The local countdown lives in view state, but Screen Time shields persist
/// across process death — so a force-quit, crash, or jetsam mid-session used
/// to strand shields with nothing to clear them (stopEnforcement guards on
/// isEnforcing, which resets to false at launch). This record lets the next
/// launch either resume the running session or clear stale enforcement and
/// still credit the completed session.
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
