import Foundation

enum MacFocusStartReadinessContractError: Error, CustomStringConvertible {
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
        throw MacFocusStartReadinessContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusStartReadinessContractError.missingContract(message)
    }
}

let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")

try require(
    macFocus.contains("@StateObject private var syncCoordinator = SyncCoordinator.shared") &&
        macFocus.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared") &&
        macFocus.contains("@StateObject private var networkManager = NetworkExtensionManager.shared"),
    "MacFocusView must observe sync, paired-device, and Network Filter state before showing Mac start readiness."
)

try require(
    macFocus.contains("private var macMetricStrip: some View") &&
        macFocus.contains("macStatusRow(") &&
        macFocus.contains("title: \"Time\"") &&
        macFocus.contains("title: \"Blocks\"") &&
        macFocus.contains("title: syncMetricTitle") &&
        macFocus.contains("private var macPreflightRows: [MacProtectionPreflightRow]") &&
        macFocus.contains("private var timerBelowRingContent: some View") &&
        !macFocus.contains("return isTimerActive || macSetupAttention != nil || sessionIsStrict") &&
        !macFocus.contains("if !isTimerActive {\n                modeSelector") &&
        !macFocus.contains("modeSelector\n                macProtectionPreflightPanel"),
    "MacFocusView must show simple Time, Blocks, and Sync rows in the normal Start flow, keeping duplicate setup cards, duplicate setup strips, and checklist logic out of the first scan."
)

try require(
    macFocus.contains("macTargetPreflightRow") &&
        macFocus.contains("macAppPermissionPreflightRow") &&
        macFocus.contains("macWebsiteFilterPreflightRow") &&
        macFocus.contains("macDeviceSyncPreflightRow") &&
        macFocus.contains("macCommitmentPreflightRow"),
    "Mac protection preflight must cover target policy, Accessibility app enforcement, Network Filter website enforcement, device sync, and commitment."
)

try require(
    macFocus.contains("MacAppBlocker.shared.hasAccessibilityPermission") &&
        macFocus.contains("MacAppBlocker.shared.requestAccessibilityPermission()") &&
        macFocus.contains("MacAppBlocker.shared.openAccessibilityPreferences()"),
    "Mac app preflight must expose Accessibility readiness and a direct repair action."
)

try require(
    macFocus.contains("networkManager.isEnabled") &&
        macFocus.contains("Turn on Mac to block sites.") &&
        macFocus.contains("requestMacWebsiteBlockingSetup") &&
        macFocus.contains("x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") &&
        macFocus.contains("await networkManager.loadFilterConfiguration()"),
    "Mac website preflight must expose Network Filter readiness and a direct System Settings/refresh action."
)

try require(
    macFocus.contains("activeSessionWebsiteDomains.count") &&
        macFocus.contains("websiteSyncManager.domains.union(activeModeWebsiteDomains)") &&
        macFocus.contains("will block during Focus.") &&
        macFocus.contains("return activeSessionWebsiteDomains.count"),
    "Mac preflight and metrics must use the full active website policy, not only global or selected-mode domains."
)

try require(
    macFocus.contains("websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error") &&
        macFocus.contains("websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting") &&
        macFocus.contains("deviceRegistry.hasRecentWebsitePolicyMismatch") &&
        macFocus.contains("deviceRegistry.hasRecentWebsitePolicyMatch") &&
        !macFocus.contains("if premiumManager.isPremium && supabaseManager.isAuthenticated {\n            return \"Synced\"\n        }"),
    "Mac sync status must distinguish retry, syncing, mismatch, verify, matched, paired, solo, and local/sign-in states."
)

try require(
    macFocus.contains("private func openProtectionDiagnostics()") &&
        macFocus.contains("ReFocusDeepLinkKey.screen: \"protection-diagnostics\"") &&
        macFocus.contains("openProtectionDiagnostics()") &&
        !macFocus.contains(".disabled(premiumManager.isPremium && supabaseManager.isAuthenticated)"),
    "Mac sync badge and preflight rows must route to Protection diagnostics instead of becoming disabled."
)

try require(
    macFocus.contains("retryMacWebsitePolicySync()") &&
        macFocus.contains("try? await websiteSyncManager.retryPendingWebsiteMutations()") &&
        macFocus.contains("_ = try? await syncCoordinator.bootstrapDeviceSync()") &&
        macFocus.contains("openMacBlockingEditor(tab:") &&
        macFocus.contains("requestMacWebsiteBlockingSetup()") &&
        macFocus.contains("Text(firstAction?.title ?? \"All set\")") &&
        macFocus.contains("Text(firstAction?.detail ?? \"All set.\")"),
    "Mac preflight rows must attach direct repair actions for blocklist edits, website sync retry, device diagnostics, Accessibility, and Network Filter setup."
)

try require(
    mobbinReferences.contains("Focus Start Repair-Only Simplification") &&
        mobbinReferences.contains("68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
        mobbinReferences.contains("1c506fb0-0146-49c2-9cf6-fd8466c9d705") &&
        mobbinReferences.contains("2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"),
    "Mobbin references must record the Focus start repair-only benchmark pass."
)

try require(
    developmentStatus.contains("Focus Start Repair-Only Simplification") &&
        developmentStatus.contains("VerifyMacFocusStartReadinessContract.swift"),
    "Development status must record the Focus start repair-only work."
)

try require(
    designQA.contains("Focus Start Repair-Only Simplification") &&
        designQA.contains("refocus-macos-focus-start-repair-only-2026-06-16.png"),
    "Design QA ledger must record the Focus start repair-only implementation."
)

print("Mac Focus start readiness verified: Mac start surface keeps Time, Blocks, Sync/Device rows and one compact repair path.")
