import Foundation

enum ScheduleActivationChecklistVerificationError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ScheduleActivationChecklistVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleActivationChecklistVerificationError.missingContract(message)
    }
}

func run() throws {
    let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        scheduleListView.contains("private struct ScheduleActivationChecklistItem: Identifiable") &&
            scheduleListView.contains("let title: String") &&
            scheduleListView.contains("let status: String") &&
            scheduleListView.contains("let detail: String") &&
            scheduleListView.contains("let color: Color"),
        "ScheduleListView must define a typed activation checklist item instead of hard-coded copy-only rows."
    )

    try require(
        scheduleListView.contains("@StateObject private var websiteSyncManager = WebsiteSyncManager.shared") &&
            scheduleListView.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared") &&
            scheduleListView.contains("@StateObject private var premiumManager = PremiumManager.shared") &&
            scheduleListView.contains("@StateObject private var supabaseManager = SupabaseManager.shared"),
        "ScheduleListView must observe real policy, paired-device, account, and premium state for activation readiness."
    )

    try require(
        scheduleListView.contains("SafariContentBlockerManager.shared") &&
            scheduleListView.contains("BlockEnforcementManager.shared") &&
            scheduleListView.contains("NetworkExtensionManager.shared") &&
            scheduleListView.contains("MacAppBlocker.shared"),
        "ScheduleListView must use platform-specific blocker readiness on iOS and macOS."
    )

    try require(
        scheduleListView.contains("private func scheduleActivationChecklist(for schedule: FocusSchedule) -> [ScheduleActivationChecklistItem]") &&
            scheduleListView.contains("Schedule saved") &&
            scheduleListView.contains("private func scheduleWebsitePolicyItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem") &&
            scheduleListView.contains("id: \"website-policy\"") &&
            scheduleListView.contains("title: \"Saved sites\"") &&
            scheduleListView.contains("private func scheduleSyncReadinessItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem") &&
            scheduleListView.contains("id: \"schedule-sync\"") &&
            scheduleListView.contains("title: \"Schedules\"") &&
            scheduleListView.contains("private var schedulePairedDeviceReadinessItem: ScheduleActivationChecklistItem") &&
            scheduleListView.contains("id: \"paired-device\"") &&
            scheduleListView.contains("schedulePlatformReadinessItem(for: schedule)"),
        "Schedule templates must show a real activation checklist after creation using the current saved-sites, schedules, paired-device, and platform rows."
    )

    try require(
        scheduleListView.contains("scheduleSyncManager.hasScheduleSyncFailure") &&
            scheduleListView.contains("scheduleSyncManager.hasPendingScheduleSync") &&
            scheduleListView.contains("scheduleSyncManager.failedScheduleSyncIds.contains(schedule.id)") &&
            scheduleListView.contains("scheduleSyncManager.pendingScheduleSyncIds.contains(schedule.id)"),
        "Schedule activation checklist must distinguish failed, pending, and synced schedule mutations."
    )

    try require(
        scheduleListView.contains("deviceRegistry.hasRecentWebsitePolicyMatch") &&
            scheduleListView.contains("deviceRegistry.hasRecentWebsitePolicyMismatch") &&
            scheduleListView.contains("deviceRegistry.hasRecentlySeenOtherDevice") &&
            scheduleListView.contains("deviceRegistry.hasOtherDevices"),
        "Schedule activation checklist must distinguish matched, mismatched, fresh, stale, and missing paired-device proof."
    )

    try require(
        scheduleListView.contains("private func schedulePlatformReadinessItem(for schedule: FocusSchedule) -> ScheduleActivationChecklistItem") &&
            scheduleListView.contains("Screen Time + Safari") &&
            scheduleListView.contains("title = \"Safari\"") &&
            scheduleListView.contains("title = \"Screen Time\"") &&
            scheduleListView.contains("blockEnforcementManager.isScreenTimeAuthorized") &&
            scheduleListView.contains("contentBlocker.isEnabled") &&
            scheduleListView.contains("title: \"Mac\"") &&
            scheduleListView.contains("networkManager.isEnabled"),
        "Schedule activation checklist must show target-specific iOS and macOS setup in plain language."
    )

    try require(
        scheduleListView.contains("Ready check") &&
            scheduleListView.contains("ForEach(scheduleActivationChecklist(for: schedule))") &&
            scheduleListView.contains("scheduleChecklistRow("),
        "Schedule handoff card must render the activation checklist inside the post-template handoff."
    )

    try require(
        scheduleListView.contains("Diagnostics") &&
            scheduleListView.contains("openScheduleDiagnostics()") &&
            scheduleListView.contains("ReFocusDeepLinkKey.tab: \"settings\"") &&
            scheduleListView.contains("ReFocusDeepLinkKey.screen: \"protection-diagnostics\""),
        "Schedule activation handoff must route users to Protection diagnostics when readiness is incomplete."
    )

    try require(
        mobbinReferences.contains("Schedule Activation Checklist") &&
            mobbinReferences.contains("Ready check") &&
            mobbinReferences.contains("post-template activation proof"),
        "Mobbin references must record the schedule activation checklist benchmark pass."
    )

    try require(
        designQA.contains("Schedule Activation Checklist") &&
            designQA.contains("Ready check") &&
            designQA.contains("Diagnostics"),
        "Design QA must record the schedule activation checklist interaction decision."
    )

    try require(
        developmentStatus.contains("Schedule Activation Checklist") &&
            developmentStatus.contains("VerifyScheduleActivationChecklistContract.swift"),
        "Development status must record the schedule activation checklist feature and verifier."
    )

    print("Schedule activation checklist verified: template-created automations show real sync, paired-device, and platform readiness with diagnostics handoff.")
}

do {
    try run()
} catch {
    let message = "Schedule activation checklist verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
