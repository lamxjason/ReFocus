import Foundation

/// One route for every Start door: idle, iPad rail, start-session, Mac menu bar.
enum FocusStartRoutePlanner {
    enum Route: Equatable, Sendable {
        case chooseBlocks
        case grantScreenTime
        case allowAccessibility
        case turnOnSafari
        case setUpMac
        case turnOnMac
        case start
    }

    struct Inputs: Equatable, Sendable {
        var isTimerIdle: Bool
        var hasAppTargets: Bool
        var hasWebsiteTargets: Bool
        var screenTimeApproved: Bool
        var safariEnabled: Bool
        var isSimulator: Bool
        var isMac: Bool
        var macFilterEnabled: Bool
        var macNeedsSignedBuild: Bool
        var macAccessibilityApproved: Bool = true

        var hasProtectionTargets: Bool {
            hasAppTargets || hasWebsiteTargets
        }
    }

    static func route(_ input: Inputs) -> Route {
        if input.isTimerIdle && !input.hasProtectionTargets {
            return .chooseBlocks
        }

        if input.isMac {
            if input.hasAppTargets && !input.macAccessibilityApproved {
                return .allowAccessibility
            }
            if input.hasWebsiteTargets && input.macNeedsSignedBuild {
                return .setUpMac
            }
            if input.hasWebsiteTargets && !input.macFilterEnabled {
                return .turnOnMac
            }
            return .start
        }

        if input.hasAppTargets && !input.screenTimeApproved && !input.isSimulator {
            return .grantScreenTime
        }
        if input.hasWebsiteTargets && !input.safariEnabled && !input.isSimulator {
            return .turnOnSafari
        }
        return .start
    }

    static func mayStartSession(for route: Route) -> Bool {
        route == .start
    }

    static func startTitle(for route: Route) -> String {
        switch route {
        case .chooseBlocks:
            return "Choose what to block"
        case .grantScreenTime:
            return "Allow Screen Time"
        case .allowAccessibility:
            return "Allow Accessibility"
        case .turnOnSafari:
            return "Turn on Safari"
        case .setUpMac:
            return "Set up Mac"
        case .turnOnMac:
            return "Turn on Mac"
        case .start:
            return "Start Focus"
        }
    }

    static func startDetail(for route: Route) -> String {
        switch route {
        case .chooseBlocks:
            return "Pick apps or sites first."
        case .grantScreenTime:
            return "Apps need Screen Time first."
        case .allowAccessibility:
            return "Apps need Accessibility first."
        case .turnOnSafari:
            return "Sites need Safari on first."
        case .setUpMac:
            return "Website blocking needs a signed Mac build."
        case .turnOnMac:
            return "Turn on the Mac filter first."
        case .start:
            return "Begin this session."
        }
    }

    /// Empty idle has one Choose control. Target status is only for a pick
    /// that already exists.
    static func showsTargetStatus(for route: Route) -> Bool {
        route != .chooseBlocks
    }

    /// Wide iPad rail must not add a second Choose door when Start is already that door.
    static func showsSeparateBlockersDoor(for route: Route) -> Bool {
        route != .chooseBlocks
    }
}
