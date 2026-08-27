import Foundation

/// A weekday/time window used by schedule, guard, and timer-boundary policy.
/// Pure decision type — no Screen Time or Network Extension I/O.
public struct ActiveBlockingWindow: Equatable, Sendable {
    public let id: String
    public let weekdayRawValue: Int?
    public let startMinutes: Int
    public let endMinutes: Int

    public init(
        id: String,
        weekdayRawValue: Int?,
        startMinutes: Int,
        endMinutes: Int
    ) {
        self.id = id
        self.weekdayRawValue = weekdayRawValue
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
    }

    public var crossesMidnight: Bool {
        startMinutes > endMinutes
    }
}

/// Named enforcement contexts. Most-restrictive-wins across stores.
public enum EnforcementBlockingContext: String, Equatable, Sendable {
    case timerSession
    case schedule
    case regretPrevention
    case hardMode
    case accountability
    case familyLock
    case focusFilter
}

public enum EnforcementStoreName: String, Equatable, Sendable {
    case timer
    case schedule
    case regretPrevention
    case hardMode
    case accountability
    case familyLock
    case focusFilter
}

/// Routes each blocking context to its own store so teardown cannot clobber
/// another context's shields.
public enum EnforcementStoreRouting {
    public static func store(for context: EnforcementBlockingContext) -> EnforcementStoreName {
        switch context {
        case .timerSession:
            return .timer
        case .schedule:
            return .schedule
        case .regretPrevention:
            return .regretPrevention
        case .hardMode:
            return .hardMode
        case .accountability:
            return .accountability
        case .familyLock:
            return .familyLock
        case .focusFilter:
            return .focusFilter
        }
    }

    public static func timerDeactivationClears(_ store: EnforcementStoreName) -> Bool {
        store == .timer
    }
}

/// Inclusive start, exclusive end. Overnight windows (23:00–06:00) match
/// either side of midnight. A nil weekday means every day.
public enum ActiveBlockingWindowMatcher {
    public static func minutes(in date: Date, calendar: Calendar) -> Int {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    public static func weekdayRawValue(in date: Date, calendar: Calendar) -> Int {
        calendar.component(.weekday, from: date)
    }

    public static func contains(
        _ window: ActiveBlockingWindow,
        at date: Date,
        calendar: Calendar = .current
    ) -> Bool {
        let minuteOfDay = minutes(in: date, calendar: calendar)
        let weekday = weekdayRawValue(in: date, calendar: calendar)

        if let requiredWeekday = window.weekdayRawValue {
            if window.crossesMidnight {
                if minuteOfDay >= window.startMinutes {
                    if requiredWeekday != weekday { return false }
                } else if minuteOfDay < window.endMinutes {
                    let previousWeekday = weekday == 1 ? 7 : weekday - 1
                    if requiredWeekday != previousWeekday { return false }
                } else {
                    return false
                }
            } else if requiredWeekday != weekday {
                return false
            }
        }

        if window.startMinutes == window.endMinutes {
            return false
        }

        if window.crossesMidnight {
            return minuteOfDay >= window.startMinutes || minuteOfDay < window.endMinutes
        }

        return minuteOfDay >= window.startMinutes && minuteOfDay < window.endMinutes
    }

    public static func active(
        in windows: [ActiveBlockingWindow],
        at date: Date,
        calendar: Calendar = .current
    ) -> [ActiveBlockingWindow] {
        windows.filter { contains($0, at: date, calendar: calendar) }
    }
}

public enum ScheduleStoreLifecycle {
    public static func shouldClearStore(activeWindowCount: Int) -> Bool {
        activeWindowCount == 0
    }
}

/// Always assign all three shield fields so a re-apply cannot inherit stale
/// tokens of a kind the current union does not include.
public struct ShieldFieldAssignment<Token: Hashable>: Equatable {
    public let applications: Set<Token>?
    public let categories: Set<Token>?
    public let webDomains: Set<Token>?

    public static func assigningAllThree(
        applications: Set<Token>,
        categories: Set<Token>,
        webDomains: Set<Token>
    ) -> ShieldFieldAssignment {
        ShieldFieldAssignment(
            applications: applications.isEmpty ? nil : applications,
            categories: categories.isEmpty ? nil : categories,
            webDomains: webDomains.isEmpty ? nil : webDomains
        )
    }
}

public enum OvernightWindowSplit {
    public static func segments(startMinutes: Int, endMinutes: Int) -> [(start: Int, end: Int)] {
        if startMinutes < endMinutes {
            return [(startMinutes, endMinutes)]
        }
        if startMinutes == endMinutes {
            return []
        }
        return [
            (startMinutes, 24 * 60),
            (0, endMinutes)
        ]
    }
}

public enum TimerSessionBoundary {
    public static let activityPrefix = "timer-session-"

