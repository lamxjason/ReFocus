import Foundation

struct UserSettingsPreferenceSnapshot: Equatable, Codable, Sendable {
    var isStrictModeEnabled: Bool
    var minimumCommitmentMinutes: Int
    var exitsUsedThisMonth: Int
    var monthStartDate: Date
    var weeklyGoalHours: Double
}

struct UserSettingsMutationPatch: Equatable, Sendable, Encodable {
    var isStrictModeEnabled: Bool?
    var minimumCommitmentMinutes: Int?
    var exitsUsedThisMonth: Int?
    var monthStartDate: Date?
    var weeklyGoalHours: Double?

    enum CodingKeys: String, CodingKey {
        case isStrictModeEnabled = "is_strict_mode_enabled"
        case minimumCommitmentMinutes = "minimum_commitment_minutes"
        case exitsUsedThisMonth = "exits_used_this_month"
        case monthStartDate = "month_start_date"
        case weeklyGoalHours = "weekly_goal_hours"
    }

    var presentKeyCount: Int {
        [
            isStrictModeEnabled != nil,
            minimumCommitmentMinutes != nil,
            exitsUsedThisMonth != nil,
            monthStartDate != nil,
            weeklyGoalHours != nil
        ].filter { $0 }.count
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(isStrictModeEnabled, forKey: .isStrictModeEnabled)
        try container.encodeIfPresent(minimumCommitmentMinutes, forKey: .minimumCommitmentMinutes)
        try container.encodeIfPresent(exitsUsedThisMonth, forKey: .exitsUsedThisMonth)
        try container.encodeIfPresent(monthStartDate, forKey: .monthStartDate)
        try container.encodeIfPresent(weeklyGoalHours, forKey: .weeklyGoalHours)
    }
}

enum UserSettingsMutationPayloadPlanner {
    static func patch(
        from previous: UserSettingsPreferenceSnapshot?,
        to next: UserSettingsPreferenceSnapshot
    ) -> UserSettingsMutationPatch {
        guard let previous else {
            return UserSettingsMutationPatch(
                isStrictModeEnabled: next.isStrictModeEnabled,
                minimumCommitmentMinutes: next.minimumCommitmentMinutes,
                exitsUsedThisMonth: next.exitsUsedThisMonth,
                monthStartDate: next.monthStartDate,
                weeklyGoalHours: next.weeklyGoalHours
            )
        }

        return UserSettingsMutationPatch(
            isStrictModeEnabled: previous.isStrictModeEnabled == next.isStrictModeEnabled
                ? nil : next.isStrictModeEnabled,
            minimumCommitmentMinutes: previous.minimumCommitmentMinutes == next.minimumCommitmentMinutes
                ? nil : next.minimumCommitmentMinutes,
            exitsUsedThisMonth: previous.exitsUsedThisMonth == next.exitsUsedThisMonth
                ? nil : next.exitsUsedThisMonth,
            monthStartDate: previous.monthStartDate == next.monthStartDate
                ? nil : next.monthStartDate,
            weeklyGoalHours: previous.weeklyGoalHours == next.weeklyGoalHours
                ? nil : next.weeklyGoalHours
        )
    }
}
