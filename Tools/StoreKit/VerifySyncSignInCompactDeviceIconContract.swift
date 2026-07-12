import Foundation

enum SyncSignInCompactDeviceIconContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SyncSignInCompactDeviceIconContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInCompactDeviceIconContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(brandIcon, "case iphone", "Shared row marks must expose a literal iPhone symbol for compact device rows.")
    try requireContains(brandIcon, "case mac", "Shared row marks must expose a literal Mac symbol for compact device rows.")
    try requireContains(brandIcon, "return \"iphone\"", "The compact iPhone row mark must use the native iPhone SF Symbol.")
    try requireContains(brandIcon, "return \"laptopcomputer\"", "The compact Mac row mark must use the native laptop SF Symbol.")

    try requireContains(syncSignIn, "private var currentDeviceMarkKind: ReFocusLinkMark.Kind", "Sync Sign-In must compute the current-device row mark.")
    try requireContains(syncSignIn, "private var otherDeviceMarkKind: ReFocusLinkMark.Kind", "Sync Sign-In must compute the other-device row mark.")
    try requireContains(syncSignIn, "kind: currentDeviceMarkKind", "The current-device snapshot row must use the literal current-device mark.")
    try requireContains(syncSignIn, "kind: otherDeviceMarkKind", "The other-device snapshot row must use the literal other-device mark.")
    try requireContains(syncSignIn, "if syncSetupNeedsFinish { return currentDeviceMarkKind }", "The primary recovery card must use the literal current-device mark.")
    try requireContains(syncSignIn, "if !deviceRegistry.hasRecentlySeenOtherDevice { return otherDeviceMarkKind }", "The open-other-device step must use the literal other-device mark.")
    try require(
        !syncSignIn.contains("ReFocusLinkMark(size: 30, tone: .idle, kind: .devices)"),
        "Compact Sync Sign-In rows must not use the compressed Mac+iPhone pair glyph."
    )

    for path in [
        "scratch/qa/icon-simplification-20260620/iphone17-sync-signin-before.png",
        "scratch/qa/icon-simplification-20260620/iphone17-sync-signin-after.png",
        "scratch/qa/icon-simplification-20260620/iphone17-connected-devices-before.png",
        "scratch/qa/icon-simplification-20260620/iphone17-connected-devices-after.png"
    ] {
        let absolutePath = root.appendingPathComponent(path).path
        try require(FileManager.default.fileExists(atPath: absolutePath), "Missing compact icon screenshot evidence: \(path).")
        try require(
            developmentStatus.contains(absolutePath) &&
                designQA.contains(absolutePath) &&
                physicalQA.contains(absolutePath),
            "Compact icon screenshot evidence must be ledgered: \(absolutePath)."
        )
    }

    try requireContains(developmentStatus, "Compact Device Icon Simplification", "DEVELOPMENT_STATUS.md must record the compact device icon pass.")
    try requireContains(designQA, "Compact Device Icon Simplification", "DESIGN_QA.md must record the compact device icon pass.")
    try requireContains(mobbinReferences, "Compact Device Icon Simplification", "MOBBIN_REFERENCES.md must record the compact device icon Mobbin references.")
    try requireContains(physicalQA, "Compact Device Icon Simplification", "PHYSICAL_DEVICE_QA.md must record that this is source/design proof only.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Mobbin references must cite Calm settings row treatment.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d", "Mobbin references must cite the fresh Opal settings/icon reference.")
    try requireContains(physicalQA, "does **not** prove", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")

    print("Sync Sign-In compact device icons verified: row marks use literal iPhone/Mac symbols, the compressed pair glyph stays out of compact recovery UI, Mobbin evidence is ledgered, and physical proof remains gated.")
} catch {
    let message = "Sync Sign-In compact device icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
