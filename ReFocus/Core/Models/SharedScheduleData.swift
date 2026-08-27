import Foundation

/// Data structure shared between main app and DeviceActivityMonitor extension
/// Used for passing schedule blocking configuration via App Group UserDefaults
struct SharedScheduleData: Codable {
    let scheduleId: String
    let scheduleName: String
    let isStrictMode: Bool
    let weekdayRawValue: Int?
    let startHour: Int?
    let startMinute: Int?
    let endHour: Int?
    let endMinute: Int?

    // Encoded FamilyActivitySelection tokens as Data
    // We encode as Data because tokens are opaque and device-specific
    var appTokensData: Data?
    var categoryTokensData: Data?
    var webDomainTokensData: Data?
    var websiteDomains: [String] = []

    init(
        scheduleId: String,
        scheduleName: String,
        isStrictMode: Bool,
        weekdayRawValue: Int? = nil,
        startHour: Int? = nil,
        startMinute: Int? = nil,
        endHour: Int? = nil,
        endMinute: Int? = nil
    ) {
        self.scheduleId = scheduleId
        self.scheduleName = scheduleName
        self.isStrictMode = isStrictMode
        self.weekdayRawValue = weekdayRawValue
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
    }

    enum CodingKeys: String, CodingKey {
        case scheduleId, scheduleName, isStrictMode, weekdayRawValue
        case startHour, startMinute, endHour, endMinute
        case appTokensData, categoryTokensData, webDomainTokensData, websiteDomains
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        scheduleId = try container.decode(String.self, forKey: .scheduleId)
        scheduleName = try container.decode(String.self, forKey: .scheduleName)
        isStrictMode = try container.decode(Bool.self, forKey: .isStrictMode)
        weekdayRawValue = try container.decodeIfPresent(Int.self, forKey: .weekdayRawValue)
        startHour = try container.decodeIfPresent(Int.self, forKey: .startHour)
        startMinute = try container.decodeIfPresent(Int.self, forKey: .startMinute)
        endHour = try container.decodeIfPresent(Int.self, forKey: .endHour)
        endMinute = try container.decodeIfPresent(Int.self, forKey: .endMinute)
        appTokensData = try container.decodeIfPresent(Data.self, forKey: .appTokensData)
        categoryTokensData = try container.decodeIfPresent(Data.self, forKey: .categoryTokensData)
        webDomainTokensData = try container.decodeIfPresent(Data.self, forKey: .webDomainTokensData)
        websiteDomains = try container.decodeIfPresent([String].self, forKey: .websiteDomains) ?? []
    }

    var blockingWindow: ActiveBlockingWindow? {
        guard let startHour, let startMinute, let endHour, let endMinute else {
            return nil
        }
        return ActiveBlockingWindow(
            id: scheduleId,
            weekdayRawValue: weekdayRawValue,
            startMinutes: startHour * 60 + startMinute,
            endMinutes: endHour * 60 + endMinute
        )
    }
}