    public static func activityName(sessionId: UUID) -> String {
        activityPrefix + sessionId.uuidString
    }

    public static func isTimerSessionActivity(_ rawName: String) -> Bool {
        rawName.hasPrefix(activityPrefix)
    }
}

public enum RegretWindowActivity {
    public static let activityPrefix = "regret-window-"

    public static func activityName(windowId: UUID, segment: Int) -> String {
        "\(activityPrefix)\(windowId.uuidString)-seg-\(segment)"
    }

    public static func isRegretActivity(_ rawName: String) -> Bool {
        rawName.hasPrefix(activityPrefix)
    }
}

public enum FocusStartAdoption {
    public static func shouldAdoptExisting(isActive: Bool) -> Bool {
        isActive
    }

    public static func externalStartMessage(isStrictLocked: Bool) -> String {
        if isStrictLocked {
            return "This session is locked. Open ReFocus to use the emergency exit."
        }
        return "A focus session is already running. Open ReFocus to see it."
    }
}

/// Watch / remote `startTimer` and realtime replacements must not mint a new
/// session over a local-only lock. SQL already adopts on the server.
public struct FocusRemoteStartDecision: Equatable, Sendable {
    public let shouldCallRemote: Bool
    public let keepSessionId: UUID?
    public let message: String
}

public enum FocusRemoteStartPlanner {
    public static func decide(
        localIsActive: Bool,
        localSessionId: UUID?,
        isStrictLocked: Bool
    ) -> FocusRemoteStartDecision {
        if FocusStartAdoption.shouldAdoptExisting(isActive: localIsActive) {
            return FocusRemoteStartDecision(
                shouldCallRemote: false,
                keepSessionId: localSessionId,
                message: FocusStartAdoption.externalStartMessage(isStrictLocked: isStrictLocked)
            )
        }
        return FocusRemoteStartDecision(
            shouldCallRemote: true,
            keepSessionId: nil,
            message: ""
        )
    }

    public static func adoptedSessionId(
        localIsActive: Bool,
        existing: UUID?,
        requested: UUID
    ) -> UUID {
        if FocusStartAdoption.shouldAdoptExisting(isActive: localIsActive),
           let existing {
            return existing
        }
        return requested
    }

    /// A local-only lock must not be replaced by a different incoming session.
    public static func shouldApplyRemoteState(
        localIsActive: Bool,
        localOriginIsLocalOnly: Bool,
        localSessionId: UUID?,
        incomingSessionId: UUID?
    ) -> Bool {
        guard localIsActive, localOriginIsLocalOnly else {
            return true
        }
        return localSessionId != nil && localSessionId == incomingSessionId
    }
}

public enum StrictScheduleMutation {
    public static func mayEndOrDelete(isCurrentlyActive: Bool, isStrict: Bool) -> Bool {
        !(isCurrentlyActive && isStrict)
    }
}

public struct BlockingReason: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let detail: String

    public init(id: String, title: String, detail: String) {
        self.id = id
        self.title = title
        self.detail = detail
    }
}

/// Stacked, named reasons — one row per live context. Never invents
/// "protected" without a caller-supplied active flag.
public enum BlockingReasonResolver {
    public static func reasons(
        sessionActive: Bool,
        sessionName: String?,
        sessionLocked: Bool,
        activeScheduleNames: [String],
        regretWindowName: String?,
        familyLockActive: Bool,
        focusFilterActive: Bool,
        accountabilityActive: Bool
    ) -> [BlockingReason] {
        var result: [BlockingReason] = []

        if sessionActive {
            let name = (sessionName?.isEmpty == false) ? sessionName! : "Focus"
            result.append(
                BlockingReason(
                    id: "session",
                    title: name,
                    detail: sessionLocked ? "Session locked" : "Focus session"
                )
            )
        }

        for (index, name) in activeScheduleNames.enumerated() {
            result.append(
                BlockingReason(
                    id: "schedule-\(index)-\(name)",
                    title: name,
                    detail: "Schedule"
                )
            )
        }

        if let regretWindowName, !regretWindowName.isEmpty {
            result.append(
                BlockingReason(
                    id: "regret",
                    title: regretWindowName,
                    detail: "Guard time"
                )
            )
        }

        if familyLockActive {
            result.append(
                BlockingReason(
                    id: "family",
                    title: "Family lock",
                    detail: "Trusted lock"
                )
            )
        }

        if focusFilterActive {
            result.append(
                BlockingReason(
                    id: "focus-filter",
                    title: "Focus Filter",
                    detail: "Blocking only"
                )
            )
        }

        if accountabilityActive {
            result.append(
                BlockingReason(
                    id: "accountability",
                    title: "Accountability",
                    detail: "Partner lock"
                )
            )
        }

        return result
    }
}
