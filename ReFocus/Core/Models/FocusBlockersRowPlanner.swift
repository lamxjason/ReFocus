import Foundation

/// One blockers row for idle and active Focus.
/// Identity is the count. A receipt appears only when a pipe is off or
/// a live session is unconfirmed. Plan or sign-in alone is not a
/// cross-device receipt.
enum FocusBlockersRowPlanner {
    enum Tone: Equatable, Sendable {
        case neutral
        case active
        case needsAttention
    }

    enum Attention: Equatable, Sendable {
        case none
        case setup
        case waiting
        case check
    }

    struct Inputs: Equatable, Sendable {
        var appCount: Int
        var siteCount: Int
        var isSessionActive: Bool
        var protectionState: ProtectionTruth.State
        var startRoute: FocusStartRoutePlanner.Route
        var honestyTitle: String
        var startDetail: String
    }

    struct Row: Equatable, Sendable {
        var title: String
        var detail: String
        var status: String
        var tone: Tone
        var accessibilityLabel: String
    }

    static func identityTitle(appCount: Int, siteCount: Int) -> String {
        switch (appCount > 0, siteCount > 0) {
        case (false, false):
            return "Add apps or sites"
        case (true, false):
            return "\(appCount) app\(appCount == 1 ? "" : "s")"
        case (false, true):
            return "\(siteCount) site\(siteCount == 1 ? "" : "s")"
        case (true, true):
            return "\(appCount) app\(appCount == 1 ? "" : "s"), \(siteCount) site\(siteCount == 1 ? "" : "s")"
        }
    }

    static func attention(
        isSessionActive: Bool,
        protectionState: ProtectionTruth.State,
        startRoute: FocusStartRoutePlanner.Route
    ) -> Attention {
        if isSessionActive {
            switch protectionState {
            case .localActive, .allActive, .localOnly:
                return .none
            case .waiting:
                return .waiting
            case .needsSetup:
                return .setup
            case .degraded:
                return .check
            }
        }

        switch startRoute {
        case .grantScreenTime, .allowAccessibility, .turnOnSafari, .setUpMac, .turnOnMac:
            return .setup
        case .chooseBlocks, .start:
            return .none
        }
    }

    static func row(_ input: Inputs) -> Row {
        let title = identityTitle(appCount: input.appCount, siteCount: input.siteCount)
        let attention = attention(
            isSessionActive: input.isSessionActive,
            protectionState: input.protectionState,
            startRoute: input.startRoute
        )
        let detail: String
        let status: String
        let tone: Tone

        switch attention {
        case .none:
            detail = ""
            status = ""
            tone = input.isSessionActive && FocusHeroHonestyPlanner.mayClaimBlocked(state: input.protectionState)
                ? .active
                : .neutral
        case .setup:
            detail = input.isSessionActive ? input.honestyTitle : input.startDetail
            status = "Setup"
            tone = .needsAttention
        case .waiting:
            detail = input.honestyTitle
            status = "Waiting"
            tone = .needsAttention
        case .check:
            detail = input.honestyTitle
            status = "Check"
            tone = .needsAttention
        }

        let accessibilityLabel = [title, detail, status]
            .filter { !$0.isEmpty }
            .joined(separator: ". ")

        return Row(
            title: title,
            detail: detail,
            status: status,
            tone: tone,
            accessibilityLabel: accessibilityLabel
        )
    }
}
