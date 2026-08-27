import Foundation

/// First-viewport copy for the Sites interior. Never claims a site is blocked
/// unless a session receipt is active.
enum WebsiteInteriorHonestyPlanner {
    static let title = "Sites"

    enum Surface: Equatable, Sendable {
        case empty
        case saved
        case safariOff
        case simulator
        case macUnsigned
        case macFilterOff
        case blockedNow
    }

    static func surface(
        hasSites: Bool,
        isSimulator: Bool,
        isMac: Bool,
        safariEnabled: Bool,
        macFilterEnabled: Bool,
        macNeedsSignedBuild: Bool,
        sessionReceiptActive: Bool
    ) -> Surface {
        if !hasSites { return .empty }
        if isSimulator { return .simulator }
        if sessionReceiptActive { return .blockedNow }
        if isMac {
            if macNeedsSignedBuild { return .macUnsigned }
            if !macFilterEnabled { return .macFilterOff }
            return .saved
        }
        if !safariEnabled { return .safariOff }
        return .saved
    }

    static func subtitle(_ surface: Surface) -> String {
        switch surface {
        case .empty: return "Add sites for Focus."
        case .saved: return "Saved here."
        case .safariOff: return "Sites need Safari on first."
        case .simulator: return "Sites are saved. Chrome will still open them."
        case .macUnsigned: return "Website blocking needs a signed Mac build."
        case .macFilterOff: return "Turn on the Mac filter first."
        case .blockedNow: return "Blocking during Focus."
        }
    }

    static func rowStatus(_ surface: Surface) -> String {
        switch surface {
        case .blockedNow: return "Blocked now"
        case .empty: return "Add"
        default: return "Saved"
        }
    }
}
