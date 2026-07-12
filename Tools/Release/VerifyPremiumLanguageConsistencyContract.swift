import Foundation

enum PremiumLanguageConsistencyError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractViolation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractViolation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumLanguageConsistencyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumLanguageConsistencyError.contractViolation(message)
    }
}

func requireAbsent(_ source: String, _ forbidden: [String], _ message: String) throws {
    let hits = forbidden.filter { source.contains($0) }
    try require(hits.isEmpty, "\(message) Found: \(hits.joined(separator: ", "))")
}

let paidSurfaces = [
    "ReFocus/DesignSystem/RichGradients.swift",
    "ReFocus/Features/Timer/ScheduleEditorView.swift",
    "ReFocus/Features/FocusModes/FocusModesView.swift",
    "ReFocus/Features/Timer/FocusSessionView.swift",
    "ReFocus/Features/Settings/SettingsView.swift",
    "ReFocus/Features/HardMode/HardModeSettingsView.swift",
    "ReFocus/Features/RegretPrevention/RegretWindowsSettingsView.swift",
]

for path in paidSurfaces {
    let file = try source(path)
    try requireAbsent(
        file,
        ["Text(\"PRO\")", "\"PRO\"", "PRO badge", "PRO users", "PRO subscription"],
        "\(path) must use yearly-plan language for paid-facing UI and trust copy."
    )
}

let designSystem = try source("ReFocus/DesignSystem/RichGradients.swift")
try require(
    designSystem.contains("struct PremiumBadge: View") &&
        designSystem.contains("Text(\"Plan\")") &&
        designSystem.contains("var showPremiumBadge: Bool = false") &&
        designSystem.contains("PremiumBadge()"),
    "The design system must expose the internal PremiumBadge component with visible Plan copy."
)

let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
try require(
    scheduleEditor.contains("Text(\"Plan\")") &&
        scheduleEditor.contains("Cannot be disabled during scheduled hours"),
    "Schedule editor strict-mode row must label the gated control as Plan."
)

let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
try require(
    focusModes.contains("Text(\"Plan\")") &&
        focusModes.contains("Can't end session early"),
    "Focus mode editor strict-mode row must label the gated control as Plan."
)

let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
try require(
    focusSession.contains("Text(\"Plan\")") &&
        focusSession.contains("Yearly plan members get the emergency exit"),
    "Focus session strict-mode controls must use plan wording and explain the paid emergency-exit boundary."
)

let hardModeManager = try source("ReFocus/Core/Managers/HardModeManager.swift")
try requireAbsent(
    hardModeManager,
    ["PRO subscription", "PRO user", "PRO users", "requires PRO"],
    "HardModeManager comments and user-facing errors must use yearly-plan language."
)
try require(
    hardModeManager.contains("the yearly plan") &&
        hardModeManager.contains("yearly plan"),
    "HardModeManager must describe user-facing subscription requirements as yearly plan."
)

let principles = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    principles.contains("Premium Language Consistency") &&
        principles.contains("Premium is the paid tier label"),
    "PRODUCT_PRINCIPLES.md must record the Premium language rule."
)

try require(
    developmentStatus.contains("Premium Language Consistency") &&
        developmentStatus.contains("VerifyPremiumLanguageConsistencyContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Premium language pass."
)

try require(
    designQA.contains("Premium Language Consistency") &&
        designQA.contains("PremiumBadge"),
    "DESIGN_QA.md must record the Premium badge QA pass."
)

try require(
    mobbinReferences.contains("Premium Language Consistency") &&
        mobbinReferences.contains("paid tier"),
    "MOBBIN_REFERENCES.md must tie the paid-language pass to subscription UI references."
)

print("Premium language consistency verified: paid-facing badges, strict controls, manager copy, and ledgers use Premium instead of PRO.")
