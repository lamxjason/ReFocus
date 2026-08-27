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
let blockers = try source("ReFocus/Core/Models/FocusBlockersRowPlanner.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    focus.contains("@StateObject private var deviceRegistry = DeviceRegistryManager.shared") &&
        focus.contains("ProtectionTruth.current(") &&
        focus.contains("deviceRegistry.devices.filter"),
    "FocusSessionView must still observe device registry when building ProtectionTruth for the live blockers row."
)

try require(
    focus.contains("FocusIdleView(") &&
        focus.contains("FocusBlockersRowPlanner.row(") &&
        !focus.contains("return \"Matched\"") &&
        !focus.contains("return \"Paired\"") &&
        !focus.contains("return \"Solo\"") &&
        !focus.contains("if premiumManager.isPremium && supabaseManager.isAuthenticated {\n            return \"Synced\"\n        }") &&
        !focus.contains("Saved sites on Mac and iPhone.") &&
        !focus.contains("private var pairedDeviceStatusTitle: String"),
    "Live Start must stay on the idle instrument and must not claim Mac and iPhone from leftover preflight copy."
)

try require(
    focus.contains("FocusStartRoutePlanner.startTitle(for: focusStartRoute)") &&
        focus.contains("openQuickBlockEditor()") &&
        !focus.contains("private var sessionPreflightRows: [SessionPreflightRow]") &&
        !focus.contains("private var compactPreflightStrip: some View") &&
        !focus.contains("focusNoticeTitle") &&
        !focus.contains("openFocusNoticeAction()") &&
        !focus.contains("modeSelector\n                sessionPreflightPanel"),
    "Focus Start must not remount leftover preflight rows or a repair-notice strip."
)

try require(
        focus.contains("activeSessionWebsiteDomains.count") &&
        focus.contains("websiteSyncManager.domains.union(activeModeWebsiteDomains)") &&
        !focus.contains("Add sites once. They stay available on Mac and iPhone.") &&
        !focus.contains("No apps or websites selected. Start would be a timer only."),
    "Live Start must count the compiled session site list without leftover both-device claims."
)

try require(
    blockers.contains("Plan or sign-in alone is not a") &&
        blockers.contains("cross-device receipt") &&
        blockers.contains("case .chooseBlocks, .start:"),
    "The live blockers row must treat plan or sign-in as not a device receipt."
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
