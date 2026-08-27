import Foundation

/// Live Focus captions may say blocked only after the receipt is active.
enum FocusHeroHonestyPlanner {
    static func mayClaimBlocked(state: ProtectionTruth.State) -> Bool {
        switch state {
        case .localActive, .allActive:
            return true
        case .waiting, .needsSetup, .degraded, .localOnly:
            return false
        }
    }

    static func websitePipeMaySayBlocking(
        filterEnabled: Bool,
        blockingIsActive: Bool,
        savedHosts: Set<String>,
        displayedHosts: Set<String>
    ) -> Bool {
        guard filterEnabled, blockingIsActive, !displayedHosts.isEmpty else {
            return false
        }
        return displayedHosts.isSubset(of: savedHosts)
    }

    static func safariRulesMaySayActive(
        safariEnabled: Bool,
        shouldBlock: Bool,
        writtenRuleCount: Int,
        compiledHostCount: Int
    ) -> Bool {
        guard safariEnabled, shouldBlock, compiledHostCount > 0 else {
            return false
        }
        return writtenRuleCount == compiledHostCount
    }

    static func safariRulesAreAligned(
        savedHostCount: Int,
        writtenRuleCount: Int,
        compiledHostCount: Int,
        safariEnabled: Bool,
        shouldBlock: Bool
    ) -> Bool {
        guard savedHostCount > 0 else { return false }
        if shouldBlock {
            return safariRulesMaySayActive(
                safariEnabled: safariEnabled,
                shouldBlock: shouldBlock,
                writtenRuleCount: writtenRuleCount,
                compiledHostCount: compiledHostCount
            )
        }
        return writtenRuleCount == 0
    }

    static func safariRulesStatus(
        savedHostCount: Int,
        writtenRuleCount: Int,
        compiledHostCount: Int,
        safariEnabled: Bool,
        shouldBlock: Bool
    ) -> String {
        if savedHostCount == 0 { return "Empty" }
        if shouldBlock {
            return safariRulesMaySayActive(
                safariEnabled: safariEnabled,
                shouldBlock: shouldBlock,
                writtenRuleCount: writtenRuleCount,
                compiledHostCount: compiledHostCount
            ) ? "Active" : "Check"
        }
        return writtenRuleCount == 0 ? "Idle" : "Clear"
    }

    static func safariRulesDetail(
        savedHostCount: Int,
        writtenRuleCount: Int,
        compiledHostCount: Int,
        safariEnabled: Bool,
        shouldBlock: Bool
    ) -> String {
        if savedHostCount == 0 {
            return "No domains are available for the Safari rule list."
        }
        if shouldBlock {
            if !safariEnabled {
                return "Safari is off. Saved sites are not blocked."
            }
            return "\(writtenRuleCount) of \(compiledHostCount) domains are active in the Safari rule list."
        }
        return writtenRuleCount == 0
            ? "Safari rules are cleared while protection is idle; domains load when a focus session starts."
            : "\(writtenRuleCount) domains are still active while protection is idle."
    }

    static func safariRulesRecoveryDetail(shouldBlock: Bool) -> String {
        shouldBlock
            ? "Update Safari with your current focus-session sites."
            : "Clear Safari until the next focus session starts."
    }

    static func macFilterRulesMaySayActive(
        filterEnabled: Bool,
        blockingIsActive: Bool,
        shouldBlock: Bool,
        savedHosts: Set<String>,
        compiledHosts: Set<String>
    ) -> Bool {
        guard shouldBlock else { return false }
        return websitePipeMaySayBlocking(
            filterEnabled: filterEnabled,
            blockingIsActive: blockingIsActive,
            savedHosts: savedHosts,
            displayedHosts: compiledHosts
        )
    }

    static func macFilterRulesStatus(
        savedHostCount: Int,
        filterEnabled: Bool,
        blockingIsActive: Bool,
        shouldBlock: Bool,
        savedHosts: Set<String>,
        compiledHosts: Set<String>,
        needsSignedBuild: Bool,
        fallbackStatus: String
    ) -> String {
        if savedHostCount == 0 { return "Empty" }
        if needsSignedBuild && !filterEnabled { return "Set up" }
        if shouldBlock {
            return macFilterRulesMaySayActive(
                filterEnabled: filterEnabled,
                blockingIsActive: blockingIsActive,
                shouldBlock: shouldBlock,
                savedHosts: savedHosts,
                compiledHosts: compiledHosts
            ) ? "Active" : "Check"
        }
        if filterEnabled { return "Idle" }
        return fallbackStatus
    }

