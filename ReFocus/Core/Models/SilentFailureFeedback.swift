import Foundation

enum ScreenTimeAuthorizationState: Equatable, Sendable {
    case notDetermined
    case approved
    case denied
}

enum ScreenTimePickerPresentationDecision: Equatable, Sendable {
    case presentPicker
    case requestAuthorizationThenPresent
    case showDeniedRepair
}

enum ScreenTimePickerPresentationPolicy {
    static func decision(
        for authorization: ScreenTimeAuthorizationState
    ) -> ScreenTimePickerPresentationDecision {
        switch authorization {
        case .approved:
            return .presentPicker
        case .notDetermined:
            return .requestAuthorizationThenPresent
        case .denied:
            return .showDeniedRepair
        }
    }
}

enum ScreenTimeSettingsSurface: Equatable, Sendable {
    case appBlocking
    case diagnostics
}

enum ScreenTimeSettingsCopyPolicy {
    static func subtitle(
        _ authorization: ScreenTimeAuthorizationState,
        surface: ScreenTimeSettingsSurface
    ) -> String {
        switch authorization {
        case .approved:
            return "Screen Time is on for the apps you choose."
        case .denied:
            return "Turn on Screen Time in system Settings"
        case .notDetermined:
            switch surface {
            case .appBlocking:
                return "Turn on Screen Time before app blocking can work."
            case .diagnostics:
                return "Turn this on to block selected apps."
            }
        }
    }

    static func failedAuthorizationCaption(
        _ authorization: ScreenTimeAuthorizationState
    ) -> String? {
        guard authorization != .approved else { return nil }
        return "Screen Time was not turned on."
    }
}

enum ScreenTimePickerButtonCopyPolicy {
    static func title(
        hasSelection: Bool,
        authorization: ScreenTimeAuthorizationState
    ) -> String {
        if authorization == .denied {
            return "Open Settings"
        }
        return hasSelection ? "Change apps" : "Choose apps"
    }

    static func subtitle(
        tokenCount: Int,
        confirmedEmpty: Bool,
        authorization: ScreenTimeAuthorizationState,
        lastAuthFailed: Bool
    ) -> String {
        if lastAuthFailed, authorization != .approved {
            return "Screen Time was not turned on."
        }
        if authorization == .denied {
            return "Turn on Screen Time in system Settings"
        }
        if confirmedEmpty && tokenCount == 0 {
            return "Nothing selected yet"
        }
        if tokenCount == 0 {
            return "Only iPhone."
        }
        return "\(tokenCount) selected. Deselect below."
    }
}

enum AppsSurfaceHonestyCopyPolicy {
    static func idleSubtitle(
        authorized: Bool,
        hasSelection: Bool,
        tokenLabels: [String] = []
    ) -> String {
        if authorized && hasSelection {
            if let other = BlockerIdentityHonestyPlanner.iPhoneAppsDetail(
                tokenLabels: tokenLabels,
                hasSelection: true
            ) {
                return "Saved on iPhone. \(other)"
            }
            return "Saved on iPhone."
        }
        return "Choose apps to block during Focus."
    }

    static func listSubtitle(
        authorized: Bool,
        tokenCount: Int,
        confirmedEmpty: Bool,
        lastAuthFailed: Bool
    ) -> String {
        if lastAuthFailed && !authorized {
            return "Screen Time was not turned on."
        }
        if !authorized {
            return "Turn on Screen Time in system Settings"
        }
        if confirmedEmpty && tokenCount == 0 {
            return "Nothing selected yet"
        }
        if tokenCount > 0 {
            return "\(tokenCount) selected"
        }
        return "Choose apps to block during Focus."
    }
}

enum ScreenTimePermissionCardCopyPolicy {
    static func primaryTitle(
        needsScreenTime: Bool,
        authorization: ScreenTimeAuthorizationState
    ) -> String? {
        guard needsScreenTime, authorization != .approved else { return nil }
        return authorization == .denied ? "Open Settings" : "Allow Screen Time"
    }

    static func detail(
        needsScreenTime: Bool,
        authorization: ScreenTimeAuthorizationState,
        lastAuthFailed: Bool
    ) -> String? {
        guard needsScreenTime else { return nil }
        if lastAuthFailed, authorization != .approved {
            return "Screen Time was not turned on."
        }
        if authorization == .denied {
            return "Turn on Screen Time in system Settings"
        }
        if authorization == .approved {
            return "Screen Time permission is on."
        }
        return "Permission is requested only because apps were selected."
    }

    static func status(
        needsScreenTime: Bool,
        authorization: ScreenTimeAuthorizationState,
        lastAuthFailed: Bool
    ) -> String? {
        guard needsScreenTime else { return nil }
        if authorization == .approved { return "Allowed" }
        if authorization == .denied || lastAuthFailed { return "Settings" }
        return "Needed"
    }
}

enum ScreenTimePickerRowCopyPolicy {
    static func detail(
        tokenCount: Int,
        confirmedEmpty: Bool,
        authorization: ScreenTimeAuthorizationState
    ) -> String {
        if authorization == .denied {
            return "Turn on Screen Time in system Settings"
        }
        if confirmedEmpty && tokenCount == 0 {
            return "Nothing selected yet"
        }
        if tokenCount == 0 {
            return "Optional — selection stays on this iPhone"
        }
        return "\(tokenCount) selected on this iPhone"
    }
}

enum PaywallProductRetryCopyPolicy {
    static func caption(didRetryFail: Bool, isLoading: Bool) -> String? {
        guard didRetryFail, !isLoading else { return nil }
        return "Still couldn't load — App Store may be unavailable"
    }
}

enum WebsiteAddFeedbackPolicy {
    static func caption(for intent: WebsiteSyncAddIntent) -> String? {
        switch intent {
        case .skipExisting:
            return "Already saved"
        case .skipInvalid, .addLocalOnly, .addOptimisticallyAndSync:
            return nil
        }
    }
}
