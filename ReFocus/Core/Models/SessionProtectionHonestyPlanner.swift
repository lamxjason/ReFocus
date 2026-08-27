import Foundation

/// Decides when Activity may say “protected” versus “focused”.
///
/// A selected target list is not proof. Duration only counts as protected
/// when an enforcement receipt (or equivalent recorded overall state) is
/// `.active` for that session.
enum SessionProtectionHonestyPlanner {
    struct SessionInput: Equatable, Sendable {
        let duration: TimeInterval
        let blockedAppCount: Int
        let blockedWebsiteCount: Int
        let enforcementOverallState: EnforcementState?

        init(
            duration: TimeInterval,
            blockedAppCount: Int,
            blockedWebsiteCount: Int,
            enforcementOverallState: EnforcementState?
        ) {
            self.duration = duration
            self.blockedAppCount = blockedAppCount
            self.blockedWebsiteCount = blockedWebsiteCount
            self.enforcementOverallState = enforcementOverallState
        }

        init(_ session: FocusSession) {
            self.init(
                duration: session.duration,
                blockedAppCount: session.blockedAppCount,
                blockedWebsiteCount: session.blockedWebsiteCount,
                enforcementOverallState: session.enforcementOverallState
            )
        }
    }

    static func countsAsProtected(_ session: SessionInput) -> Bool {
        session.duration > 0
            && (session.blockedAppCount > 0 || session.blockedWebsiteCount > 0)
            && session.enforcementOverallState == .active
    }

    static let reviewProtectedTitle = "Protected"
    static let reviewFocusedTitle = "Focused"
    static let reviewProtectedDetail = "Sites and apps stayed out of the way."
    static let reviewFocusedDetail = "Blocking was not confirmed."
    static let reviewProtectedTargetsTitle = "Protected targets"
    static let reviewSelectedTargetsTitle = "Selected targets"

    static func reviewSectionTitle(countsAsProtected: Bool) -> String {
        countsAsProtected ? reviewProtectedTitle : reviewFocusedTitle
    }

    static func reviewSectionDetail(countsAsProtected: Bool) -> String {
        countsAsProtected ? reviewProtectedDetail : reviewFocusedDetail
    }

    static func reviewTargetsRowTitle(countsAsProtected: Bool) -> String {
        countsAsProtected ? reviewProtectedTargetsTitle : reviewSelectedTargetsTitle
    }

    static func reviewTargetText(
        countsAsProtected: Bool,
        appCount: Int,
        websiteCount: Int
    ) -> String {
        let count = appCount + websiteCount
        if count == 0 { return "No blockers" }
        if countsAsProtected { return "\(count) protected" }
        return "\(count) selected"
    }

    static func focusedDuration(in sessions: [SessionInput]) -> TimeInterval {
        sessions.reduce(0) { $0 + max(0, $1.duration) }
    }

    static func protectedDuration(in sessions: [SessionInput]) -> TimeInterval {
        sessions.reduce(0) { partial, session in
            partial + (countsAsProtected(session) ? max(0, session.duration) : 0)
        }
    }

    static func weeklyTimeLabel(protectedDuration: TimeInterval) -> String {
        protectedDuration > 0 ? "Protected time" : "Focused time"
    }

    static func weeklyReportTimeLine(
        focusedDuration: TimeInterval,
        protectedDuration: TimeInterval,
        formattedFocused: String,
        formattedProtected: String
    ) -> String {
        if protectedDuration > 0 {
            return "Protected time: \(formattedProtected)"
        }
        return "Focused time: \(formattedFocused)"
    }

    /// Names Mac and iPhone only when a catalog identity resolved.
    static func weeklyReportMayClaimOtherDevice(domains: [String]) -> Bool {
        BlockerIdentityHonestyPlanner.mayClaimOtherDevice(domains: domains)
    }

    static func weeklyReportWhyItMatters(
        protectedDuration: TimeInterval,
        domains: [String] = []
    ) -> String {
        let resolved = weeklyReportMayClaimOtherDevice(domains: domains)
        if protectedDuration > 0 {
            return resolved
                ? "Why it matters: Mac and iPhone show one week of confirmed protection."
                : "Why it matters: this week of confirmed protection is recorded."
        }
        return resolved
            ? "Why it matters: Mac and iPhone show one clear week of focused time."
            : "Why it matters: this week of focused time is recorded."
    }

    static func weeklyNarrative(
        sessionCount: Int,
        focusedDuration: TimeInterval,
        protectedDuration: TimeInterval,
        selectedTargetCount: Int,
        deviceCount: Int,
        formattedFocused: String,
        formattedProtected: String
    ) -> String {
        if sessionCount == 0 {
            return "Start one focus to see what ReFocus recorded."
        }

        if protectedDuration <= 0 {
            if selectedTargetCount == 0 {
                return "You focused this week. Add sites or apps so the next session can be protected."
            }
            return "\(formattedFocused) focused this week. Blocking was not confirmed, so this is not protected time."
        }

        let deviceText = deviceCount == 1 ? "1 device" : "\(deviceCount) devices"
        return "\(formattedProtected) protected this week. ReFocus confirmed \(selectedTargetCount) apps and sites across \(deviceText)."
    }

    /// Prefer a snapshot that matches this session; otherwise a stored receipt.
    static func recordedState(
        sessionId: UUID,
        snapshotSessionId: UUID?,
        snapshotOverallState: EnforcementState?,
        receiptOverallState: EnforcementState?
    ) -> EnforcementState? {
        if snapshotSessionId == sessionId {
            return snapshotOverallState
        }
        return receiptOverallState
    }
}
