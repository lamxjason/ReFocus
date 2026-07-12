import Foundation

// MARK: - Strict Mode Configuration

/// Configuration for Strict Mode with a fixed emergency exit boundary.
/// Psychology: Session is locked by default; the paid exit is transparent and not punitive.
struct StrictModeConfig: Codable, Equatable {
    /// Whether strict mode locking is enabled globally
    var isEnabled: Bool = true

    /// Minimum time user must focus before emergency exit becomes available
    /// Default: 5 minutes (enough to establish commitment)
    var minimumCommitmentMinutes: Int = 5

    // MARK: - Emergency Exit

    /// Fixed StoreKit consumable price for one emergency exit.
    static let emergencyExitPriceAmount: Decimal = 1.99

    /// Number of exits used this month
    var exitsUsedThisMonth: Int = 0

    /// Month when exits were last reset
    var monthStartDate: Date = Date().startOfMonth

    /// Minimum commitment time in seconds
    var minimumCommitmentTime: TimeInterval {
        TimeInterval(minimumCommitmentMinutes * 60)
    }

    /// Current exit price. This must stay aligned with the StoreKit consumable.
    var currentExitPrice: Decimal {
        return Self.emergencyExitPriceAmount
    }

    /// Formatted price string
    var currentExitPriceFormatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: currentExitPrice as NSDecimalNumber) ?? "$\(currentExitPrice)"
    }

    /// Reset monthly count if needed
    mutating func resetMonthlyLimitIfNeeded() {
        let currentMonthStart = Date().startOfMonth
        if monthStartDate < currentMonthStart {
            monthStartDate = currentMonthStart
            exitsUsedThisMonth = 0
        }
    }

    /// Record an emergency exit was used
    mutating func recordExitUsed() {
        resetMonthlyLimitIfNeeded()
        exitsUsedThisMonth += 1
    }

    // Legacy compatibility
    var emergencyExitPrice: Decimal { currentExitPrice }
    var canUseEmergencyExit: Bool { true }
    var remainingExits: Int { Int.max }
}

// Keep old name for compatibility during migration
typealias HardModeConfig = StrictModeConfig

// MARK: - Commitment Tiers (for settings UI)

enum CommitmentTier: Int, Codable, CaseIterable, Identifiable {
    case fiveMinutes = 5
    case tenMinutes = 10
    case fifteenMinutes = 15
    case noExit = 0  // 0 means no emergency exit ever

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .fiveMinutes: return "5 minutes"
        case .tenMinutes: return "10 minutes"
        case .fifteenMinutes: return "15 minutes"
        case .noExit: return "Never (fully locked)"
        }
    }

    var description: String {
        switch self {
        case .fiveMinutes:
            return "Emergency exit available after 5 min of focus"
        case .tenMinutes:
            return "Emergency exit available after 10 min of focus"
        case .fifteenMinutes:
            return "Emergency exit available after 15 min of focus"
        case .noExit:
            return "No escape - session must complete naturally"
        }
    }
}

// Legacy alias for backward compatibility
typealias DelayTier = CommitmentTier

// MARK: - Emergency Exit Record

/// Tracks when user pays to use emergency exit
struct OverrideRecord: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var sessionId: UUID
    var overrideTime: Date
    var remainingSessionTime: TimeInterval
    var focusedTime: TimeInterval = 0  // How long they focused before exiting
    var purchaseAmount: Decimal = 1.99

    // Feedback collected later
    var regretRating: Int? // 1-5, filled in after exit
    var whatHappenedNote: String?
    var feedbackCollectedAt: Date?

    /// Whether feedback has been collected
    var hasFeedback: Bool {
        regretRating != nil
    }

    /// Time since exit (for showing recap prompt)
    var timeSinceOverride: TimeInterval {
        Date().timeIntervalSince(overrideTime)
    }

    /// Should prompt for feedback (after 30 min)
    var shouldPromptForFeedback: Bool {
        !hasFeedback && timeSinceOverride > 30 * 60
    }

    /// Formatted focused time
    var focusedTimeFormatted: String {
        let minutes = Int(focusedTime) / 60
        if minutes < 60 {
            return "\(minutes) min"
        }
        let hours = minutes / 60
        let remainingMins = minutes % 60
        return "\(hours)h \(remainingMins)m"
    }
}

// Legacy alias
typealias EmergencyExitRecord = OverrideRecord

// MARK: - Date Extension

extension Date {
    /// Start of the current week (Monday)
    var startOfWeek: Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        components.weekday = 2 // Monday
        return calendar.date(from: components) ?? self
    }

    /// Start of the current month
    var startOfMonth: Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: self)
        return calendar.date(from: components) ?? self
    }
}
