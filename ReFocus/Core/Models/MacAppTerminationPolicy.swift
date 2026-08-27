import Foundation

enum MacAppTerminationAction: Equatable, Sendable {
    case politeTerminate
    case forceTerminate
    case recordTerminated
    case recordStillRunning
}

enum MacAppTerminationPolicy {
    static func nextAction(
        isTerminated: Bool,
        politeAttempted: Bool,
        forceAttempted: Bool,
        hasAccessibilityPermission: Bool
    ) -> MacAppTerminationAction {
        if isTerminated {
            return .recordTerminated
        }
        if !politeAttempted {
            return .politeTerminate
        }
        if hasAccessibilityPermission && !forceAttempted {
            return .forceTerminate
        }
        return .recordStillRunning
    }
}

struct MacAppTerminationSnapshot: Equatable, Sendable {
    var attemptedCount: Int
    var stillRunningCount: Int

    static let empty = MacAppTerminationSnapshot(attemptedCount: 0, stillRunningCount: 0)
}

struct MacAppEnforcementHonesty: Equatable, Sendable {
    let state: EnforcementState
    let reasonCode: EnforcementReasonCode
}

enum MacAppEnforcementHonestyPolicy {
    static func decide(
        targetCount: Int,
        isEnabled: Bool,
        observerAttached: Bool,
        hasAccessibilityPermission: Bool,
        snapshot: MacAppTerminationSnapshot?
    ) -> MacAppEnforcementHonesty {
        guard targetCount > 0 else {
            return MacAppEnforcementHonesty(state: .inactive, reasonCode: .none)
        }
        guard hasAccessibilityPermission else {
            return MacAppEnforcementHonesty(state: .failed, reasonCode: .accessibilityDenied)
        }
        guard isEnabled, observerAttached else {
            return MacAppEnforcementHonesty(state: .failed, reasonCode: .internalError)
        }
        guard let snapshot, snapshot.attemptedCount > 0 else {
            // Paper SC 02: "Added · configured" / "No launch observed yet."
            return MacAppEnforcementHonesty(state: .preparing, reasonCode: .none)
        }
        if snapshot.stillRunningCount > 0 {
            return MacAppEnforcementHonesty(state: .degraded, reasonCode: .internalError)
        }
        return MacAppEnforcementHonesty(state: .active, reasonCode: .none)
    }
}

enum MacAppCatalogPlanner {
    static func searchRoots(homeDirectory: String) -> [String] {
        let homeApps = (homeDirectory as NSString).appendingPathComponent("Applications")
        return [
            "/Applications",
            "/System/Applications",
            homeApps
        ]
    }

    static func shouldCollectApp(pathExtension: String) -> Bool {
        pathExtension.lowercased() == "app"
    }

    static func shouldDescendOneLevel(name: String, pathExtension: String, isDirectory: Bool) -> Bool {
        isDirectory
            && !name.hasPrefix(".")
            && pathExtension.lowercased() != "app"
    }

    static func uniqueBundleIdsKeepingFirst(_ bundleIds: [String]) -> [String] {
        var seen = Set<String>()
        var unique: [String] = []
        for id in bundleIds where !id.isEmpty && !seen.contains(id) {
            seen.insert(id)
            unique.append(id)
        }
        return unique
    }
}
