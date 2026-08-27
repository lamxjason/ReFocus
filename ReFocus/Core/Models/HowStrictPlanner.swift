import Foundation

/// How-strict is the third product decision: this session or schedule,
/// can the user leave early? Never claims a block is on.
///
/// Idle Soft/Locked and the schedule Lock row are the only owners.
/// A stored `FocusMode.isStrictMode` is leftover sync data. It must
/// not seed Start or show Locked on Routines.
enum HowStrictPlanner {
    static let storageKey = "focus.preferredSessionLock"
    static let softTitle = "Soft"
    static let lockedTitle = "Locked"
    static let scheduleRowTitle = "Lock"

    enum SessionChoice: Equatable, Sendable {
        case soft
        case locked
    }

    enum SelectionResult: Equatable, Sendable {
        case applied(SessionChoice)
        case requiresPlan
    }

    static func savedWantsLock(object: Any?) -> Bool? {
        object as? Bool
    }

    static func resolvedChoice(
        savedWantsLock: Bool?,
        isPremium: Bool
    ) -> SessionChoice {
        let wantsLock = savedWantsLock ?? false
        if wantsLock && isPremium { return .locked }
        return .soft
    }

    static func persistValue(_ choice: SessionChoice) -> Bool {
        choice == .locked
    }

    static func shouldPersistPreferredLock(
        isRuntimeProofTest: Bool,
        pendingRuntimeProofTestStart: Bool
    ) -> Bool {
        !isRuntimeProofTest && !pendingRuntimeProofTestStart
    }

    static func selecting(_ choice: SessionChoice, isPremium: Bool) -> SelectionResult {
        switch choice {
        case .soft:
            return .applied(.soft)
        case .locked:
            return isPremium ? .applied(.locked) : .requiresPlan
        }
    }

    static func applyingScheduleLock(wantsLock: Bool, isPremium: Bool) -> SelectionResult {
        selecting(wantsLock ? .locked : .soft, isPremium: isPremium)
    }

    static func startIsStrict(_ choice: SessionChoice) -> Bool {
        choice == .locked
    }

    static func scheduleRowDetail(isLocked: Bool) -> String {
        isLocked
            ? "Can't turn off while this window is on."
            : "Can turn off early."
    }
}
