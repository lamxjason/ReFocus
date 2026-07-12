import Foundation

enum ActivityProofIconographyContractError: Error, CustomStringConvertible {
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
        throw ActivityProofIconographyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityProofIconographyContractError.violation(message)
    }
}

let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

guard let reportStart = statsView.range(of: "private var weeklyProtectionReport: some View"),
      let sourceStart = statsView.range(of: "private var activitySyncReceiptSourceRow: some View") else {
    throw ActivityProofIconographyContractError.violation("StatsView must keep weeklyProtectionReport and activitySyncReceiptSourceRow.")
}

let reportSource = String(statsView[reportStart.lowerBound..<sourceStart.lowerBound])

guard let primaryActionStart = statsView.range(of: "private func activityNextBestActionPrimaryButton"),
      let nextActionStart = statsView.range(of: "private func activityNextBestActionButton", range: primaryActionStart.upperBound..<statsView.endIndex) else {
    throw ActivityProofIconographyContractError.violation("StatsView must keep inspectable empty and receipt action helpers.")
}

let primaryActionSource = String(statsView[primaryActionStart.lowerBound..<nextActionStart.lowerBound])

try require(
    statsView.contains("private struct ActivityProofMark: View") &&
        statsView.contains("enum Kind") &&
        statsView.contains("case protectedTime") &&
        statsView.contains("case targetsChecked") &&
        statsView.contains("case completed") &&
        statsView.contains("case strictWins") &&
        statsView.contains("case weeklyReceipt") &&
        statsView.contains("case allDevices") &&
        statsView.contains("case localDevice") &&
        statsView.contains("case repair"),
    "Activity must define a custom proof mark vocabulary for weekly progress."
)

try require(
    designSystem.contains("static let background = Color(hex: \"F6F7FB\")") &&
        designSystem.contains("static let backgroundElevated = Color(hex: \"FFFFFF\")") &&
        designSystem.contains("static let brand = Color(hex: \"101114\")") &&
        designSystem.contains("static let accent = Color(hex: \"101114\")") &&
        designSystem.contains("static let info = Color(hex: \"626874\")") &&
        designSystem.contains("static let pearSignal = brand") &&
        designSystem.contains("static let tideSignal = info") &&
        designSystem.contains("static let sunSignal") &&
        designSystem.contains("static let roseSignal") &&
        designSystem.contains("static let inkLine") &&
        designSystem.contains("Paper, ink actions, and quiet steel attention states. Red is reserved for destructive moments.") &&
        designSystem.contains("Backgrounds - neutral paper, deliberately not green, olive, cream, or slate.") &&
        designSystem.contains("ink is action/selection, steel is reserved for sync/proof"),
    "DesignSystem must keep the paper, ink-action, and steel-proof ReFocus palette instead of generic status-color chrome."
)

try require(
    reportSource.contains("protectionProofMetric(\n                    kind: .protectedTime") &&
        reportSource.contains("protectionProofMetric(\n                    kind: .targetsChecked") &&
        reportSource.contains("protectionProofMetric(\n                    kind: .completed") &&
        reportSource.contains("protectionProofMetric(\n                    kind: .strictWins"),
    "Activity weekly proof metrics must use semantic proof-mark kinds."
)

try require(
    !reportSource.contains("clock.badge.checkmark") &&
        !reportSource.contains("shield.lefthalf.filled\",\n                    label: \"Targets checked\"") &&
        !reportSource.contains("checkmark.seal.fill") &&
        !reportSource.contains("lock.shield.fill") &&
        !reportSource.contains("Image(systemName: hasSyncedSessions"),
    "Activity weekly first viewport must not regress to generic SF Symbol proof metrics."
)

try require(
    statsView.contains("private func protectionProofMetric(kind: ActivityProofMark.Kind, label: String, value: String) -> some View") &&
        statsView.contains("ActivityProofMark(kind: kind, size: 28)") &&
        statsView.contains("ReFocusTargetMark(kind: .blocklist") &&
        statsView.contains("ActivityProofMark(kind: weeklyProtectionHeaderProofKind, size: 42)") &&
        statsView.contains("ActivityProofMark(kind: activitySourceProofKind, size: 28)") &&
        statsView.contains("ActivityProofMark(kind: proofKind(for: action), size: 28)") &&
        statsView.contains("private func proofKind(for action: ActivityNextBestAction) -> ActivityProofMark.Kind"),
    "Activity receipt view must render custom proof marks for metrics, header, source, and receipt next action."
)

try require(
    !statsView.contains("Image(systemName: progressSourceIcon)") &&
        !statsView.contains("private var progressSourceIcon"),
    "Activity receipt proof must not keep generic progress-source icon paths."
)

try require(
    primaryActionSource.contains("Image(systemName: action.icon)") &&
        primaryActionSource.contains("Text(action.title)") &&
        !primaryActionSource.contains("ActivityProofMark(") &&
        !primaryActionSource.contains("Text(action.detail)"),
    "Activity empty-state action may use the simple action icon, but it must not reintroduce a bordered proof mark or duplicate helper text."
)

try require(
        !brandIcon.contains("private func signalDash") &&
        !brandIcon.contains("signalDash(") &&
        brandIcon.contains(".symbolRenderingMode(.monochrome)") &&
        brandIcon.contains("weight: .medium") &&
        brandIcon.contains("return \"square.grid.2x2\"") &&
        brandIcon.contains("return \"globe\"") &&
        brandIcon.contains("return \"shield\"") &&
        brandIcon.contains("private var blocklistGlyph") &&
        brandIcon.contains("private var websitesGlyph") &&
        brandIcon.contains("private var appsGlyph"),
    "Shared ReFocus target marks must stay in the coherent app-grid/website/shield system family instead of awkward old ornaments."
)

try require(
        mobbinReferences.contains("Activity Proof Iconography") &&
        mobbinReferences.contains("Activity Target Mark Signal Refresh") &&
        mobbinReferences.contains("Activity Target Mark Restraint Pass") &&
        mobbinReferences.contains("Opal Calm Brand Palette Reset") &&
        mobbinReferences.contains("Opal Calm Object Icon Overflow") &&
        mobbinReferences.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
        mobbinReferences.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
        mobbinReferences.contains("https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b") &&
        mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
    "MOBBIN_REFERENCES.md must keep current Activity/icon proof aligned to Opal and Calm references."
)

try require(
    designQA.contains("Activity Proof Iconography") &&
        designQA.contains("Activity Target Mark Signal Refresh") &&
        designQA.contains("Activity Target Mark Restraint Pass") &&
        designQA.contains("/tmp/refocus-activity-proof-iconography.png") &&
        designQA.contains("VerifyActivityProofIconographyContract.swift"),
    "DESIGN_QA.md must document Activity proof iconography and screenshot evidence."
)

try require(
    developmentStatus.contains("Activity Proof Iconography") &&
        developmentStatus.contains("Activity Target Mark Signal Refresh") &&
        developmentStatus.contains("Activity Target Mark Restraint Pass") &&
        developmentStatus.contains("VerifyActivityProofIconographyContract.swift") &&
        developmentStatus.contains("Opal Calm Object Icon Overflow"),
    "DEVELOPMENT_STATUS.md must list the Activity proof iconography guard."
)

print("Activity Proof Iconography verified: weekly Activity proof metrics use custom ReFocus marks backed by fresh Mobbin references.")
