import Foundation
import Combine
#if os(iOS)
import DeviceActivity
import FamilyControls
#endif

struct ScheduleProofTestReceipt: Identifiable, Equatable, Codable {
    let id: UUID
    let scheduleID: UUID
    let scheduleName: String
    let startedAt: Date
    let endedAt: Date
    let duration: TimeInterval
    let localTargetCount: Int
    let websiteTargetCount: Int
    let status: String
}

enum ScheduleActivationRefusal: Equatable {
    case noProtectionTargets
    case screenTimeAuthorizationMissing
    case safariWebsiteBlockingOff
    case macWebsiteBlockingUnavailable
    case macWebsiteBlockingOff

    var title: String {
        switch self {
        case .noProtectionTargets:
            return "Add blockers"
        case .screenTimeAuthorizationMissing:
            return "Turn on Screen Time"
        case .safariWebsiteBlockingOff:
            return "Turn on Safari"
        case .macWebsiteBlockingUnavailable:
            return "Set up Mac"
        case .macWebsiteBlockingOff:
            return "Turn on Mac"
        }
    }

    var detail: String {
        switch self {
        case .noProtectionTargets:
            return "This schedule needs at least one app or website before it can protect you."
        case .screenTimeAuthorizationMissing:
            return "This schedule needs Screen Time before it can block apps on iPhone."
        case .safariWebsiteBlockingOff:
            return "This schedule needs Safari before saved sites can block on iPhone."
        case .macWebsiteBlockingUnavailable:
            return "Chrome still opens."
        case .macWebsiteBlockingOff:
            return "Turn on Mac to block saved sites here."
        }
    }
}

/// Manages recurring focus schedules
@MainActor
final class ScheduleManager: ObservableObject {
    static let shared = ScheduleManager()

    // MARK: - Published Properties

    @Published private(set) var schedules: [FocusSchedule] = []
    @Published private(set) var activeSchedule: FocusSchedule?
    @Published private(set) var isScheduleActive: Bool = false
    @Published private(set) var activeScheduleIsProofTest: Bool = false
    @Published private(set) var lastScheduleProofTestReceipt: ScheduleProofTestReceipt?
    @Published private(set) var scheduleProofTestReceipts: [ScheduleProofTestReceipt] = []
    @Published private(set) var lastScheduleActivationRefusal: ScheduleActivationRefusal?

    /// Live-updating remaining time (updates every second when active)
    @Published private(set) var liveRemainingTime: TimeInterval = 0

    /// Time until next schedule starts (updates every minute when inactive)
    @Published private(set) var timeUntilNextSchedule: TimeInterval?

    /// Schedule that was ended early (for showing post-end options)
    @Published private(set) var endedSchedule: FocusSchedule?

    /// Whether a schedule is currently skipped/paused
    @Published private(set) var isScheduleSkipped: Bool = false

    /// Break mode - pauses schedule temporarily
    @Published private(set) var isOnBreak: Bool = false
    @Published private(set) var breakRemainingTime: TimeInterval = 0
    @Published private(set) var breakSchedule: FocusSchedule?
    @Published private(set) var breakDuration: TimeInterval = 0

    // MARK: - Private Properties

    static let scheduleProofTestDuration: TimeInterval = 60

    private let schedulesKey = "focusSchedules"
    private let scheduleProofHistoryKey = "scheduleProofTestReceipts"
    private let scheduleProofHistoryLimit = 6
    private var checkTask: Task<Void, Never>?
    private var countdownTask: Task<Void, Never>?
    private var breakTask: Task<Void, Never>?
    private var breakEndTime: Date?
    private var manualScheduleEndDate: Date?
    private var activeScheduleProofTestStartedAt: Date?

    /// ID of schedule to skip until its window ends
    private var skippedScheduleId: UUID?
    /// Time when the skip expires (end of current schedule window)
    private var skipExpiresAt: Date?

    // MARK: - Dependencies

