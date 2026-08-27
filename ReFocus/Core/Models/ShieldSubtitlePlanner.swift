import Foundation

/// One-line Screen Time shield subtitle from live blocking contexts.
///
/// The shield cannot import the app module. This type is compiled into the
/// app, the shield, and the Device Activity monitor so persist/load/subtitle
/// cannot drift. Never says “this session” unless a session reason is the
/// only live context.
public enum ShieldSubtitlePlanner {
    public struct Reason: Equatable, Codable, Sendable {
        public var id: String
        public var title: String
        public var detail: String

        public init(id: String, title: String, detail: String) {
            self.id = id
            self.title = title
            self.detail = detail
        }
    }

    public static let suiteName = "group.com.refocus.shared"
    public static let storageKey = "shield.liveReasons"
    public static let sessionOnlySubtitle = "Available after this session."
    public static let unknownSubtitle = "Open ReFocus to see why."

    public static func subtitle(for reasons: [Reason]) -> String {
        let named = reasons.filter {
            !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        if named.isEmpty {
            return unknownSubtitle
        }
        if named.count == 1, named[0].id == "session" {
            return sessionOnlySubtitle
        }
        return named.map(\.title).joined(separator: " · ")
    }

    public static func persist(_ reasons: [Reason], defaults: UserDefaults) {
        if reasons.isEmpty {
            defaults.removeObject(forKey: storageKey)
        } else if let data = try? JSONEncoder().encode(reasons) {
            defaults.set(data, forKey: storageKey)
        }
        defaults.synchronize()
    }

    public static func load(from defaults: UserDefaults) -> [Reason] {
        guard let data = defaults.data(forKey: storageKey),
              let reasons = try? JSONDecoder().decode([Reason].self, from: data)
        else {
            return []
        }
        return reasons
    }

    public static func replacingSchedules(
        in existing: [Reason],
        names: [String]
    ) -> [Reason] {
        let kept = existing.filter { !$0.id.hasPrefix("schedule-") }
        let added = names.enumerated().map { index, name in
            Reason(id: "schedule-\(index)-\(name)", title: name, detail: "Schedule")
        }
        return kept + added
    }

    public static func replacingRegret(
        in existing: [Reason],
        name: String?
    ) -> [Reason] {
        replacingNamed(
            id: "regret",
            title: name ?? "",
            detail: "Guard time",
            in: existing,
            active: !(name?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        )
    }

    public static func replacingSession(
        in existing: [Reason],
        title: String?,
        locked: Bool,
        active: Bool
    ) -> [Reason] {
        let name = (title?.isEmpty == false) ? title! : "Focus"
        return replacingNamed(
            id: "session",
            title: name,
            detail: locked ? "Session locked" : "Focus session",
            in: existing,
            active: active,
            insertFirst: true
        )
    }

    public static func replacingNamed(
        id: String,
        title: String,
        detail: String,
        in existing: [Reason],
        active: Bool,
        insertFirst: Bool = false
    ) -> [Reason] {
        let kept = existing.filter { $0.id != id }
        guard active, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return kept
        }
        let reason = Reason(id: id, title: title, detail: detail)
        return insertFirst ? [reason] + kept : kept + [reason]
    }

    public static func removingSession(in existing: [Reason]) -> [Reason] {
        existing.filter { $0.id != "session" }
    }
}