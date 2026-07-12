import Foundation

enum FocusScheduleSelectorTargetIconsContractError: Error, CustomStringConvertible {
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
        throw FocusScheduleSelectorTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusScheduleSelectorTargetIconsContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw FocusScheduleSelectorTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusScheduleSelectorTargetIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let selectorSource = try section(
        focus,
        from: "private var scheduleSelector: some View",
        to: "private var selectedScheduleDetail: String"
    )
    let targetPreviewSource = try section(
        focus,
        from: "private func focusTargetIdentityPreview(iconSize: CGFloat, maxVisible: Int) -> some View",
        to: "#if os(iOS)\n    private var activeLocalTargetTokenCount"
    )

    try requireContains(selectorSource, "scheduleSelectorLeadingIcon", "Schedule selector must delegate its leading art to a target-aware helper.")
    try requireContains(selectorSource, "private var scheduleSelectorLeadingIcon: some View", "Schedule selector must keep a dedicated leading-icon helper.")
    try requireContains(selectorSource, "if selectedScheduleHasTargets", "Schedule selector must prefer real blocker identity when targets exist.")
    try requireContains(selectorSource, "focusTargetIdentityPreview(iconSize: 24, maxVisible: 3)", "Schedule selector must use the shared clean target preview.")
    try requireContains(selectorSource, "ReFocusTabMark(kind: .focus, isSelected: true, size: 32)", "Schedule selector must keep a generic fallback for empty schedules.")
    try requireContains(selectorSource, "private var selectedScheduleHasTargets: Bool", "Schedule selector must have an explicit target-presence gate.")
    try requireContains(selectorSource, "schedule.appSelection", "iOS schedule target gate must inspect the schedule's Screen Time selection.")
    try requireContains(selectorSource, "schedule.websiteDomains", "Schedule target gate must inspect saved website domains.")
    try requireContains(selectorSource, "MacAppBlocker.shared.blockedApps", "macOS schedule target gate must include local Mac app picks.")

    try requireContains(targetPreviewSource, "ReFocusScreenTimeTargetIcon(", "Shared target preview must render native Screen Time object icons.")
    try requireContains(targetPreviewSource, "WebsiteFavicon(domain: domain, size: iconSize, style: .bare)", "Shared target preview must render saved sites as clean bare favicons.")
    try requireContains(targetPreviewSource, "focusPreviewOverflowBadge(", "Shared target preview must cap visible icons and show a quiet overflow badge.")
    try requireContains(targetPreviewSource, "ReFocusTargetSummaryMark(", "Shared target preview must keep the calm count mark as the empty fallback.")
    try require(!targetPreviewSource.contains("ScreenTimeTargetIconStack("), "Shared target preview must not restore repeated Screen Time icon stacks.")
    try require(!targetPreviewSource.contains("WebsiteFaviconStack("), "Shared target preview must not restore repeated website favicon stacks.")
    try require(!targetPreviewSource.contains("MacAppIconStack("), "Shared target preview must not restore repeated Mac app icon stacks.")

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Focus Schedule Selector Target Icons", "Ledgers must record the focus schedule selector target-icon pass.")
        try requireContains(ledger, "VerifyFocusScheduleSelectorTargetIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/7dc95465-556d-40e0-95e3-4bb3fa98ce0d", "Ledgers must cite the inspected Opal work-hours schedule reference.")
        try requireContains(ledger, "https://mobbin.com/screens/7bb03847-6fae-4393-bedb-bf4bae02d640", "Ledgers must cite the inspected Opal schedule edit reference.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep the proof boundary explicit.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must not imply live sync proof from schedule icon polish.")

    print("Focus schedule selector target icons verified: active schedule selection uses clean real blocker identity and keeps generic schedule art as empty fallback.")
} catch {
    let message = "Focus schedule selector target-icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