    private var blockEnforcementManager: BlockEnforcementManager?

    // MARK: - Initialization

    private init() {
        loadSchedules()
        loadScheduleProofTestReceipts()
        startScheduleChecking()

        // Register all schedules with DeviceActivityCenter for background enforcement
        #if os(iOS)
        registerSchedulesWithDeviceActivity()
        #endif
    }

    deinit {
        checkTask?.cancel()
        countdownTask?.cancel()
        breakTask?.cancel()
    }

    #if os(iOS)
    /// Register all enabled schedules with DeviceActivityCenter
    private func registerSchedulesWithDeviceActivity() {
        DeviceActivityScheduler.shared.registerAllSchedules(schedules)
    }
    #endif

    func configure(with enforcementManager: BlockEnforcementManager) {
        self.blockEnforcementManager = enforcementManager
        if let activeSchedule, isScheduleActive {
            _ = activateScheduleIfReady(activeSchedule)
        } else {
            checkActiveSchedule()
        }
    }

    // MARK: - Schedule Management

    func addSchedule(_ schedule: FocusSchedule, syncToServer: Bool = true) {
        schedules.append(schedule)
        saveSchedules()

        if syncToServer && ScheduleSyncManager.shared.canAttemptPremiumSync {
            // Sync to server
            Task {
                do {
                    try await ScheduleSyncManager.shared.pushSchedule(schedule)
                } catch {
                    Log.Sync.error("Failed to sync new schedule", error: error)
                }
            }
        }

        // Register with DeviceActivityCenter for background enforcement
        #if os(iOS)
        do {
            try DeviceActivityScheduler.shared.registerSchedule(schedule)
        } catch {
            Log.Schedule.error("Failed to register schedule with DeviceActivity", error: error)
        }
        #endif

        checkActiveSchedule()
    }

    func updateSchedule(_ schedule: FocusSchedule, syncToServer: Bool = true) {
        if let index = schedules.firstIndex(where: { $0.id == schedule.id }) {
            schedules[index] = schedule
            saveSchedules()

            if syncToServer && ScheduleSyncManager.shared.canAttemptPremiumSync {
                // Sync to server
                Task {
                    do {
                        try await ScheduleSyncManager.shared.updateSchedule(schedule)
                    } catch {
                        Log.Sync.error("Failed to sync updated schedule", error: error)
                    }
                }
            }

            // Update DeviceActivityCenter registration
            #if os(iOS)
            do {
                try DeviceActivityScheduler.shared.updateSchedule(schedule)
            } catch {
                Log.Schedule.error("Failed to update schedule with DeviceActivity", error: error)
            }
            #endif

            checkActiveSchedule()
        }
    }

    func deleteSchedule(id: UUID, syncToServer: Bool = true) {
        let schedule = schedules.first { $0.id == id }
        schedules.removeAll { $0.id == id }
        saveSchedules()

        if let schedule = schedule, syncToServer && ScheduleSyncManager.shared.canAttemptPremiumSync {
            // Sync to server
            Task {
                do {
                    try await ScheduleSyncManager.shared.deleteSchedule(schedule)
                } catch {
                    Log.Sync.error("Failed to sync deleted schedule", error: error)
                }
            }
        }

        // Unregister from DeviceActivityCenter
        #if os(iOS)
        DeviceActivityScheduler.shared.unregisterSchedule(id)
        #endif

        checkActiveSchedule()
    }

    func upsertScheduleFromSync(_ schedule: FocusSchedule) {
        if let index = schedules.firstIndex(where: { $0.id == schedule.id }) {
            schedules[index] = schedule
        } else {
            schedules.append(schedule)
        }

        saveSchedules()

        #if os(iOS)
        do {
            try DeviceActivityScheduler.shared.updateSchedule(schedule)
        } catch {
            Log.Schedule.error("Failed to update synced schedule with DeviceActivity", error: error)
        }
        #endif

        checkActiveSchedule()
    }

