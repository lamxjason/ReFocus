#if os(macOS)
import Foundation
import ServiceManagement

@MainActor
final class MacLoginRelaunchManager: ObservableObject {
    static let shared = MacLoginRelaunchManager()

    @Published private(set) var isEnabled: Bool

    private init() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if MacBackgroundWhenPlanner.shouldRegisterLoginRelaunch(userEnabled: enabled) {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Status below is the truth.
        }
        refresh()
    }
}
#endif
