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
    macFocus.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared") &&
        macFocus.contains("@StateObject private var networkManager = NetworkExtensionManager.shared"),
    "MacFocusView must observe paired-device and Network Filter state before showing Mac start readiness.")
)

try require(
    macFocus.contains("FocusIdleView(") &&
        macFocus.contains("FocusBlockersRowPlanner.row(") &&
        macFocus.contains("FocusStartRoutePlanner.startTitle(for: macStartRoute)") &&
        !macFocus.contains("private var macPreflightRows: [MacProtectionPreflightRow]") &&
        !macFocus.contains("private var macProtectionPreflightPanel: some View") &&
        !macFocus.contains("if !isTimerActive {\n                modeSelector") &&
        !macFocus.contains("modeSelector\n                macProtectionPreflightPanel"),
    "Mac Focus start must stay on the live idle instrument and must not remount leftover preflight rows."
)

try require(
    macFocus.contains("MacAppBlocker.shared.hasAccessibilityPermission") &&
        macFocus.contains("MacAppBlocker.shared.requestAccessibilityPermission()") &&
        macFocus.contains("MacAppBlocker.shared.openAccessibilityPreferences()"),
    "Mac app preflight must expose Accessibility readiness and a direct repair action."
)

try require(
    macFocus.contains("networkManager.isEnabled") &&
        macFocus.contains("requestMacWebsiteBlockingSetup") &&
        macFocus.contains("x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension") &&
        macFocus.contains("await networkManager.loadFilterConfiguration()"),
    "Mac website setup must expose Network Filter readiness and a direct System Settings/refresh action.")
)

try require(
    macFocus.contains("activeSessionWebsiteDomains.count") &&
        macFocus.contains("websiteSyncManager.domains.union(activeModeWebsiteDomains)"),
    "Mac start must count the compiled session site list, not only selected-mode domains."
)

try require(
    macFocus.contains("ProtectionTruth.current(") &&
        macFocus.contains("deviceRegistry.devices") &&
        !macFocus.contains("if premiumManager.isPremium && supabaseManager.isAuthenticated {\n            return \"Synced\"\n        }"),
    "Mac start honesty must use ProtectionTruth and paired-device receipts, not leftover unused sync-status helpers.")
)

try require(
    macFocus.contains("private func openProtectionDiagnostics()") &&
        macFocus.contains("ReFocusDeepLinkKey.screen: \"protection-diagnostics\"") &&
        macFocus.contains("openProtectionDiagnostics()") &&
        !macFocus.contains(".disabled(premiumManager.isPremium && supabaseManager.isAuthenticated)"),
    "Mac sync badge and preflight rows must route to Protection diagnostics instead of becoming disabled."
)

try require(
    macFocus.contains("openMacBlockingEditor(tab:") &&
        macFocus.contains("requestMacWebsiteBlockingSetup(") &&
        !macFocus.contains("retryMacWebsitePolicySync()") &&
        !macFocus.contains("Text(firstAction?.title ?? \"All set\")"),
    "Mac start repair belongs on the live start route and blocker editor, not leftover preflight rows."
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
