import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation
import SafariServices

/// DeviceActivityMonitor that enforces schedule-based blocking
/// Runs as a separate process and receives callbacks when schedule intervals start/end
class ScheduleMonitor: DeviceActivityMonitor {

    // MARK: - App Group Shared Data

    private let appGroupId = "group.com.refocus.shared"
    private let schedulesKey = "deviceActivitySchedules"

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupId)
    }

    // Named stores must match iOSBlockEnforcer. Ending one context
    // must never clear another context's shields.
    private let scheduleStore = ManagedSettingsStore(named: ManagedSettingsStore.Name("schedule"))
    private let timerStore = ManagedSettingsStore(named: ManagedSettingsStore.Name("timer"))
    private let regretStore = ManagedSettingsStore(named: ManagedSettingsStore.Name("regretPrevention"))

    // MARK: - DeviceActivityMonitor Callbacks

    /// Called when a scheduled interval begins
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)

        if TimerSessionBoundary.isTimerSessionActivity(activity.rawValue) {
            return
        }

        if RegretWindowActivity.isRegretActivity(activity.rawValue) {
            applyRegretUnion(at: Date())
            return
        }

        applyScheduleUnion(at: Date(), fallbackActivity: activity.rawValue)
    }

    /// Called when a scheduled interval ends
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)

        if TimerSessionBoundary.isTimerSessionActivity(activity.rawValue) {
            clearStore(timerStore)
            publishRemovingSession()
            return
        }

        if RegretWindowActivity.isRegretActivity(activity.rawValue) {
            applyRegretUnion(at: Date())
            return
        }

        applyScheduleUnion(at: Date(), fallbackActivity: nil)
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
    }

    override func intervalWillStartWarning(for activity: DeviceActivityName) {
        super.intervalWillStartWarning(for: activity)
    }

    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
    }

    // MARK: - Blocking Logic

    private func applyScheduleUnion(at date: Date, fallbackActivity: String?) {
        let all = loadAllScheduleData()
        var active = all.filter { _, data in
            guard let window = data.blockingWindow else { return false }
            return ActiveBlockingWindowMatcher.contains(window, at: date)
        }

        if active.isEmpty,
           let fallbackActivity,
           let fallback = all[fallbackActivity],
           let window = fallback.blockingWindow,
           ActiveBlockingWindowMatcher.contains(window, at: date) {
            active = [fallbackActivity: fallback]
        }

        let matchingDomains = active.values.flatMap(\.websiteDomains)
        let safariWriteSucceeded = writeCompiledSafariRules(
            matchingScheduleDomains: matchingDomains,
            scheduleWindowsActive: !active.isEmpty
        )

        if ScheduleStoreLifecycle.shouldClearStore(activeWindowCount: active.count) {
            clearStore(scheduleStore)
            publishScheduleReasons([])
            return
        }

        let hasStoreTokens = applyTokenUnion(Array(active.values), to: scheduleStore)
        let unionInputs = sharedDefaults.map {
            ScheduleWebsiteBackgroundPlanner.loadUnionInputs(defaults: $0)
        }
        let compiledHosts = ScheduleWebsiteBackgroundPlanner.compiled(
            global: unionInputs?.global ?? [],
            session: unionInputs?.sessionActive == true ? unionInputs?.session ?? [] : [],
            matchingScheduleDomains: matchingDomains
        )
        let needsSafari = !compiledHosts.isEmpty
        let blockerEnabled = sharedDefaults.map(
            ScheduleWebsiteBackgroundPlanner.loadBlockerEnabled
        ) ?? false
        if ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
            hasStoreTokens: hasStoreTokens,
            needsSafari: needsSafari,
            writeSucceeded: safariWriteSucceeded,
            blockerEnabled: blockerEnabled
        ) {
            publishScheduleReasons(Array(active.values).map(\.scheduleName))
        } else {
            publishScheduleReasons([])
        }
    }

    private func applyRegretUnion(at date: Date) {
        let all = loadAllRegretData()
        let active = all.filter { _, data in
            guard let window = data.blockingWindow else { return false }
            return ActiveBlockingWindowMatcher.contains(window, at: date)
        }

        if ScheduleStoreLifecycle.shouldClearStore(activeWindowCount: active.count) {
            clearStore(regretStore)
            publishRegretReason(nil)
            return
        }

        let hasStoreTokens = applyTokenUnion(Array(active.values), to: regretStore)
        let matchingScheduleDomains = matchingScheduleWebsiteDomains(at: date)
        let safariWriteSucceeded = writeCompiledSafariRules(
            matchingScheduleDomains: matchingScheduleDomains,
            scheduleWindowsActive: !matchingScheduleDomains.isEmpty || !active.isEmpty
        )
        let unionInputs = sharedDefaults.map {
            ScheduleWebsiteBackgroundPlanner.loadUnionInputs(defaults: $0)
        }
        let compiledHosts = ScheduleWebsiteBackgroundPlanner.compiled(
            global: unionInputs?.global ?? [],
            session: unionInputs?.sessionActive == true ? unionInputs?.session ?? [] : [],
            matchingScheduleDomains: matchingScheduleDomains
        )
        let needsSafari = !compiledHosts.isEmpty
        let blockerEnabled = sharedDefaults.map(
            ScheduleWebsiteBackgroundPlanner.loadBlockerEnabled
        ) ?? false
        if ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
            hasStoreTokens: hasStoreTokens,
            needsSafari: needsSafari,
            writeSucceeded: safariWriteSucceeded,
            blockerEnabled: blockerEnabled
        ) {
            publishRegretReason(active.values.first?.scheduleName)
        } else {
            publishRegretReason(nil)
        }
    }

    private func matchingScheduleWebsiteDomains(at date: Date) -> [String] {
        loadAllScheduleData().values.flatMap { data -> [String] in
            guard let window = data.blockingWindow,
                  ActiveBlockingWindowMatcher.contains(window, at: date) else {
                return []
            }
            return data.websiteDomains
        }
    }

    @discardableResult
    private func writeCompiledSafariRules(
        matchingScheduleDomains: [String],
        scheduleWindowsActive: Bool
    ) -> Bool {
        let defaults = sharedDefaults
        let inputs: (global: [String], session: [String], sessionActive: Bool, nonTimerActive: Bool)
        if let defaults {
            inputs = ScheduleWebsiteBackgroundPlanner.loadUnionInputs(defaults: defaults)
        } else {
            inputs = ([], [], false, false)
        }
        let compiled = ScheduleWebsiteBackgroundPlanner.compiled(
            global: inputs.global,
            session: inputs.sessionActive ? inputs.session : [],
            matchingScheduleDomains: matchingScheduleDomains
        )
        let domains = ScheduleWebsiteBackgroundPlanner.domainsToWrite(
            compiled: compiled,
            sessionActive: inputs.sessionActive,
            scheduleWindowsActive: scheduleWindowsActive,
            nonTimerContextActive: inputs.nonTimerActive
        )
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupId
        ) else {
            defaults?.set(true, forKey: ScheduleWebsiteBackgroundPlanner.writeFailedKey)
            return false
        }
        do {
            let data = try ScheduleWebsiteBackgroundPlanner.blockerListJSON(domains: domains)
            try data.write(
                to: container.appendingPathComponent(ScheduleWebsiteBackgroundPlanner.blockerListFilename),
                options: Data.WritingOptions.atomic
            )
            SFContentBlockerManager.reloadContentBlocker(
                withIdentifier: "Zero.Re-Focus.ContentBlocker",
                completionHandler: { _ in }
            )
            defaults?.set(false, forKey: ScheduleWebsiteBackgroundPlanner.writeFailedKey)
            return true
        } catch {
            defaults?.set(true, forKey: ScheduleWebsiteBackgroundPlanner.writeFailedKey)
            return false
        }
    }

    @discardableResult
    private func applyTokenUnion(_ payloads: [SharedScheduleData], to store: ManagedSettingsStore) -> Bool {
        var applications = Set<ApplicationToken>()
        var categories = Set<ActivityCategoryToken>()
        var webDomains = Set<WebDomainToken>()

        for data in payloads {
            if let appTokensData = data.appTokensData,
               let tokens = try? JSONDecoder().decode(Set<ApplicationToken>.self, from: appTokensData) {
                applications.formUnion(tokens)
            }
            if let categoryTokensData = data.categoryTokensData,
               let tokens = try? JSONDecoder().decode(Set<ActivityCategoryToken>.self, from: categoryTokensData) {
                categories.formUnion(tokens)
            }
            if let webTokensData = data.webDomainTokensData,
               let tokens = try? JSONDecoder().decode(Set<WebDomainToken>.self, from: webTokensData) {
                webDomains.formUnion(tokens)
            }
        }

        store.shield.applications = applications.isEmpty ? nil : applications
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        store.shield.webDomains = webDomains.isEmpty ? nil : webDomains
        return !applications.isEmpty || !categories.isEmpty || !webDomains.isEmpty
    }

    private func clearStore(_ store: ManagedSettingsStore) {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
    }

    private func loadAllScheduleData() -> [String: SharedScheduleData] {
        guard let defaults = sharedDefaults,
              let allSchedulesData = defaults.data(forKey: schedulesKey),
              let allSchedules = try? JSONDecoder().decode([String: SharedScheduleData].self, from: allSchedulesData) else {
            return [:]
        }
        return allSchedules
    }

    private func loadAllRegretData() -> [String: SharedScheduleData] {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: "deviceActivityRegretWindows"),
              let windows = try? JSONDecoder().decode([String: SharedScheduleData].self, from: data) else {
            return [:]
        }
        return windows
    }

    private func publishScheduleReasons(_ names: [String]) {
        guard let defaults = sharedDefaults else { return }
        let next = ShieldSubtitlePlanner.replacingSchedules(
            in: ShieldSubtitlePlanner.load(from: defaults),
            names: names
        )
        ShieldSubtitlePlanner.persist(next, defaults: defaults)
    }

    private func publishRegretReason(_ name: String?) {
        guard let defaults = sharedDefaults else { return }
        let next = ShieldSubtitlePlanner.replacingRegret(
            in: ShieldSubtitlePlanner.load(from: defaults),
            name: name
        )
        ShieldSubtitlePlanner.persist(next, defaults: defaults)
    }

    private func publishRemovingSession() {
        guard let defaults = sharedDefaults else { return }
        let next = ShieldSubtitlePlanner.removingSession(
            in: ShieldSubtitlePlanner.load(from: defaults)
        )
        ShieldSubtitlePlanner.persist(next, defaults: defaults)
    }
}

// MARK: - Shared Data Model

struct SharedScheduleData: Codable {
    let scheduleId: String
    let scheduleName: String
    let isStrictMode: Bool
    let weekdayRawValue: Int?
    let startHour: Int?
    let startMinute: Int?
    let endHour: Int?
    let endMinute: Int?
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