    func deleteScheduleFromSync(id: UUID) {
        schedules.removeAll { $0.id == id }
        saveSchedules()

        #if os(iOS)
        DeviceActivityScheduler.shared.unregisterSchedule(id)
        #endif

        checkActiveSchedule()
    }

    func duplicateSchedule(id: UUID) {
        guard let schedule = schedules.first(where: { $0.id == id }) else { return }
        let duplicate = schedule.duplicate()
        addSchedule(duplicate)
    }

    func clearLocalAppSelections() -> Int {
        var clearedCount = 0

        for index in schedules.indices {
            guard schedules[index].appSelectionData != nil else { continue }
            schedules[index].appSelectionData = nil
            clearedCount += 1

            #if os(iOS)
            do {
                try DeviceActivityScheduler.shared.updateSchedule(schedules[index])
            } catch {
                Log.Schedule.error("Failed to update schedule after clearing local app selection", error: error)
            }
            #endif
        }

        if clearedCount > 0 {
            saveSchedules()
            checkActiveSchedule()
        }

        return clearedCount
    }

    func toggleSchedule(id: UUID) {
        if let index = schedules.firstIndex(where: { $0.id == id }) {
            schedules[index].isEnabled.toggle()
            saveSchedules()
            checkActiveSchedule()

            if ScheduleSyncManager.shared.canAttemptPremiumSync {
                let toggledSchedule = schedules[index]
                Task {
                    do {
                        try await ScheduleSyncManager.shared.updateSchedule(toggledSchedule)
                    } catch {
                        Log.Sync.error("Failed to sync toggled schedule", error: error)
                    }
                }
            }

            // Update DeviceActivityCenter
            #if os(iOS)
            do {
                try DeviceActivityScheduler.shared.updateSchedule(schedules[index])
            } catch {
                Log.Schedule.error("Failed to toggle schedule with DeviceActivity", error: error)
            }
            #endif
        }
    }


        // MARK: - Schedule Checking

    private func startScheduleChecking() {
        checkTask?.cancel()
        checkTask = Task { @MainActor in
            while !Task.isCancelled {
                checkActiveSchedule()
                try? await Task.sleep(for: .seconds(30)) // Check every 30 seconds
            }
        }
    }

    func checkActiveSchedule() {
        let now = Date()
        let calendar = Calendar.current
        let currentWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        let currentTime = TimeComponents.from(date: now)

        // Check if skip has expired
        if let expiry = skipExpiresAt, now >= expiry {
            clearSkip()
        }

        if let manualScheduleEndDate {
            if manualScheduleEndDate > now, let activeSchedule {
                if !isScheduleActive {
                    isScheduleActive = true
                    blockEnforcementManager?.activateSchedule(activeSchedule)
                    startCountdownTimer()
                }
                return
            } else {
                recordScheduleProofTestReceipt(status: "Test completed")
                self.manualScheduleEndDate = nil
                activeScheduleIsProofTest = false
            }
        }

        var foundActiveSchedule: FocusSchedule?

        for schedule in schedules where schedule.isEnabled {
            guard let weekday = currentWeekday,
                  schedule.days.contains(weekday) else {
                continue
            }

            if currentTime >= schedule.startTime && currentTime < schedule.endTime {
                // Check if this schedule is currently skipped
                if schedule.id == skippedScheduleId {
                    continue // Skip this schedule
                }
                foundActiveSchedule = schedule
                break
            }
        }

        let wasActive = isScheduleActive
        let previousActiveSchedule = activeSchedule
        activeSchedule = foundActiveSchedule
        isScheduleActive = foundActiveSchedule != nil
        if foundActiveSchedule == nil {
            activeScheduleIsProofTest = false
        }

        // Handle enforcement changes
        if let foundActiveSchedule, !wasActive {
            guard activateScheduleIfReady(foundActiveSchedule) else {
                activeSchedule = nil
                isScheduleActive = false
                activeScheduleIsProofTest = false
                stopCountdownTimer()
                updateTimeUntilNextSchedule()
                return
            }
            startCountdownTimer()
        } else if let foundActiveSchedule, previousActiveSchedule != foundActiveSchedule {
            guard activateScheduleIfReady(foundActiveSchedule) else {
                activeSchedule = nil
                isScheduleActive = false
                activeScheduleIsProofTest = false
                stopCountdownTimer()
                updateTimeUntilNextSchedule()
                return
            }
        } else if !isScheduleActive && wasActive {
            blockEnforcementManager?.deactivateSchedule()
            stopCountdownTimer()
        }

        // Update time until next schedule when not active
        if !isScheduleActive {
            updateTimeUntilNextSchedule()
        }
    }

