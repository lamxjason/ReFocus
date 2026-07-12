import Foundation

enum SelectedBlockersDeselectClarityContractError: Error, CustomStringConvertible {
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
        throw SelectedBlockersDeselectClarityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SelectedBlockersDeselectClarityContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

let rail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    rail,
    #"Text("Selected blockers")"#,
    "Selected Screen Time targets must be named as blockers, not only apps, because categories and web domains can be selected too."
)

try requireNotContains(
    rail,
    #"Text("Selected apps")"#,
    "Selected target header must not say Selected apps when categories and sites can be present."
)

try requireContains(
    rail,
    #"Text("Clear all")"#,
    "The bulk deselect action must be explicit."
)

try requireContains(
    iconography,
    #"static let removeTarget = "minus.circle.fill""#,
    "Selected target rows must use a familiar minus-in-circle deselect icon."
)

try requireContains(
    rail,
    #".accessibilityLabel("Deselect")"#,
    "Each selected target remove button must expose the direct Deselect action."
)

try requireContains(
    rail,
    #".accessibilityHint("Removes this blocker from the local Screen Time selection.")"#,
    "Deselect hint must explain that the target leaves the local Screen Time selection."
)

for forbidden in [
    #".accessibilityLabel("Remove")"#,
    #"Image(systemName: "xmark")"#,
    #"Image(systemName: "xmark.circle.fill")"#
] {
    try requireNotContains(rail, forbidden, "Selected blocker rows must not use vague remove/xmark language.")
}

let ledgerNeedles = [
    "Selected Blockers Deselect Clarity",
    "VerifySelectedBlockersDeselectClarityContract.swift",
    "Selected blockers",
    "Clear all",
    "Deselect",
    "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
    "https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf",
    "https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b",
    "This pass does **not** prove"
]

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    for needle in ledgerNeedles {
        try requireContains(ledger, needle, "Ledgers must record the selected-blocker deselect clarity pass.")
    }
}

print("Selected blockers deselect clarity verified: selected targets are named as blockers, clear-all is explicit, and each row exposes a direct Deselect action.")
