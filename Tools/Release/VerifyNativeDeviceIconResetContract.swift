import Foundation

enum NativeDeviceIconResetError: Error, CustomStringConvertible {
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
        throw NativeDeviceIconResetError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NativeDeviceIconResetError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw NativeDeviceIconResetError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw NativeDeviceIconResetError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let stats = try source("ReFocus/Features/Stats/StatsView.swift")
let sessionReview = try source("ReFocus/Features/Timer/SessionReviewView.swift")
let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let connectedSummary = try section(settings, from: "private func connectedDevicesSummaryMark", to: "    private var connectedDevicesPrimaryActions")

try requireContains(iconography, "static let websitePolicy = \"globe\"", "Website setup must use the familiar website cue.")
try requireContains(iconography, "static let policy = \"globe\"", "Website rows must use the familiar website cue.")
try requireContains(iconography, "static let devicePair = \"macbook.and.iphone\"", "Paid Mac/iPhone setup must use the native Mac+iPhone cue.")
try requireContains(iconography, "static let macPolicy = \"laptopcomputer\"", "Mac website policy proof must use a laptop cue.")
try requireContains(iconography, "static let iosPolicy = \"iphone\"", "iOS website policy proof must use an iPhone cue.")
try requireContains(iconography, "static let macPolicy = \"laptopcomputer\"", "Mac device icon must use a laptop cue.")
try requireContains(iconography, "static let iosPolicy = \"iphone\"", "iOS device icon must use an iPhone cue.")
try require(!iconography.contains("static let macDevice = \"laptopcomputer\""), "Leftover unused Premium macDevice token stays deleted.")
try require(!iconography.contains("static let iosDevice = \"iphone\""), "Leftover unused Premium iosDevice token stays deleted.")

try requireContains(brandIcon, "return \"globe\"", "Shared website-list and website target marks must use the coherent website mark, not the old fussy drawn list badge.")
try requireContains(brandIcon, "return \"square.grid.2x2\"", "App target marks must use the coherent app-grid mark.")
try require(!brandIcon.contains("case .websites:\n            ReFocusBlockedListGlyph"), "Small website target marks must not use the fussy custom blocked-list glyph.")
try require(!brandIcon.contains("ReFocusBlockedListGlyph(size: size * 0.70"), "Shared link marks must not use the fussy custom blocked-list glyph.")

try requireContains(connectedSummary, "if connectedDevicesSavedSiteDomains.isEmpty", "Connected Devices summary must separate empty setup from saved-site identity.")
try requireContains(connectedSummary, "ReFocusLinkMark(size: size, tone: connectedDevicesLinkTone, kind: .websiteList)", "Connected Devices empty summary must use the shared website-list mark.")
try requireContains(connectedSummary, "private var connectedDevicesShouldShowSummaryMark: Bool {\n        false\n    }", "Connected Devices summary must stay text-led so saved-site identity appears once in the Sites row.")
try requireContains(settings, "savedWebsiteDomains: connectedDevicesSavedSiteDomains", "Connected Devices Sites row must carry saved-site identity.")
try requireContains(settings, "return \"laptopcomputer\"", "Connected Devices Mac rows must use a laptop icon.")
try requireContains(settings, "return \"iphone\"", "Connected Devices iPhone rows must use an iPhone icon.")
try requireContains(settings, "ReFocusTargetMark(kind: .websites, size: 30", "Connected Devices website row must use the shared blocked-list mark.")
try requireContains(focusSession, "icon: ReFocusIconography.Website.policy", "Focus session shared-site footnotes must use the website icon.")
try requireContains(macApps, "Apps are picked on Mac. Sites can appear on Mac and iPhone.", "macOS Apps must explain local apps and shared sites in one header sentence.")
try require(!macApps.contains("private var macAppsScopeStrip: some View"), "macOS Apps must not restore the duplicate local-app/site scope strip.")
try require(!macApps.contains("private func macAppScopePill"), "macOS Apps must not restore explanatory scope pills above the app list.")

let auditedSource = [iconography, brandIcon, settings, focusSession, stats, sessionReview, macApps].joined(separator: "\n")
for bannedToken in ["desktopcomputer", "laptopcomputer.and.iphone"] {
    try require(!auditedSource.contains(bannedToken), "Audited app source must not contain awkward icon token \(bannedToken).")
}

let screenshotPaths = [
    "scratch/qa/native-device-icon-reset-20260617/ios-apps.png",
    "scratch/qa/native-device-icon-reset-20260617/ios-connected-devices.png",
    "scratch/qa/native-device-icon-reset-20260617/mac-apps.png",
    "scratch/qa/native-device-icon-reset-20260617/mac-connected-devices.png"
]

for path in screenshotPaths {
    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path),
        "Missing native device icon screenshot evidence: \(path)."
    )
    let absolutePath = root.appendingPathComponent(path).path
    try require(
        developmentStatus.contains(absolutePath) &&
            designQA.contains(absolutePath) &&
            physicalQA.contains(absolutePath),
        "Native device icon screenshot evidence must be ledgered: \(absolutePath)."
    )
}

try requireContains(developmentStatus, "Native Device Icon Reset", "DEVELOPMENT_STATUS.md must record the native device icon reset.")
try requireContains(developmentStatus, "VerifyNativeDeviceIconResetContract.swift", "DEVELOPMENT_STATUS.md must mention this verifier.")
try requireContains(designQA, "Native Device Icon Reset", "DESIGN_QA.md must record the native device icon reset.")
try requireContains(designQA, "VerifyNativeDeviceIconResetContract.swift", "DESIGN_QA.md must mention this verifier.")
try requireContains(mobbinReferences, "Native Device Icon Reset", "MOBBIN_REFERENCES.md must record the native device icon reset.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8", "Mobbin references must cite the Opal focus blocking home reference.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7", "Mobbin references must cite the Opal object-row reference.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Mobbin references must cite the Calm settings-row reference.")
try requireContains(physicalQA, "Native Device Icon Reset", "PHYSICAL_DEVICE_QA.md must record that this is not physical runtime proof.")
try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")

print("Native device icon reset verified: app targets use the native app cue, device rows stay literal, websites use a familiar website mark, Connected Devices keeps saved-site identity in the Sites row, Opal/Calm references are ledgered, and physical proof remains gated.")