    // MARK: - Live Countdown Timer

    private func startCountdownTimer() {
        stopCountdownTimer()
        countdownTask = Task { @MainActor in
            while !Task.isCancelled && isScheduleActive {
                if let remaining = remainingTimeInSchedule {
                    liveRemainingTime = remaining
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func stopCountdownTimer() {
        countdownTask?.cancel()
        countdownTask = nil
        liveRemainingTime = 0
    }

    private func updateTimeUntilNextSchedule() {
        guard let nextSchedule = findNextEnabledSchedule() else {
            timeUntilNextSchedule = nil
            return
        }

        let now = Date()
        let calendar = Calendar.current
        let currentWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        let currentTime = TimeComponents.from(date: now)

        // Check if it's today
        if let weekday = currentWeekday,
           nextSchedule.days.contains(weekday),
           nextSchedule.startTime > currentTime {
            let nowComponents = calendar.dateComponents([.hour, .minute, .second], from: now)
            let nowMinutes = (nowComponents.hour ?? 0) * 60 + (nowComponents.minute ?? 0)
            let nowSeconds = nowMinutes * 60 + (nowComponents.second ?? 0)
            let targetSeconds = nextSchedule.startTime.totalMinutes * 60
            timeUntilNextSchedule = TimeInterval(targetSeconds - nowSeconds)
            return
        }

        // Find the next day
        for dayOffset in 1...7 {
            let futureDate = calendar.date(byAdding: .day, value: dayOffset, to: now) ?? now
            let futureWeekday = Weekday(rawValue: calendar.component(.weekday, from: futureDate))

            if let weekday = futureWeekday, nextSchedule.days.contains(weekday) {
                let startOfToday = calendar.startOfDay(for: now)
                let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday)!
                let targetDate = calendar.date(bySettingHour: nextSchedule.startTime.hour,
                                               minute: nextSchedule.startTime.minute,
                                               second: 0,
                                               of: targetDay)!
                timeUntilNextSchedule = targetDate.timeIntervalSince(now)
                return
            }
        }

        timeUntilNextSchedule = nil
    }

    /// Find the next enabled schedule
    func findNextEnabledSchedule() -> FocusSchedule? {
        let now = Date()
        let calendar = Calendar.current
        let currentWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        let currentTime = TimeComponents.from(date: now)

        let enabledSchedules = schedules.filter { $0.isEnabled }

        // Look for next schedule today
        for schedule in enabledSchedules {
            if let weekday = currentWeekday,
               schedule.days.contains(weekday),
               schedule.startTime > currentTime {
                return schedule
            }
        }

        // Look for schedule on upcoming days
        for dayOffset in 1...7 {
            let futureDate = calendar.date(byAdding: .day, value: dayOffset, to: now) ?? now
            let futureWeekday = Weekday(rawValue: calendar.component(.weekday, from: futureDate))

            for schedule in enabledSchedules {
                if let weekday = futureWeekday, schedule.days.contains(weekday) {
                    return schedule
                }
            }
        }

        return nil
    }

    // MARK: - Manual Schedule Control

    /// Manually end an active schedule early
    func endScheduleEarly() {
        guard isScheduleActive, let schedule = activeSchedule else { return }

        // Store the ended schedule for UI to show options
        endedSchedule = schedule

        // Calculate when the current schedule window ends
        let calendar = Calendar.current
        let now = Date()
        let endTimeToday = manualScheduleEndDate ?? calendar.date(
            bySettingHour: schedule.endTime.hour,
            minute: schedule.endTime.minute,
            second: 0,
            of: now
        ) ?? now
        recordScheduleProofTestReceipt(status: "Stopped early")
        manualScheduleEndDate = nil

        // Set up skip until the schedule window ends
        skippedScheduleId = schedule.id
        skipExpiresAt = endTimeToday
        isScheduleSkipped = true
        activeScheduleIsProofTest = false

        // Stop only this schedule's enforcement context
        blockEnforcementManager?.deactivateSchedule()

        // Stop countdown
        stopCountdownTimer()

        // Clear active schedule
        activeSchedule = nil
        isScheduleActive = false

        // Update time until next
        updateTimeUntilNextSchedule()
    }

    /// Resume a schedule that was ended early
    func resumeSchedule() {
        clearSkip()
        endedSchedule = nil
        checkActiveSchedule()
    }

    /// Clear the schedule skip (called when skip expires or user resumes)
    private func clearSkip() {
        skippedScheduleId = nil
        skipExpiresAt = nil
        isScheduleSkipped = false
    }

    /// Clear the ended schedule info (called when user dismisses the post-end view)
    func clearEndedSchedule() {
        endedSchedule = nil
    }

    /// Get remaining time until skip expires (for UI)
    var skipRemainingTime: TimeInterval? {
        guard let expiry = skipExpiresAt else { return nil }
        let remaining = expiry.timeIntervalSinceNow
        return remaining > 0 ? remaining : nil
    }

    /// Get the schedule that is currently skipped/paused
    var skippedSchedule: FocusSchedule? {
        guard let id = skippedScheduleId else { return nil }
        return schedules.first { $0.id == id }
    }

    // MARK: - Break Mode

    /// Start a break from the current schedule
    /// When break ends, automatically resume the schedule
    func startBreak(duration: TimeInterval, for schedule: FocusSchedule) {
        // Store the schedule we're breaking from
        breakSchedule = schedule
        breakDuration = duration
        breakRemainingTime = duration
        breakEndTime = Date().addingTimeInterval(duration)
        isOnBreak = true

        // Keep the skip active during break (blocking is paused)
        // Don't call clearSkip() here

        // Start break countdown timer
        breakTask?.cancel()
        breakTask = Task { @MainActor in
            while !Task.isCancelled && isOnBreak {
                if let endTime = breakEndTime {
                    let remaining = endTime.timeIntervalSinceNow
                    if remaining <= 0 {
                        // Break is over, resume schedule
                        endBreak()
                        break
                    }
                    breakRemainingTime = remaining
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// End the break and resume the schedule
    func endBreak() {
        breakTask?.cancel()
        breakTask = nil

        let scheduleToResume = breakSchedule

        // Clear break state
        isOnBreak = false
        breakRemainingTime = 0
        breakDuration = 0
        breakEndTime = nil
        breakSchedule = nil

        // Resume the schedule if it's still in its time window
        if scheduleToResume != nil {
            clearSkip()
            endedSchedule = nil
            checkActiveSchedule()
        }
    }

    /// Cancel break without resuming schedule
    func cancelBreak() {
        breakTask?.cancel()
        breakTask = nil

        isOnBreak = false
        breakRemainingTime = 0
        breakDuration = 0
        breakEndTime = nil
        breakSchedule = nil
    }

    /// Manually start a schedule now (even if not scheduled)
    func startScheduleNow(_ schedule: FocusSchedule) {
        let durationMinutes = max(1, schedule.endTime.totalMinutes - schedule.startTime.totalMinutes)
        let manualDuration = TimeInterval(durationMinutes * 60)
        activeScheduleIsProofTest = false
        activeScheduleProofTestStartedAt = nil
        startManualSchedule(schedule, duration: manualDuration)
    }

    /// Run a short proof test for a schedule without committing to its full window.
    func startScheduleProofTest(_ schedule: FocusSchedule) {
        activeScheduleIsProofTest = true
        activeScheduleProofTestStartedAt = Date()
        startManualSchedule(schedule, duration: Self.scheduleProofTestDuration)
    }

    private func startManualSchedule(_ schedule: FocusSchedule, duration: TimeInterval) {
        manualScheduleEndDate = Date().addingTimeInterval(duration)
        activeSchedule = schedule
        isScheduleActive = true
        guard activateScheduleIfReady(schedule) else {
            manualScheduleEndDate = nil
            activeSchedule = nil
            isScheduleActive = false
            activeScheduleIsProofTest = false
            activeScheduleProofTestStartedAt = nil
            updateTimeUntilNextSchedule()
            return
        }
        startCountdownTimer()
    }

    @discardableResult
    private func activateScheduleIfReady(_ schedule: FocusSchedule) -> Bool {
        if let refusal = scheduleActivationRefusal(for: schedule) {
            lastScheduleActivationRefusal = refusal
            blockEnforcementManager?.deactivateSchedule()
            return false
        }

        lastScheduleActivationRefusal = nil
        blockEnforcementManager?.activateSchedule(schedule)
        return true
    }

    private func scheduleActivationRefusal(for schedule: FocusSchedule) -> ScheduleActivationRefusal? {
        guard scheduleHasProtectionTargets(schedule) else {
            return .noProtectionTargets
        }

        #if os(iOS)
        if scheduleHasScreenTimeTargets(schedule) &&
            !(blockEnforcementManager?.isScreenTimeAuthorized ?? false) {
            return .screenTimeAuthorizationMissing
        }

        if scheduleHasWebsiteTargets(schedule) &&
            !SafariContentBlockerManager.shared.isEnabled {
            return .safariWebsiteBlockingOff
        }
        #elseif os(macOS)
        if scheduleHasWebsiteTargets(schedule) &&
            !NetworkExtensionManager.shared.isEnabled {
            if !NetworkExtensionManager.shared.hasRequiredBlockingEntitlements ||
                NetworkExtensionManager.shared.activationFailureNeedsSignedBuild {
                return .macWebsiteBlockingUnavailable
            }

            return .macWebsiteBlockingOff
        }
        #endif

        return nil
    }

    private func scheduleHasProtectionTargets(_ schedule: FocusSchedule) -> Bool {
        scheduleHasWebsiteTargets(schedule) || scheduleHasLocalTargets(schedule)
    }

    private func scheduleHasWebsiteTargets(_ schedule: FocusSchedule) -> Bool {
        !normalizedDomains(from: schedule.websiteDomains).isEmpty
    }

    private func normalizedDomains(from domains: [String]) -> Set<String> {
        Set(domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })
    }

    private func scheduleHasLocalTargets(_ schedule: FocusSchedule) -> Bool {
        #if os(iOS)
        return scheduleHasScreenTimeTargets(schedule)
        #elseif os(macOS)
        return !MacAppBlocker.shared.blockedBundleIds.isEmpty
        #else
        return false
        #endif
    }

    #if os(iOS)
    private func scheduleHasScreenTimeTargets(_ schedule: FocusSchedule) -> Bool {
        guard let selection = schedule.appSelection else { return false }
        return !selection.applicationTokens.isEmpty ||
            !selection.categoryTokens.isEmpty ||
            !selection.webDomainTokens.isEmpty
    }
    #endif

    private func recordScheduleProofTestReceipt(status: String) {
        guard activeScheduleIsProofTest,
              let schedule = activeSchedule,
              let startedAt = activeScheduleProofTestStartedAt else {
            return
        }

        let endedAt = Date()
        let receipt = ScheduleProofTestReceipt(
            id: UUID(),
            scheduleID: schedule.id,
            scheduleName: schedule.name,
            startedAt: startedAt,
            endedAt: endedAt,
            duration: max(0, endedAt.timeIntervalSince(startedAt)),
            localTargetCount: schedule.blockedAppsCount + schedule.blockedCategoriesCount,
            websiteTargetCount: schedule.websiteDomains.count,
            status: status
        )
        lastScheduleProofTestReceipt = receipt
        scheduleProofTestReceipts = Array(([receipt] + scheduleProofTestReceipts).prefix(scheduleProofHistoryLimit))
        saveScheduleProofTestReceipts()
        activeScheduleProofTestStartedAt = nil
    }

    // Calculate remaining time in current schedule
    var remainingTimeInSchedule: TimeInterval? {
        if let remaining = manualScheduleEndDate?.timeIntervalSinceNow {
            return max(0, remaining)
        }

        guard let schedule = activeSchedule else { return nil }

        let now = Date()
        let calendar = Calendar.current

        var endComponents = calendar.dateComponents([.year, .month, .day], from: now)
        endComponents.hour = schedule.endTime.hour
        endComponents.minute = schedule.endTime.minute

        guard let endDate = calendar.date(from: endComponents) else { return nil }
        return endDate.timeIntervalSince(now)
    }

    // MARK: - Persistence

    /// Cross-account safety: drop the previous account's schedules (and their
    /// DeviceActivity registrations) so a different signed-in account is not
    /// blocked by — and does not upload — schedules it doesn't own.
    func resetForAccountChange() {
        #if os(iOS)
        for schedule in schedules {
            DeviceActivityScheduler.shared.unregisterSchedule(schedule.id)
        }
        #endif

        schedules = []
        saveSchedules()

        scheduleProofTestReceipts = []
        lastScheduleProofTestReceipt = nil
        UserDefaults.standard.removeObject(forKey: scheduleProofHistoryKey)

        checkActiveSchedule()
    }

    private func loadSchedules() {
        if let data = UserDefaults.standard.data(forKey: schedulesKey),
           let decoded = try? JSONDecoder().decode([FocusSchedule].self, from: data) {
            schedules = decoded
        }
    }

    private func saveSchedules() {
        if let data = try? JSONEncoder().encode(schedules) {
            UserDefaults.standard.set(data, forKey: schedulesKey)
        }
    }

    private func loadScheduleProofTestReceipts() {
        if let data = UserDefaults.standard.data(forKey: scheduleProofHistoryKey),
           let decoded = try? JSONDecoder().decode([ScheduleProofTestReceipt].self, from: data) {
            scheduleProofTestReceipts = Array(decoded.prefix(scheduleProofHistoryLimit))
            lastScheduleProofTestReceipt = scheduleProofTestReceipts.first
        }
    }

    private func saveScheduleProofTestReceipts() {
        if let data = try? JSONEncoder().encode(scheduleProofTestReceipts) {
            UserDefaults.standard.set(data, forKey: scheduleProofHistoryKey)
        }
    }

    // MARK: - Preview Helpers

    #if DEBUG
    static var preview: ScheduleManager {
        let manager = ScheduleManager()
        manager.schedules = [
            FocusSchedule(
                id: UUID(),
                name: "Work Hours",
                startTime: TimeComponents(hour: 9, minute: 0),
                endTime: TimeComponents(hour: 17, minute: 0),
                days: Set(Weekday.weekdays),
                isEnabled: true,
                isStrictMode: false,
                focusModeId: nil,
                themeGradient: .ocean
            ),
            FocusSchedule(
                id: UUID(),
                name: "Morning Focus",
                startTime: TimeComponents(hour: 6, minute: 0),
                endTime: TimeComponents(hour: 8, minute: 0),
                days: Set(Weekday.allCases),
                isEnabled: false,
                isStrictMode: true,
                focusModeId: nil,
                themeGradient: .amber
            )
        ]
        return manager
    }

    #endif
}
