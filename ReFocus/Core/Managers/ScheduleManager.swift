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
    @Published private(set) var activeSchedules: [FocusSchedule] = []
    @Published private(set) var isScheduleActive: Bool = false
    @Published private(set) var activeScheduleIsProofTest: Bool = false
    @Published private(set) var lastScheduleProofTestReceipt: ScheduleProofTestReceipt?
    @Published private(set) var scheduleProofTestReceipts: [ScheduleProofTestReceipt] = []
    @Published private(set) var lastScheduleActivationRefusal: ScheduleActivationRefusal?
    @Published private(set) var lastBackgroundWhenFailure: String?
    @Published private(set) var lastContextApplyFailure: String?

    /// Live-updating remaining time (updates every second when active)
    @Published private(set) var liveRemainingTime: TimeInterval = 0

    /// Time until next schedule starts (updates every minute when inactive)
    @Published private(set) var timeUntilNextSchedule: TimeInterval?

    // MARK: - Private Properties

    static let scheduleProofTestDuration: TimeInterval = 60

    private let schedulesKey = "focusSchedules"
    private let scheduleProofHistoryKey = "scheduleProofTestReceipts"
    private let scheduleProofHistoryLimit = 6
    private var checkTask: Task<Void, Never>?
    private var countdownTask: Task<Void, Never>?
    private var manualScheduleEndDate: Date?
    private var activeScheduleProofTestStartedAt: Date?

    private var isApplyingScheduleCheck = false
    private var pendingScheduleCheck = false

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
    }

    #if os(iOS)
    /// Register all enabled schedules with DeviceActivityCenter
    private func registerSchedulesWithDeviceActivity() {
        let failed = DeviceActivityScheduler.shared.registerAllSchedules(schedules)
        guard !failed.isEmpty else { return }
        for id in failed {
            if let index = schedules.firstIndex(where: { $0.id == id }) {
                schedules[index].isEnabled = false
            }
        }
        lastBackgroundWhenFailure = DeviceActivityBudgetPlanner.backgroundWhenFailedCopy
        saveSchedules()
    }

    private func registerOrDisable(_ schedule: inout FocusSchedule) {
        guard schedule.isEnabled else {
            DeviceActivityScheduler.shared.unregisterSchedule(schedule.id)
            return
        }
        do {
            try DeviceActivityScheduler.shared.updateSchedule(schedule)
            if DeviceActivityScheduler.shared.lastError == nil {
                lastBackgroundWhenFailure = nil
            }
        } catch {
            schedule.isEnabled = false
            lastBackgroundWhenFailure = DeviceActivityBudgetPlanner.backgroundWhenFailedCopy
            Log.Schedule.error("Failed to register schedule with DeviceActivity", error: error)
        }
    }
    #endif

    func configure(with enforcementManager: BlockEnforcementManager) {
        self.blockEnforcementManager = enforcementManager
        checkActiveSchedule()
    }

    // MARK: - Schedule Management

    func addSchedule(_ schedule: FocusSchedule, syncToServer: Bool = true) {
        var stored = schedule
        #if os(iOS)
        registerOrDisable(&stored)
        #endif
        schedules.append(stored)
        saveSchedules()

        if syncToServer {
            Task {
                do {
                    try await ScheduleSyncManager.shared.pushSchedule(stored)
                } catch {
                    Log.Sync.error("Failed to sync new schedule", error: error)
                }
            }
        }

        checkActiveSchedule()
    }

    func updateSchedule(_ schedule: FocusSchedule, syncToServer: Bool = true) {
        if let index = schedules.firstIndex(where: { $0.id == schedule.id }) {
            var stored = schedule
            #if os(iOS)
            registerOrDisable(&stored)
            #endif
            schedules[index] = stored
            saveSchedules()

            if syncToServer {
                Task {
                    do {
                        try await ScheduleSyncManager.shared.updateSchedule(stored)
                    } catch {
                        Log.Sync.error("Failed to sync updated schedule", error: error)
                    }
                }
            }

            checkActiveSchedule()
        }
    }

    func deleteSchedule(id: UUID, syncToServer: Bool = true) {
        let schedule = schedules.first { $0.id == id }
        schedules.removeAll { $0.id == id }
        saveSchedules()

        if let schedule = schedule, syncToServer {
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
        var stored = schedule
        registerOrDisable(&stored)
        if let index = schedules.firstIndex(where: { $0.id == stored.id }) {
            schedules[index] = stored
            if stored.isEnabled != schedule.isEnabled {
                saveSchedules()
            }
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
            if schedules[index].isEnabled && !mayEndOrDelete(schedules[index]) {
                return
            }
            var stored = schedules[index]
            stored.isEnabled.toggle()
            #if os(iOS)
            registerOrDisable(&stored)
            #endif
            schedules[index] = stored
            saveSchedules()
            checkActiveSchedule()

            Task {
                do {
                    try await ScheduleSyncManager.shared.updateSchedule(stored)
                } catch {
                    Log.Sync.error("Failed to sync toggled schedule", error: error)
                }
            }
        }
    }


        // MARK: - Schedule Checking

    private func startScheduleChecking() {
        checkTask?.cancel()
        checkTask = Task { @MainActor in
            while !Task.isCancelled {
                await applyScheduleCheck()
                try? await Task.sleep(for: .seconds(30)) // Check every 30 seconds
            }
        }
    }

    func checkActiveSchedule() {
        Task { @MainActor in
            await applyScheduleCheck()
        }
    }

    private func applyScheduleCheck() async {
        if isApplyingScheduleCheck {
            pendingScheduleCheck = true
            return
        }
        isApplyingScheduleCheck = true
        defer { isApplyingScheduleCheck = false }
        repeat {
            pendingScheduleCheck = false
            await checkActiveScheduleAndWait()
        } while pendingScheduleCheck
    }

    private func checkActiveScheduleAndWait() async {
        let now = Date()
        let calendar = Calendar.current

        if let manualScheduleEndDate {
            if manualScheduleEndDate > now, let activeSchedule {
                if !isScheduleActive {
                    let applied = await activateSchedulesIfReady([activeSchedule])
                    if applied {
                        isScheduleActive = true
                        startCountdownTimer()
                    } else {
                        clearManualScheduleAttempt()
                    }
                }
                return
            } else {
                recordScheduleProofTestReceipt(status: "Test completed")
                self.manualScheduleEndDate = nil
                activeScheduleIsProofTest = false
            }
        }

        var foundActiveSchedules: [FocusSchedule] = []

        for schedule in schedules where schedule.isEnabled {
            let isInWindow = ScheduleWindowPlanner.contains(
                startMinutes: schedule.startTime.totalMinutes,
                endMinutes: schedule.endTime.totalMinutes,
                selectedWeekdays: Set(schedule.days.map(\.rawValue)),
                at: now,
                calendar: calendar
            )
            guard isInWindow else { continue }
            foundActiveSchedules.append(schedule)
        }

        foundActiveSchedules.sort { lhs, rhs in
            if lhs.endTime != rhs.endTime { return lhs.endTime < rhs.endTime }
            return lhs.name < rhs.name
        }

        let foundActiveSchedule = foundActiveSchedules.first
        let wasActive = isScheduleActive
        activeSchedules = foundActiveSchedules
        activeSchedule = foundActiveSchedule
        isScheduleActive = false
        if foundActiveSchedule == nil {
            activeScheduleIsProofTest = false
        }

        // Handle enforcement changes — apply the union of every window that
        // still contains now so a shorter overlap cannot wipe a longer one.
        if !foundActiveSchedules.isEmpty {
            guard await activateSchedulesIfReady(foundActiveSchedules) else {
                activeSchedule = nil
                activeSchedules = []
                isScheduleActive = false
                activeScheduleIsProofTest = false
                stopCountdownTimer()
                updateTimeUntilNextSchedule()
                return
            }
            isScheduleActive = true
            if !wasActive {
                startCountdownTimer()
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
        timeUntilNextSchedule = ScheduleNextPlanner.secondsUntilNextStart(
            scheduleNextWindow(nextSchedule),
            now: Date()
        )
    }

    /// Find the next enabled schedule
    func findNextEnabledSchedule() -> FocusSchedule? {
        let windows = schedules.filter(\.isEnabled).map(scheduleNextWindow)
        guard let next = ScheduleNextPlanner.next(windows: windows, now: Date()) else {
            return nil
        }
        return schedules.first { $0.id.uuidString == next.id }
    }

    private func scheduleNextWindow(_ schedule: FocusSchedule) -> ScheduleNextPlanner.Window {
        ScheduleNextPlanner.Window(
            id: schedule.id.uuidString,
            startMinutes: schedule.startTime.totalMinutes,
            endMinutes: schedule.endTime.totalMinutes,
            selectedWeekdays: Set(schedule.days.map(\.rawValue))
        )
    }

    // MARK: - Manual Schedule Control

    /// Run a short proof test for a schedule without committing to its full window.
    func startScheduleProofTest(_ schedule: FocusSchedule) {
        activeScheduleIsProofTest = true
        activeScheduleProofTestStartedAt = Date()
        startManualSchedule(schedule, duration: Self.scheduleProofTestDuration)
    }

    private func startManualSchedule(_ schedule: FocusSchedule, duration: TimeInterval) {
        manualScheduleEndDate = Date().addingTimeInterval(duration)
        activeSchedule = schedule
        isScheduleActive = false
        Task { @MainActor in
            let applied = await activateSchedulesIfReady([schedule])
            if applied {
                isScheduleActive = true
                startCountdownTimer()
            } else {
                clearManualScheduleAttempt()
            }
        }
    }

    private func clearManualScheduleAttempt() {
        manualScheduleEndDate = nil
        activeSchedule = nil
        isScheduleActive = false
        activeScheduleIsProofTest = false
        activeScheduleProofTestStartedAt = nil
        updateTimeUntilNextSchedule()
    }

    @discardableResult
    private func activateSchedulesIfReady(_ schedules: [FocusSchedule]) async -> Bool {
        let tentativelyReady = schedules.filter { schedule in
            let refusal = scheduleActivationRefusal(for: schedule)
            if refusal == nil { return true }
            return MacWebsiteLiveFilterPlanner.shouldAttemptEnableBeforeRefusal(
                refusalIsFilterOff: refusal == .macWebsiteBlockingOff
            )
        }
        if tentativelyReady.isEmpty {
            if let first = schedules.first, let refusal = scheduleActivationRefusal(for: first) {
                lastScheduleActivationRefusal = refusal
            }
            blockEnforcementManager?.deactivateSchedule()
            return false
        }

        #if os(macOS)
        await blockEnforcementManager?.prepareMacScheduleWebsiteFilter(
            schedules: tentativelyReady
        )
        #endif

        let ready = tentativelyReady.filter { scheduleActivationRefusal(for: $0) == nil }
        if ready.isEmpty {
            if let first = tentativelyReady.first, let refusal = scheduleActivationRefusal(for: first) {
                lastScheduleActivationRefusal = refusal
            }
            blockEnforcementManager?.deactivateSchedule()
            return false
        }

        lastScheduleActivationRefusal = nil
        let applied = await blockEnforcementManager?.activateSchedules(ready) ?? false
        if applied {
            lastContextApplyFailure = nil
        } else {
            lastContextApplyFailure = ContextApplyHonestyPlanner.refusedCopy
        }
        return applied
    }

    func isCurrentlyActive(_ schedule: FocusSchedule) -> Bool {
        activeSchedules.contains { $0.id == schedule.id }
    }

    func mayEndOrDelete(_ schedule: FocusSchedule) -> Bool {
        StrictScheduleMutation.mayEndOrDelete(
            isCurrentlyActive: isCurrentlyActive(schedule) || (activeSchedule?.id == schedule.id && isScheduleActive),
            isStrict: schedule.isStrictMode
        )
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
        !normalizedDomains(from: schedule.compiledWebsiteDomains).isEmpty
    }

    private func normalizedDomains(from domains: [String]) -> Set<String> {
        Set(domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })
    }

    private func scheduleHasLocalTargets(_ schedule: FocusSchedule) -> Bool {
        #if os(iOS)
        return scheduleHasScreenTimeTargets(schedule)
        #elseif os(macOS)
        return !schedule.resolvedMacBundleIds.isEmpty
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

        return ScheduleWindowPlanner.remainingSeconds(
            startMinutes: schedule.startTime.totalMinutes,
            endMinutes: schedule.endTime.totalMinutes,
            selectedWeekdays: Set(schedule.days.map(\.rawValue)),
            now: Date()
        )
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
