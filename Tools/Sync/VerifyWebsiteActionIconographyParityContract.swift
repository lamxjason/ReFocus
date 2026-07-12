import Foundation

enum WebsiteActionIconographyParityError: Error, CustomStringConvertible {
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
        throw WebsiteActionIconographyParityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteActionIconographyParityError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

do {
let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(iconography, "enum Website", "ReFocusIconography must expose a Website namespace for cross-platform website-policy actions.")
try requireContains(iconography, "static let policy = \"globe\"", "Website policy icon must use the familiar website symbol.")
try requireContains(iconography, "static let addDomain = \"plus\"", "Add-domain icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let openDomain = \"arrow.up.forward\"", "Open-domain/test icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let refreshPolicy = \"arrow.triangle.2.circlepath\"", "Refresh-policy icon must use the shared plain refresh symbol.")
try requireContains(iconography, "static let syncMatched = \"checkmark.circle\"", "Matched sync receipt icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let syncPending = \"arrow.triangle.2.circlepath\"", "Pending sync receipt icon must use a plain refresh symbol.")
try requireContains(iconography, "static let devicePair = \"macbook.and.iphone\"", "Pair-device icon must use the plain Mac+iPhone cue.")
try requireContains(iconography, "static let proofRun = \"play.circle\"", "Run-proof icon must be an action cue named in ReFocusIconography.Website.")
try requireContains(iconography, "static let diagnostics = \"gearshape\"", "Diagnostics icon must use a plain settings symbol.")
try requireContains(iconography, "static let receiptCopy = \"doc.on.clipboard\"", "Receipt/proof copy icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let receiptShare = \"square.and.arrow.up\"", "Receipt/proof share icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let focusStart = \"timer\"", "Start-focus icon must use the same timer cue as the Focus tab.")
try requireContains(iconography, "static let policyHistory = \"clock.arrow.circlepath\"", "Policy-history icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let restorePolicy = \"arrow.uturn.backward\"", "Restore-policy icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let policyFingerprint = \"doc.text\"", "Policy-fingerprint icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let pairedPolicyMatched = \"checkmark.circle\"", "Matched paired-policy icon must be named in ReFocusIconography.Website.")
try requireContains(iconography, "static let pairedPolicyPending = \"arrow.triangle.2.circlepath\"", "Pending paired-policy icon must use a plain refresh symbol.")
try requireContains(iconography, "static let removeDomain = \"minus.circle\"", "Remove-domain icon must be named in ReFocusIconography.Website.")

for (name, text) in [
    ("iOS Websites", iosWebsites),
    ("macOS Websites", macWebsites)
] {
    try requireContains(text, "ReFocusIconography.Website.policy", "\(name) must use the shared website policy icon.")
    try requireContains(text, "ReFocusIconography.Website.openDomain", "\(name) must use the shared open-domain/test icon.")
    try requireContains(text, "ReFocusIconography.Website.refreshPolicy", "\(name) must use the shared refresh-policy icon.")
    try requireContains(text, "ReFocusIconography.Website.syncMatched", "\(name) must use the shared matched-sync icon.")
    try requireContains(text, "ReFocusIconography.Website.syncPending", "\(name) must use the shared pending-sync icon.")
    try requireContains(text, "ReFocusIconography.Website.devicePair", "\(name) must use the shared pair-device icon.")
    try requireContains(text, "ReFocusIconography.Website.proofRun", "\(name) must use the shared proof-run icon.")
    try requireContains(text, "ReFocusIconography.Website.diagnostics", "\(name) must use the shared diagnostics icon.")
    try requireContains(text, "ReFocusIconography.Website.receiptCopy", "\(name) must use the shared copy icon.")
    try requireContains(text, "ReFocusIconography.Website.receiptShare", "\(name) must use the shared share icon.")
    try requireContains(text, "ReFocusIconography.Website.focusStart", "\(name) must use the shared start-focus icon.")
    try requireContains(text, "ReFocusIconography.Website.policyHistory", "\(name) must use the shared policy-history icon.")
    try requireContains(text, "ReFocusIconography.Website.restorePolicy", "\(name) must use the shared restore-policy icon.")
    try require(
        !text.contains("icon: ReFocusIconography.Website.policyFingerprint"),
        "\(name) must not show the policy-fingerprint icon in visible website UI; fingerprints belong in copied/shared support reports."
    )
    try requireContains(text, "ReFocusIconography.Website.pairedPolicyMatched", "\(name) must use the shared paired-policy match icon.")
    try requireContains(text, "ReFocusIconography.Website.removeDomain", "\(name) must use the shared remove-domain icon.")

    try require(
            !text.contains("globe.badge.chevron.backward") &&
            !text.contains("iphone.and.arrow.forward") &&
            !text.contains("rectangle.connected.to.line.below") &&
            !text.contains("rectangle.2.swap") &&
            !text.contains("wrench.and.screwdriver") &&
            !text.contains("icloud.and.arrow.up"),
        "\(name) must not regress to awkward old linked-device or chevron-saved-list symbols."
    )

    try require(
        !text.contains("systemImage: \"") &&
            !text.contains("Image(systemName: \"") &&
            !text.contains("icon: \""),
        "\(name) must not use raw quoted SF Symbols for website UI actions; route them through ReFocusIconography.Website."
    )
}

try require(
    iosWebsites.contains("Text(\"Add\")") &&
        macWebsites.contains("Text(\"Add\")") &&
        !iosWebsites.contains("Label(\"Add Custom Domain\", systemImage: \"plus\")") &&
        !macWebsites.contains("Label(\"Add Custom Domain\", systemImage: \"plus\")"),
    "Website add actions must stay text-first and must not regress to generic plus-labeled custom-domain buttons."
)

try require(
    !iosWebsites.contains("Label(\"Run Test Focus\", systemImage: \"waveform.path.ecg.rectangle\")") &&
        !macWebsites.contains("Label(\"Run Test Focus\", systemImage: \"waveform.path.ecg.rectangle\")"),
    "Run Test Focus must use the named Website proof-run icon instead of a raw literal."
)

try require(
    !iosWebsites.contains("Label(\"Diagnostics\", systemImage: \"stethoscope\")") &&
        !macWebsites.contains("Label(\"Diagnostics\", systemImage: \"stethoscope\")"),
    "Diagnostics must use the named Website diagnostics icon instead of a raw literal."
)

try requireContains(developmentStatus, "Website Action Iconography Parity", "DEVELOPMENT_STATUS.md must record website action iconography parity.")
try requireContains(developmentStatus, "VerifyWebsiteActionIconographyParityContract.swift", "DEVELOPMENT_STATUS.md must mention the website action iconography verifier.")
try requireContains(designQA, "Website Action Iconography Parity", "DESIGN_QA.md must record website action iconography parity.")
try requireContains(designQA, "VerifyWebsiteActionIconographyParityContract.swift", "DESIGN_QA.md must mention the website action iconography verifier.")
try requireContains(mobbinReferences, "Website Action Iconography Parity", "MOBBIN_REFERENCES.md must record website action Mobbin references.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd", "Mobbin references must cite the Opal blocklist/action reference.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/ebdde736-974d-4160-8da5-1bfa15a4a7a8", "Mobbin references must cite the sync/status action reference.")
try requireContains(physicalQA, "Website action iconography parity", "PHYSICAL_DEVICE_QA.md must record source/design scope for website action iconography parity.")
try requireContains(physicalQA, "VerifyWebsiteActionIconographyParityContract.swift", "PHYSICAL_DEVICE_QA.md must mention the website action iconography verifier.")

print("Website action iconography parity verified: iOS and macOS website policy actions share the same named icon vocabulary and Mobbin-ledgered proof boundary.")
} catch {
    let message = "Website action iconography parity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
