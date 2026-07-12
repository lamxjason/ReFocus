import Foundation

enum FocusStartSyncReadinessContractError: Error, CustomStringConvertible {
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
        throw FocusStartSyncReadinessContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartSyncReadinessContractError.missingContract(message)
    }
}

let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    focus.contains("@StateObject private var syncCoordinator = SyncCoordinator.shared") &&
        focus.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared"),
    "FocusSessionView must observe sync coordinator and device registry state before showing start-surface sync readiness."
)

try require(
    focus.contains("websiteSyncManager.hasWebsiteSyncFailure || syncCoordinator.syncStatus == .error") &&
        focus.contains("websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting") &&
        focus.contains("deviceRegistry.hasRecentWebsitePolicyMismatch") &&
        focus.contains("deviceRegistry.hasRecentlySeenOtherDevice && !deviceRegistry.hasRecentWebsitePolicyMatch") &&
        focus.contains("deviceRegistry.hasRecentWebsitePolicyMatch"),
    "FocusSessionView sync logic must still distinguish retry, saving, different-site, check, and ready policy states behind the simplified badge."
)

try require(
    focus.contains("if activeBlockedSiteCount > 0 { return \"Saved\" }") &&
        focus.contains("return localDeviceStatusTitle") &&
        focus.contains("return \"iPhone\"") &&
        focus.contains("return \"Mac\"") &&
        !focus.contains("return \"Matched\"") &&
        !focus.contains("return \"Paired\"") &&
        !focus.contains("return \"Solo\"") &&
        !focus.contains("if premiumManager.isPremium && supabaseManager.isAuthenticated {\n            return \"Synced\"\n        }"),
    "FocusSessionView must keep the main badge friendly: saved, Mac, iPhone, saving, or retry instead of technical sync labels."
)

try require(
    focus.contains("private func openProtectionDiagnostics()") &&
        focus.contains("ReFocusDeepLinkKey.tab: \"settings\"") &&
        focus.contains("ReFocusDeepLinkKey.screen: \"protection-diagnostics\"") &&
        focus.contains("openProtectionDiagnostics()") &&
        !focus.contains(".disabled(premiumManager.isPremium && supabaseManager.isAuthenticated)"),
    "FocusSessionView sync badge must route paid users to Protection diagnostics instead of becoming disabled."
)

try require(
    focus.contains("private var sessionPreflightRows: [SessionPreflightRow]") &&
        focus.contains("private var compactPreflightStrip: some View") &&
        focus.contains("&& preflightNeedsRepair") &&
        focus.contains("focusNoticeTitle") &&
        focus.contains("focusNoticeDetail") &&
        focus.contains("openFocusNoticeAction()") &&
        !focus.contains("modeSelector\n                sessionPreflightPanel"),
    "FocusSessionView must keep protection diagnostics in repair-only UI instead of showing a full checklist in the normal Start flow."
)

try require(
    focus.contains("targetPreflightRow") &&
        focus.contains("websitePreflightRow") &&
        focus.contains("syncPreflightRow") &&
        focus.contains("lockPreflightRow"),
    "Protection preflight must cover blocklist targets, website policy, device sync, and commitment/lock readiness."
)

try require(
        focus.contains("activeSessionWebsiteDomains.count") &&
        focus.contains("websiteSyncManager.domains.union(activeModeWebsiteDomains)") &&
        focus.contains("Add sites for Focus.") &&
        !focus.contains("Add sites once. They stay available on Mac and iPhone.") &&
        focus.contains("shared website\\(activeSessionWebsiteDomains.count == 1 ? \"\" : \"s\") selected."),
    "Protection preflight must show the full active website policy count, not only selected-mode domains."
)

try require(
        focus.contains(".lineLimit(3)") &&
        focus.contains("Choose iPhone apps or shared websites before starting.") &&
        focus.contains("Saved sites on Mac and iPhone.") &&
        focus.contains("case setup") &&
        focus.contains("preflightNeedsRepair") &&
        focus.contains("Sites saved here") &&
        focus.contains("Retry so \\(pairedDeviceStatusTitle) gets the same sites.") &&
        focus.contains("return \"Open \\(pairedDeviceStatusTitle) once.\"") &&
        focus.contains("actionTitle: \"Retry\"") &&
        !focus.contains("Websites did not save") &&
        focus.contains("Saved sites differ") &&
        focus.contains("Session Lock needs yearly plan") &&
        !focus.contains("No apps or websites selected. Start would be a timer only."),
    "Focus repair copy must stay compact, plain-language, and limited to actual repair states."
)

try require(
    focus.contains("openQuickBlockEditor()") &&
        focus.contains("retryWebsitePolicySync()") &&
        focus.contains("openProtectionDiagnostics") &&
        focus.contains("try? await websiteSyncManager.retryPendingWebsiteMutations()") &&
        focus.contains("try? await syncCoordinator.bootstrapDeviceSync()"),
    "Protection preflight rows must attach direct repair actions for blocklist edits, policy retry, and diagnostics."
)

try require(
    developmentStatus.contains("Focus Start Sync Readiness"),
    "Development status must record the Focus start sync-readiness trust fix."
)

try require(
    mobbinReferences.contains("Start Session Protection Preflight") &&
        mobbinReferences.contains("62610278-84d2-49b6-a69d-8db452434530") &&
        mobbinReferences.contains("7541cb3a-7bc8-4e39-bba2-675eb8b88d01") &&
        mobbinReferences.contains("81f0e7b6-ece8-4f14-8c2a-7bdbf8d045ce"),
    "Mobbin references must record the start-session protection preflight benchmark pass."
)

print("Focus start sync readiness verified: start-surface sync badge uses real policy/device evidence, while repair details stay hidden unless something needs fixing.")
