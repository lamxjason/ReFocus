import Foundation

enum SettingsFriendlyDetailsContractError: Error, CustomStringConvertible {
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
        throw SettingsFriendlyDetailsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsFriendlyDetailsContractError.violation(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw SettingsFriendlyDetailsContractError.violation("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw SettingsFriendlyDetailsContractError.violation("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let protectionDiagnostics = try section(settings, from: "private var protectionDiagnosticsSheet: some View", to: "private var diagnosticsHero: some View")
let diagnosticsRecoverySteps = try section(settings, from: "private var diagnosticsRecoverySteps: [DiagnosticsRecoveryStep]", to: "private var diagnosticsShouldShowSavedSitesStep: Bool")
let diagnosticsSavedSitesRecovery = try section(settings, from: "private var diagnosticsSavedSitesRecoveryStep: DiagnosticsRecoveryStep", to: "private func runDiagnosticsRecoveryAction")
let runtimeChecklist = try section(settings, from: "private var runtimeProofChecklistPanel: some View", to: "private var runtimeProofAttemptReceipt: some View")
let premiumSetup = try section(settings, from: "private var premiumProtectionSetupPanel: some View", to: "private func premiumProtectionMetricChip")
let connectedDeviceDetails = try section(settings, from: "private var connectedDevicesLinkedRows: some View", to: "private var connectedDevicesCurrentDeviceIcon")

let bannedCustomerStrings = [
    "Apple sync account",
    "Website policy proof",
    "Copy Setup Proof",
    "Share Setup Proof",
    "SETUP PROOF",
    "LAUNCH READINESS",
    "Current setup",
    "Reconcile Policy",
    "Supabase-backed",
    "account graph",
    "account registry",
    "Realtime sync or paired-device policy proof",
    "support-ready policy proof",
    "Mac realtime sync",
    "Paid account"
]

for token in bannedCustomerStrings {
    try require(!settings.contains(token), "Settings customer UI must not expose old technical wording: \(token)")
}

try require(
    diagnosticsRecoverySteps.contains("title: \"Mac and iPhone\"") &&
        diagnosticsRecoverySteps.contains("detail: \"Saved sites on Mac and iPhone.\"") &&
        !protectionDiagnostics.contains("title: \"Website policy\"") &&
        !diagnosticsRecoverySteps.contains("title: \"Website policy\"") &&
        !diagnosticsSavedSitesRecovery.contains("title: \"Website policy\"") &&
        diagnosticsSavedSitesRecovery.contains("title: \"Saving sites\"") &&
        diagnosticsSavedSitesRecovery.contains("title: connectedDevicesUpdateOtherDeviceTitle") &&
        diagnosticsSavedSitesRecovery.contains("buttonTitle: \"Update\"") &&
        !diagnosticsSavedSitesRecovery.contains("buttonTitle: \"Match\"") &&
        settings.contains("return syncCoordinator.syncStatus == .error ? \"Retry\" : \"Save now\"") &&
        !settings.contains("return syncCoordinator.syncStatus == .error ? \"Try Again\" : \"Save Now\""),
    "Protection diagnostics must use saved-site and save-action language instead of website-policy/reconcile wording."
)

try require(
    runtimeChecklist.contains("title: \"Plan\"") &&
        runtimeChecklist.contains("title: \"Saved sites\"") &&
        runtimeChecklist.contains("Start Focus and try a saved site or selected app.") &&
        runtimeChecklist.contains("Text(\"Test once\")") &&
        runtimeChecklist.contains("Run a one-minute Focus on each device.") &&
        !runtimeChecklist.contains("Paid account") &&
        !runtimeChecklist.contains("Website policy") &&
        !runtimeChecklist.contains("Mac realtime sync"),
    "Runtime proof checklist must read as a simple blocking test, with technical proof language kept out of the visible panel."
)

try require(
        premiumSetup.contains("title: \"Apple account\"") &&
        premiumSetup.contains("title: \"Saved sites\"") &&
        !premiumSetup.contains("title: \"Saved sites match\"") &&
        premiumSetup.contains("title: \"Sites\"") &&
        premiumSetup.contains("status: deviceRegistry.currentDeviceIsRegistered ? \"On\" : \"Save\"") &&
        premiumSetup.contains("Sign in with Apple before Mac and iPhone can share saved sites.") &&
        !premiumSetup.contains("Apple sync account") &&
        !premiumSetup.contains("title: \"Policy\"") &&
        !premiumSetup.contains("website policy proof"),
    "Premium setup details must say Apple account, set-up device, and saved sites, not policy/proof infrastructure."
)

try require(
    connectedDeviceDetails.contains("connectedDevicesCurrentDeviceRow") &&
        connectedDeviceDetails.contains("connectedDevicesOtherDeviceRow") &&
        connectedDeviceDetails.contains("connectedDevicesWebsiteRow") &&
        connectedDeviceDetails.contains("Text(\"Details\")") &&
        connectedDeviceDetails.contains("Text(connectedDeviceDetailsExpanded ? \"Hide\" : \"Mac and iPhone\")") &&
        connectedDeviceDetails.contains("title: \"Sites\"") &&
        connectedDeviceDetails.contains("detail: connectedDevicesWebsiteFriendlyDetail") &&
        connectedDeviceDetails.contains("status: connectedDevicesWebsiteFriendlyStatus") &&
        connectedDeviceDetails.contains("connectedDeviceSupportActionLabel(\"Check blocking\"") &&
        connectedDeviceDetails.contains("Copy summary") &&
        connectedDeviceDetails.contains("Share summary") &&
        settings.contains("if connectedDevicesHasExpectedOtherPolicyMismatch {") &&
        settings.contains("return connectedDevicesKeepCurrentListDetail") &&
        settings.contains("if hasPolicySyncFailure || syncCoordinator.syncStatus == .error {") &&
        settings.contains("return connectedDevicesUpdateOtherDeviceDetail") &&
        settings.contains("if websiteSyncManager.blockedWebsites.isEmpty {") &&
        settings.contains("return \"Add sites once.\"") &&
        settings.contains("return \"Save sites\"") &&
        !connectedDeviceDetails.contains("SETUP PROOF") &&
        !connectedDeviceDetails.contains("? \"Registered\"") &&
        !connectedDeviceDetails.contains("? \"Matched\"") &&
        !connectedDeviceDetails.contains("title: \"Blocking test\"") &&
        !connectedDeviceDetails.contains("status: \"Test needed\"") &&
        !connectedDeviceDetails.contains("Not proven"),
    "Connected-device details must use normal linked-device wording and keep copy/share summaries friendly."
)

try require(
    settings.contains("\"Saved-sites fingerprint: \\(currentWebsitePolicyFingerprintSummary)\"") &&
        settings.contains("Privacy: this report uses device status, counts, and fingerprint prefixes. It does not include raw website domains or local app selections.") &&
        settings.contains("\"Saved-sites fingerprint: \\(syncHealthWebsitePolicyFingerprintLine)\""),
    "Privacy-safe fingerprint exports must remain in support reports even though visible UI uses saved-site language."
)

try require(
    mobbinReferences.contains("Settings Ready Update Details Copy") &&
        mobbinReferences.contains("https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471") &&
        mobbinReferences.contains("https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc") &&
        mobbinReferences.contains("https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33") &&
        mobbinReferences.contains("https://mobbin.com/screens/f75163d0-1025-4cf4-ab70-92a6bcf9f399"),
    "Mobbin ledger must record the Opal and Calm subscription/account references used for this settings reset."
)

try require(
    designQA.contains("Settings Friendly Details Reset") &&
        designQA.contains("VerifySettingsFriendlyDetailsContract.swift") &&
        developmentStatus.contains("Settings Friendly Details Reset") &&
        developmentStatus.contains("VerifySettingsFriendlyDetailsContract.swift") &&
        physicalQA.contains("Settings Friendly Details Reset") &&
        physicalQA.contains("VerifySettingsFriendlyDetailsContract.swift"),
    "Design, status, and physical QA ledgers must record this source-level friendly-details reset and proof boundary."
)

print("Settings friendly details verified: Settings uses Mac/iPhone, Premium, saved-sites, and test language while support exports keep privacy-safe fingerprints.")
