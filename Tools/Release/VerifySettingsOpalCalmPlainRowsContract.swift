import Foundation

enum SettingsOpalCalmPlainRowsContractError: Error, CustomStringConvertible {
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
let settingsScreenshot = "scratch/qa/settings-plain-language-20260626/iphone17-settings-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsOpalCalmPlainRowsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

@discardableResult
func requireFile(_ path: String) throws -> UInt64 {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsOpalCalmPlainRowsContractError.missingFile(path)
    }

    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    return (attributes[.size] as? NSNumber)?.uint64Value ?? 0
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsOpalCalmPlainRowsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nForbidden: \(token)")
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(settings, #"Text("Devices")"#, "Settings device row must name the object instead of a vague Mac/iPhone help drawer.")
try requireContains(settings, #"Text("Saved sites on Mac and iPhone.")"#, "Settings device row must attach the plain saved-site outcome.")
try requireContains(settings, #"Text(syncHealthDetailsExpanded ? "Hide" : "Open")"#, "Settings device row collapsed action must say Open, not Show.")
try requireContains(settings, #"Text(dataPrivacyDetailsExpanded ? "Hide" : "Open")"#, "Privacy details collapsed action must say Open, not a copied/not-copied status.")
try requireContains(settings, #"Text("Export data or reset local picks")"#, "Privacy helper text must not default to a failure-looking status.")
try requireContains(settings, #"Text(dataPrivacyExportCopiedAt == nil ? "Copy" : "Copied")"#, "Privacy export action stays Copy/Copied. Leftover unused dataPrivacyExportCopiedText stays deleted.")
try requireNotContains(settings, "dataPrivacyExportCopiedText", "Leftover unused dataPrivacyExportCopiedText stays deleted.")

for forbidden in [
    #"""
Text("Mac and iPhone")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
"""#,
    #"Text(syncHealthDetailsExpanded ? "Hide" : "Show")"#,
    #"Text(dataPrivacyDetailsExpanded ? "Hide" : dataPrivacyExportCopiedText)"#,
    "Export not copied"
] {
    try requireNotContains(settings, forbidden, "Settings first viewport must not regress to vague row language.")
}

for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Settings Opal Calm Plain Rows", "Ledgers must record this Settings plain-row pass.")
    try requireContains(ledger, "VerifySettingsOpalCalmPlainRowsContract.swift", "Ledgers must name the focused verifier.")
    try requireContains(ledger, "Devices", "Ledgers must record the clearer Devices row.")
    try requireContains(ledger, "Export data", "Ledgers must record the privacy status cleanup.")
    try requireContains(ledger, "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d", "Ledgers must cite Opal Settings reference.")
    try requireContains(ledger, "https://mobbin.com/screens/eb66e14a-164f-403b-8197-0960e9030593", "Ledgers must cite Opal Settings reference.")
    try requireContains(ledger, "https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b", "Ledgers must cite Calm Settings reference.")
    try requireContains(ledger, "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79", "Ledgers must cite Calm Settings reference.")
    try requireContains(ledger, settingsScreenshot, "Ledgers must cite the Settings screenshot proof.")
}

let screenshotSize = try requireFile(settingsScreenshot)
try require(screenshotSize > 400_000, "Settings screenshot proof must be a full iPhone Settings capture. Size: \(screenshotSize)")

print("Settings Opal/Calm plain rows verified: Devices row, privacy details action, and data export copy avoid vague Show/status language.")
