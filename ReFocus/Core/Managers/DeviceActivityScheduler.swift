import Foundation
#if os(iOS)
import DeviceActivity
import FamilyControls

/// Registers schedules with DeviceActivityCenter for background enforcement
/// Works with the ReFocusDeviceMonitor extension
@MainActor
final class DeviceActivityScheduler: ObservableObject {
    static let shared = DeviceActivityScheduler()

    // MARK: - App Group

    private let appGroupId = "group.com.refocus.shared"
    private let schedulesKey = "deviceActivitySchedules"

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupId)
    }

    private let center = DeviceActivityCenter()

    // MARK: - Published State

    @Published private(set) var registeredSchedules: Set<String> = []
    @Published private(set) var lastError: Error?

    private init() {
        loadRegisteredSchedules()
    }

    // MARK: - Schedule Registration

    /// Register a FocusSchedule with DeviceActivityCenter
    func registerSchedule(_ schedule: FocusSchedule) throws {
        guard schedule.isEnabled else { return }

        let activityNames = activityNames(for: schedule)
        guard !activityNames.isEmpty else {
            lastError = DeviceActivityRegistrationFailure.emptyWindow
            throw DeviceActivityRegistrationFailure.emptyWindow
        }
        var startedActivityNames: [DeviceActivityName] = []

        do {
            for (segment, activityName) in activityNames {
                let deviceSchedule = try createDeviceSchedule(
                    from: schedule,
                    segment: segment
                )

                try center.startMonitoring(activityName, during: deviceSchedule)

                startedActivityNames.append(activityName)
                registeredSchedules.insert(activityName.rawValue)
            }

            saveScheduleWeekdayPayloads(schedule)
            saveRegisteredSchedules()
            lastError = nil
        } catch {
            for activityName in startedActivityNames {
                center.stopMonitoring([activityName])
                registeredSchedules.remove(activityName.rawValue)
            }
            removeSchedulePayloads(for: schedule.id)
            saveRegisteredSchedules()
            lastError = error
            throw error
        }
    }

    /// Unregister a schedule from DeviceActivityCenter
    func unregisterSchedule(_ scheduleId: UUID) {
        let activityNames = registeredSchedules.filter {
            $0 == scheduleId.uuidString || $0.hasPrefix(scheduleId.uuidString)
        }

        for rawName in activityNames {
            unregisterActivity(named: rawName)
        }

        removeSchedulePayloads(for: scheduleId)
        saveRegisteredSchedules()
    }

    /// Update a schedule (unregister then re-register)
    func updateSchedule(_ schedule: FocusSchedule) throws {
        unregisterSchedule(schedule.id)
        if schedule.isEnabled {
            try registerSchedule(schedule)
        }
    }

    /// Register all enabled schedules. Leaves Guard and timer activities alone.
    /// Returns schedule IDs that requested on but did not start monitoring.
    @discardableResult
    func registerAllSchedules(_ schedules: [FocusSchedule]) -> [UUID] {
        let scheduleNames = registeredSchedules.filter { name in
            !RegretWindowActivity.isRegretActivity(name)
                && !TimerSessionBoundary.isTimerSessionActivity(name)
        }
        for rawName in scheduleNames {
            unregisterActivity(named: rawName)
        }
        clearAllSchedulePayloads()
        saveRegisteredSchedules()

        var failed: [UUID] = []
        for schedule in schedules where schedule.isEnabled {
            do {
                try registerSchedule(schedule)
            } catch {
                lastError = error
                failed.append(schedule.id)
            }
        }
        return failed
    }

    // MARK: - Guard windows (daily, overnight-split)

    /// Register time-based regret windows as daily DeviceActivity intervals.
    /// Overnight windows become two segments so 23:00–06:00 works with the app closed.
    /// Daily (no weekday) registration avoids multiplying the activity budget by 7.
    @discardableResult
    func registerRegretWindows(_ windows: [RegretWindow], selectionTokens: SharedSelectionTokens) -> [UUID] {
        unregisterRegretWindows()

        var payloads: [String: SharedScheduleData] = [:]
        var failed: [UUID] = []

        for window in windows where window.isEnabled && window.type != .postSession {
            guard let start = window.startTime, let end = window.endTime else {
                failed.append(window.id)
                continue
            }
            let startMinutes = start.hour * 60 + start.minute
            let endMinutes = end.hour * 60 + end.minute
            let segments = OvernightWindowSplit.segments(startMinutes: startMinutes, endMinutes: endMinutes)
            var startedActivityNames: [DeviceActivityName] = []
            var windowPayloads: [String: SharedScheduleData] = [:]

            do {
                for (index, segment) in segments.enumerated() {
                    let activityName = DeviceActivityName(
                        RegretWindowActivity.activityName(windowId: window.id, segment: index)
                    )
                    let startHour = segment.start / 60
                    let startMinute = segment.start % 60
                    let endHour = segment.end == 24 * 60 ? 23 : segment.end / 60
                    let endMinute = segment.end == 24 * 60 ? 59 : segment.end % 60

                    var startComponents = DateComponents()
                    startComponents.hour = startHour
                    startComponents.minute = startMinute
                    var endComponents = DateComponents()
                    endComponents.hour = endHour
                    endComponents.minute = endMinute

                    let deviceSchedule = DeviceActivitySchedule(
                        intervalStart: startComponents,
                        intervalEnd: endComponents,
                        repeats: true
                    )

                    var payload = SharedScheduleData(
                        scheduleId: window.id.uuidString,
                        scheduleName: window.name,
                        isStrictMode: false,
                        weekdayRawValue: nil,
                        startHour: start.hour,
                        startMinute: start.minute,
                        endHour: end.hour,
                        endMinute: end.minute
                    )
                    payload.appTokensData = selectionTokens.appTokensData
                    payload.categoryTokensData = selectionTokens.categoryTokensData
                    payload.webDomainTokensData = selectionTokens.webDomainTokensData

                    try center.startMonitoring(activityName, during: deviceSchedule)
                    startedActivityNames.append(activityName)
                    registeredSchedules.insert(activityName.rawValue)
                    windowPayloads[activityName.rawValue] = payload
                }
            } catch {
                lastError = error
                Log.Schedule.error("Failed to register guard window", error: error)
            }

            if DeviceActivityBudgetPlanner.guardWindowRegistrationSucceeded(
                expectedSegments: segments.count,
                startedSegments: startedActivityNames.count
            ) {
                for (key, payload) in windowPayloads {
                    payloads[key] = payload
                }
                lastError = nil
            } else {
                for activityName in startedActivityNames {
                    center.stopMonitoring([activityName])
                    registeredSchedules.remove(activityName.rawValue)
                }
                failed.append(window.id)
            }
        }

        savePayloads(payloads, forKey: "deviceActivityRegretWindows")
        saveRegisteredSchedules()
        return failed
    }

    func unregisterRegretWindows() {
        let regretNames = registeredSchedules.filter { RegretWindowActivity.isRegretActivity($0) }
        for rawName in regretNames {
            unregisterActivity(named: rawName)
        }
        sharedDefaults?.removeObject(forKey: "deviceActivityRegretWindows")
        saveRegisteredSchedules()
    }

    // MARK: - Manual timer end boundary

    func registerTimerSessionBoundary(sessionId: UUID, endTime: Date) {
        unregisterTimerSessionBoundaries()

        let activityName = DeviceActivityName(TimerSessionBoundary.activityName(sessionId: sessionId))
        let calendar = Calendar.current
        let start = Date()
        guard endTime > start else { return }

        let deviceSchedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: start),
            intervalEnd: calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: endTime),
            repeats: false
        )

        do {
            try center.startMonitoring(activityName, during: deviceSchedule)
            registeredSchedules.insert(activityName.rawValue)
            saveRegisteredSchedules()
            lastError = nil
        } catch {
            lastError = error
            Log.Schedule.error("Failed to register timer end boundary", error: error)
        }
    }

    func unregisterTimerSessionBoundaries() {
        let timerNames = registeredSchedules.filter { TimerSessionBoundary.isTimerSessionActivity($0) }
        for rawName in timerNames {
            unregisterActivity(named: rawName)
        }
        saveRegisteredSchedules()
    }

}

