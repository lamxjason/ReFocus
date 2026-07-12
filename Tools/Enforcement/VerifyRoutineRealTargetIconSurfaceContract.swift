import Foundation

enum RoutineRealTargetIconSurfaceContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/routine-real-target-icon-surface-20260620/iphone17-routines-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw RoutineRealTargetIconSurfaceContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RoutineRealTargetIconSurfaceContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw RoutineRealTargetIconSurfaceContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw RoutineRealTargetIconSurfaceContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw RoutineRealTargetIconSurfaceContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let starterKitCard = try section(
        focusModes,
        from: "private func starterKitCard(_ kit: FocusModeStarterKit) -> some View",
        to: "private func starterKitMetadata"
    )
    let focusModeRow = try section(
        focusModes,
        from: "struct FocusModeRow: View",
        to: "private func statusPill"
    )

    try requireFile(screenshotPath)

    try require(
        focusModes.contains("private struct RoutineTargetIconPreview: View") &&
            focusModes.contains("WebsiteFavicon(domain: domain, size: size, style: .standard)") &&
            focusModes.contains("ReFocusScreenTimeTargetIcon(") &&
            focusModes.contains("showsCountBadge: screenTimeTargetCount > 1") &&
            !focusModes.contains("private func screenTimeTokenTile<Content: View>") &&
            focusModes.contains("private var shouldLeadWithStarterRoutines: Bool") &&
            focusModes.contains("modeManager.modes.allSatisfy") &&
            focusModes.contains("modeHasLocalAppTargets"),
        "Routines must have one shared target-preview component, show one native app icon with a count badge, and lead with starter routines when saved routines are empty shells."
    )

    try require(
        starterKitCard.contains("RoutineTargetIconPreview(") &&
            starterKitCard.contains("domains: kit.websiteDomains") &&
            !starterKitCard.contains("Image(systemName: kit.icon)"),
        "Starter routine rows must show real website favicon previews instead of generic kit symbols."
    )

    try require(
        focusModeRow.contains("RoutineTargetIconPreview(") &&
            focusModeRow.contains("domains: mode.websiteDomains") &&
            focusModeRow.contains("appSelection: mode.appSelection") &&
            !focusModeRow.contains("Image(systemName: mode.icon)"),
        "Saved routine rows must use real app/site target previews when blockers exist."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Routine Real Target Icon Surface") &&
                ledger.contains("VerifyRoutineRealTargetIconSurfaceContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e") &&
                ledger.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7"),
            "All ledgers must record the routine real-target icon pass with screenshot evidence and Opal references."
        )
    }

    print("Routine real-target icon surface verified: starter rows lead with real favicons, saved rows use target previews, and evidence is ledgered.")
} catch {
    let message = "Routine real-target icon surface verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
