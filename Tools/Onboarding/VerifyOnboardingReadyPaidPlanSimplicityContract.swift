import Foundation

enum OnboardingReadyPaidPlanSimplicityError: Error, CustomStringConvertible {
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
        throw OnboardingReadyPaidPlanSimplicityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OnboardingReadyPaidPlanSimplicityError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingReadyPaidPlanSimplicityError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OnboardingReadyPaidPlanSimplicityError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OnboardingReadyPaidPlanSimplicityError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let iosOnboarding = try section(contentView, from: "struct OnboardingFlowView: View", to: "struct MacContentView: View")
let macOnboarding = try section(contentView, from: "struct MacOnboardingView: View", to: "private extension View")
let iosReady = try section(iosOnboarding, from: "// MARK: - Ready Step", to: "// MARK: - Actions")
let macReady = try section(macOnboarding, from: "private var macReadyEyebrow: String", to: "@ViewBuilder\n    private var macReadyHeroIcon")

for (name, readySource, waitLine) in [
    ("iOS", iosReady, "Start here. Mac can wait."),
    ("macOS", macReady, "Start here. iPhone can wait.")
] {
    try requireContains(readySource, "$99/year. Sites on Mac and iPhone.", "\(name) final onboarding step must describe the paid plan as saved sites, not a bare device pair.")
    try requireContains(readySource, "Sign in once.", "\(name) final onboarding step must keep account setup as one short action.")
    try requireContains(readySource, "Update saved sites", "\(name) final onboarding mismatch action must say what changes.")
    try requireContains(readySource, waitLine, "\(name) final onboarding step must let the user start locally without turning the paid path into a gate.")
    try requireContains(readySource, "Saved sites.", "\(name) blocker summary must not repeat Mac and iPhone as a row-detail abstraction.")

    for oldCopy in [
        "$99/year. Mac and iPhone.",
        "Sign in on Mac and iPhone.",
        "Mac and iPhone sync is in the yearly plan.",
        "Saved for Mac and iPhone.",
        "Update Mac and iPhone"
    ] {
        try requireNotContains(readySource, oldCopy, "\(name) final onboarding step must not drift back to device-diagnostic wording.")
    }
}

let opalURL = "https://mobbin.com/screens/53f28485-7291-423e-8c28-30cc28c86192"
let calmURL = "https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b"
let opalCapture = "scratch/qa/goal-continuation-20260709/onboarding-ready-paid-simpler/mobbin/opal-setup-status.jpg"
let calmCapture = "scratch/qa/goal-continuation-20260709/onboarding-ready-paid-simpler/mobbin/calm-annual-plan.jpg"

try requireFile(opalCapture)
try requireFile(calmCapture)

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Onboarding Ready Paid Plan Simplicity", "Ledgers must record this final onboarding simplification pass.")
    try requireContains(ledger, opalURL, "Ledgers must cite the Opal Mobbin screen used for this pass.")
    try requireContains(ledger, calmURL, "Ledgers must cite the Calm Mobbin screen used for this pass.")
    try requireContains(ledger, "VerifyOnboardingReadyPaidPlanSimplicityContract.swift", "Ledgers must record the verifier for this pass.")
}

try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep this source/design pass separate from purchase proof.")
try requireContains(physicalQA, "signed physical iPhone Screen Time/Safari blocking", "Physical QA must keep this source/design pass separate from iPhone blocking proof.")
try requireContains(physicalQA, "live Mac/iPhone runtime sync", "Physical QA must keep this source/design pass separate from live sync proof.")

print("Onboarding ready paid-plan simplicity verified: final iOS and macOS onboarding states use saved-sites plan copy, one sign-in action, one update action, and no old device-diagnostic wording.")