    static func macFilterRulesDetail(
        savedHostCount: Int,
        filterEnabled: Bool,
        blockingIsActive: Bool,
        shouldBlock: Bool,
        savedHosts: Set<String>,
        compiledHosts: Set<String>,
        needsSignedBuild: Bool,
        signedBuildCopied: Bool,
        receiptSummary: String
    ) -> String {
        if savedHostCount == 0 {
            return "No domains are available for the Mac filter."
        }
        if needsSignedBuild && !filterEnabled {
            return signedBuildCopied
                ? "Steps copied. Chrome will keep opening sites until Mac setup is fixed."
                : "Chrome still opens."
        }
        if shouldBlock {
            if macFilterRulesMaySayActive(
                filterEnabled: filterEnabled,
                blockingIsActive: blockingIsActive,
                shouldBlock: shouldBlock,
                savedHosts: savedHosts,
                compiledHosts: compiledHosts
            ) {
                return "The filter is dropping the compiled hosts. \(receiptSummary)"
            }
            if !filterEnabled {
                return "Mac filter is off. Saved sites are not blocked."
            }
            return "The filter is on. Saved sites are not in the dropping policy. \(receiptSummary)"
        }
        if filterEnabled {
            return "The filter is on. Sites load when Focus starts. \(receiptSummary)"
        }
        return "Turn on Mac to block sites."
    }

    static func macFilterRulesSurfaceStatus(_ diagnosticsStatus: String) -> String {
        switch diagnosticsStatus {
        case "Active":
            return "Active"
        case "Check":
            return "Check"
        case "Idle":
            return "On"
        default:
            return diagnosticsStatus
        }
    }

    static func macFilterRulesSurfaceDetail(_ diagnosticsStatus: String) -> String {
        switch diagnosticsStatus {
        case "Active":
            return "The filter is dropping the compiled hosts."
        case "Check":
            return "The filter is on. Saved sites are not in the dropping policy."
        case "Idle":
            return "The signed website filter is on for saved websites."
        case "Set up":
            return "Chrome still opens."
        default:
            return "Turn on Mac to block sites."
        }
    }

    static func macFilterRulesSurfaceMayShowSuccess(_ diagnosticsStatus: String) -> Bool {
        diagnosticsStatus == "Active"
    }

    static func macFilterLaunchReadinessMayCount(_ diagnosticsStatus: String) -> Bool {
        diagnosticsStatus == "Active" || diagnosticsStatus == "Idle"
    }

    static func safariLaunchReadinessMayCount(
        safariEnabled: Bool,
        diagnosticsStatus: String
    ) -> Bool {
        guard safariEnabled else { return false }
        return diagnosticsStatus == "Active" || diagnosticsStatus == "Idle"
    }

    static func safariRulesSurfaceStatus(_ diagnosticsStatus: String) -> String {
        switch diagnosticsStatus {
        case "Active":
            return "Active"
        case "Check":
            return "Check"
        case "Idle":
            return "On"
        default:
            return diagnosticsStatus
        }
    }

    static func safariRulesSurfaceDetail(_ diagnosticsStatus: String) -> String {
        switch diagnosticsStatus {
        case "Active":
            return "Safari is dropping the compiled hosts."
        case "Check":
            return "Safari is on. Saved sites are not in the rule list."
        case "Idle":
            return "Safari is turned on for saved websites."
        default:
            return "Turn on Safari for saved sites."
        }
    }

    static func websiteLayerMaySayBlocking(
        timerActive: Bool,
        websiteReceiptActive: Bool,
        websitePipeReady: Bool
    ) -> Bool {
        if timerActive {
            return websiteReceiptActive
        }
        return websitePipeReady
    }

    static func websiteTrySiteMayOpen(
        timerActive: Bool,
        websiteReceiptActive: Bool,
        websitePipeReady: Bool
    ) -> Bool {
        websiteLayerMaySayBlocking(
            timerActive: timerActive,
            websiteReceiptActive: websiteReceiptActive,
            websitePipeReady: websitePipeReady
        )
    }

    static func snapshotMayListSessionOnNow(
        timerActive: Bool,
        appCount: Int,
        websiteCount: Int,
        appState: EnforcementState,
        websiteState: EnforcementState
    ) -> Bool {
        guard timerActive else { return false }
        var claimed = false
        if appCount > 0 {
            guard appState == .active else { return false }
            claimed = true
        }
        if websiteCount > 0 {
            guard websiteState == .active else { return false }
            claimed = true
        }
        return claimed
    }

    static func sessionMayListOnNow(
        timerActive: Bool,
        snapshotSessionId: UUID?,
        liveSessionId: UUID?,
        appCount: Int,
        websiteCount: Int,
        appState: EnforcementState,
        websiteState: EnforcementState
    ) -> Bool {
        guard let snapshotSessionId, snapshotSessionId == liveSessionId else {
            return false
        }
        return snapshotMayListSessionOnNow(
            timerActive: timerActive,
            appCount: appCount,
            websiteCount: websiteCount,
            appState: appState,
            websiteState: websiteState
        )
    }
}
