import Foundation

/// Apple allows 20 concurrent `DeviceActivityName` registrations.
/// Schedules use one daily repeating interval per overnight-split segment.
/// Selected weekdays live on the App Group payload the matcher already understands.
public enum DeviceActivityRegistrationFailure: Error, Equatable {
    case emptyWindow
}

public enum DeviceActivityBudgetPlanner {
    public static let backgroundWhenFailedCopy =
        "Background when couldn't start. This schedule is off."
    public static let guardBackgroundWhenFailedCopy =
        "Background when couldn't start. This guard time is off."

    public static func guardWindowRegistrationSucceeded(
        expectedSegments: Int,
        startedSegments: Int
    ) -> Bool {
        expectedSegments > 0 && startedSegments == expectedSegments
    }

    public static func segmentCount(startMinutes: Int, endMinutes: Int) -> Int {
        OvernightWindowSplit.segments(startMinutes: startMinutes, endMinutes: endMinutes).count
    }

    public static func activityNames(
        scheduleId: UUID,
        startMinutes: Int,
        endMinutes: Int
    ) -> [String] {
        (0..<segmentCount(startMinutes: startMinutes, endMinutes: endMinutes)).map { index in
            "\(scheduleId.uuidString)-seg-\(index)"
        }
    }

    public static func payloadKey(scheduleId: UUID, weekdayRawValue: Int) -> String {
        "\(scheduleId.uuidString)-wd-\(weekdayRawValue)"
    }
}