struct SharedSelectionTokens {
    var appTokensData: Data?
    var categoryTokensData: Data?
    var webDomainTokensData: Data?

    init(selection: FamilyActivitySelection?) {
        guard let selection else { return }
        appTokensData = try? JSONEncoder().encode(selection.applicationTokens)
        categoryTokensData = try? JSONEncoder().encode(selection.categoryTokens)
        webDomainTokensData = try? JSONEncoder().encode(selection.webDomainTokens)
    }
}

private extension DeviceActivityScheduler {
    private func savePayloads(_ payloads: [String: SharedScheduleData], forKey key: String) {
        guard let defaults = sharedDefaults,
              let data = try? JSONEncoder().encode(payloads) else { return }
        defaults.set(data, forKey: key)
    }

    // MARK: - DeviceActivitySchedule Creation

    private func activityNames(
        for schedule: FocusSchedule
    ) -> [(segment: Int, activityName: DeviceActivityName)] {
        DeviceActivityBudgetPlanner.activityNames(
            scheduleId: schedule.id,
            startMinutes: schedule.startTime.totalMinutes,
            endMinutes: schedule.endTime.totalMinutes
        )
        .enumerated()
        .map { index, rawName in
            (index, DeviceActivityName(rawName))
        }
    }

    private func createDeviceSchedule(
        from schedule: FocusSchedule,
        segment: Int
    ) throws -> DeviceActivitySchedule {
        let segments = OvernightWindowSplit.segments(
            startMinutes: schedule.startTime.totalMinutes,
            endMinutes: schedule.endTime.totalMinutes
        )
        let window = segments[segment]

        var startComponents = DateComponents()
        startComponents.hour = window.start / 60
        startComponents.minute = window.start % 60

        var endComponents = DateComponents()
        let endHour = window.end == 24 * 60 ? 23 : window.end / 60
        let endMinute = window.end == 24 * 60 ? 59 : window.end % 60
        endComponents.hour = endHour
        endComponents.minute = endMinute

        return DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: true,
            warningTime: DateComponents(minute: 5)
        )
    }

    // MARK: - Shared Data Management

    private func saveScheduleWeekdayPayloads(_ schedule: FocusSchedule) {
        guard let defaults = sharedDefaults else { return }

        var allSchedules = loadAllScheduleData()
        allSchedules = allSchedules.filter { !$0.key.hasPrefix(schedule.id.uuidString) }

        var tokenData = (app: Data?.none, category: Data?.none, web: Data?.none)
        if let selection = schedule.appSelection {
            tokenData.app = try? JSONEncoder().encode(selection.applicationTokens)
            tokenData.category = try? JSONEncoder().encode(selection.categoryTokens)
            tokenData.web = try? JSONEncoder().encode(selection.webDomainTokens)
        }

        for weekday in schedule.days.sorted(by: { $0.rawValue < $1.rawValue }) {
            var sharedData = SharedScheduleData(
                scheduleId: schedule.id.uuidString,
                scheduleName: schedule.name,
                isStrictMode: schedule.isStrictMode,
                weekdayRawValue: weekday.rawValue,
                startHour: schedule.startTime.hour,
                startMinute: schedule.startTime.minute,
                endHour: schedule.endTime.hour,
                endMinute: schedule.endTime.minute
            )
            sharedData.appTokensData = tokenData.app
            sharedData.categoryTokensData = tokenData.category
            sharedData.webDomainTokensData = tokenData.web
            sharedData.websiteDomains = ScheduleWebsiteBackgroundPlanner.payloadWebsiteDomains(
                schedule.compiledWebsiteDomains
            )
            let key = DeviceActivityBudgetPlanner.payloadKey(
                scheduleId: schedule.id,
                weekdayRawValue: weekday.rawValue
            )
            allSchedules[key] = sharedData
        }

        if let data = try? JSONEncoder().encode(allSchedules) {
            defaults.set(data, forKey: schedulesKey)
        }
    }

    private func removeSchedulePayloads(for scheduleId: UUID) {
        guard let defaults = sharedDefaults else { return }

        var allSchedules = loadAllScheduleData()
        allSchedules = allSchedules.filter { !$0.key.hasPrefix(scheduleId.uuidString) }

        if let data = try? JSONEncoder().encode(allSchedules) {
            defaults.set(data, forKey: schedulesKey)
        }
    }

    private func clearAllSchedulePayloads() {
        sharedDefaults?.removeObject(forKey: schedulesKey)
    }

    private func removeScheduleData(_ scheduleId: String) {
        guard let defaults = sharedDefaults else { return }

        var allSchedules = loadAllScheduleData()
        allSchedules.removeValue(forKey: scheduleId)

        if let data = try? JSONEncoder().encode(allSchedules) {
            defaults.set(data, forKey: schedulesKey)
        }
    }

    private func loadAllScheduleData() -> [String: SharedScheduleData] {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: schedulesKey),
              let schedules = try? JSONDecoder().decode([String: SharedScheduleData].self, from: data) else {
            return [:]
        }
        return schedules
    }

    private func unregisterActivity(named rawName: String) {
        let activityName = DeviceActivityName(rawName)
        center.stopMonitoring([activityName])
        removeScheduleData(rawName)
        registeredSchedules.remove(rawName)
    }

    // MARK: - Persistence

    private func loadRegisteredSchedules() {
        if let saved = UserDefaults.standard.stringArray(forKey: "registeredDeviceActivitySchedules") {
            registeredSchedules = Set(saved)
        }
    }

    private func saveRegisteredSchedules() {
        UserDefaults.standard.set(Array(registeredSchedules), forKey: "registeredDeviceActivitySchedules")
    }
}
#endif
