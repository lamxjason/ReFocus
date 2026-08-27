import Foundation

/// Lane status for the Blocks pick list. Never claims a session is protected.
enum BlocksLaneHonestyPlanner {
    enum AppsLane: Equatable, Sendable {
        case choose
        case allowScreenTime
        case selected
    }

    enum SitesLane: Equatable, Sendable {
        case add
        case turnOnSafari
        case setUpMac
        case turnOnMac
        case saved
    }

    static func apps(
        hasSelection: Bool,
        screenTimeApproved: Bool,
        isSimulator: Bool
    ) -> AppsLane {
        if !hasSelection { return .choose }
        if !screenTimeApproved && !isSimulator { return .allowScreenTime }
        return .selected
    }

    static func sites(
        hasSites: Bool,
        safariEnabled: Bool,
        isSimulator: Bool,
        isMac: Bool,
        macFilterEnabled: Bool,
        macNeedsSignedBuild: Bool
    ) -> SitesLane {
        if !hasSites { return .add }
        if isMac {
            if macNeedsSignedBuild { return .setUpMac }
            if !macFilterEnabled { return .turnOnMac }
            return .saved
        }
        if !safariEnabled && !isSimulator { return .turnOnSafari }
        return .saved
    }

    static func appsStatus(_ lane: AppsLane) -> String {
        switch lane {
        case .choose: return "Choose"
        case .allowScreenTime: return "Allow Screen Time"
        case .selected: return "Selected"
        }
    }

    static func appsDetail(_ lane: AppsLane) -> String {
        switch lane {
        case .choose: return "Choose apps for Focus."
        case .allowScreenTime: return "Apps need Screen Time first."
        case .selected: return "Saved on this device."
        }
    }

    static func sitesStatus(_ lane: SitesLane) -> String {
        switch lane {
        case .add: return "Add"
        case .turnOnSafari: return "Turn on Safari"
        case .setUpMac: return "Set up Mac"
        case .turnOnMac: return "Turn on Mac"
        case .saved: return "Saved"
        }
    }

    static func sitesDetail(_ lane: SitesLane) -> String {
        switch lane {
        case .add: return "Add sites for Focus."
        case .turnOnSafari: return "Sites need Safari on first."
        case .setUpMac: return "Website blocking needs a signed Mac build."
        case .turnOnMac: return "Turn on the Mac filter first."
        case .saved: return "Saved here."
        }
    }
}
