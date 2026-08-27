import Foundation

struct ReFocusNavigationRequest: Equatable, Sendable {
    var tab: String?
    var screen: String?
    var modal: String?

    var isEmpty: Bool {
        tab == nil && screen == nil && modal == nil
    }
}

enum ReFocusNavigationQueue {
    static let pendingTabKey = "pendingNavigationTab"
    static let pendingScreenKey = "pendingNavigationScreen"
    static let pendingModalKey = "pendingNavigationModal"

    static func enqueue(
        tab: String? = nil,
        screen: String? = nil,
        modal: String? = nil,
        defaults: UserDefaults = .standard
    ) {
        enqueue(
            ReFocusNavigationRequest(tab: tab, screen: screen, modal: modal),
            defaults: defaults
        )
    }

    static func enqueue(
        _ request: ReFocusNavigationRequest,
        defaults: UserDefaults = .standard
    ) {
        write(request.tab, to: defaults, key: pendingTabKey)
        write(request.screen, to: defaults, key: pendingScreenKey)
        write(request.modal, to: defaults, key: pendingModalKey)
    }

    static func dequeue(
        from defaults: UserDefaults = .standard
    ) -> ReFocusNavigationRequest? {
        let request = ReFocusNavigationRequest(
            tab: normalized(defaults.string(forKey: pendingTabKey)),
            screen: normalized(defaults.string(forKey: pendingScreenKey)),
            modal: normalized(defaults.string(forKey: pendingModalKey))
        )
        guard !request.isEmpty else { return nil }
        clear(defaults)
        return request
    }

    static func shouldReplayAfterMount(screen: String?, modal: String?) -> Bool {
        switch modal ?? screen {
        case "start-session", "active-session",
             "runtime-proof-test", "proof-test", "test-focus",
             "protection-diagnostics", "diagnostics", "blocking-diagnostics", "status-check",
             "schedule", "schedules", "schedule-list", "schedule-manager",
             "new-schedule", "add-schedule", "schedule-editor",
             "smart-scheduling", "smart-schedule", "schedule-insights":
            return true
        default:
            return false
        }
    }

    static func clear(_ defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: pendingTabKey)
        defaults.removeObject(forKey: pendingScreenKey)
        defaults.removeObject(forKey: pendingModalKey)
    }

    private static func write(_ value: String?, to defaults: UserDefaults, key: String) {
        if let value, !value.isEmpty {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    private static func normalized(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }
}
