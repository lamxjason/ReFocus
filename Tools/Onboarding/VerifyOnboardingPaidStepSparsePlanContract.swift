import Foundation

enum OnboardingPaidStepSparsePlanContractError: Error, CustomStringConvertible {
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
        throw OnboardingPaidStepSparsePlanContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingPaidStepSparsePlanContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
let model = try source("ReFocus/Features/Onboarding/OnboardingModel.swift")
let design = try source("DESIGN.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(model, "initialStep: OnboardingStep = .blockers", "Live first-run must default to blockers.")
try requireContains(design, "Premium stays in Settings.", "DESIGN.md must keep Premium off the live first-run walk.")

try requireContains(design, "Leftover promise, proof, result, Premium, and leftover ready extra first-run steps stay deleted.", "DESIGN.md must lock leftover first-run tour, account, and leftover ready extra steps gone.")

for (name, text) in [("iOS", ios), ("macOS", mac)] {
    try requireContains(text, "continueFromBlockers()", "\(name) live first-run must stay blockers, then permission or Focus.")
    try requireContains(text, "finishFirstRun()", "\(name) live first-run must finish to Focus.")
    try requireNotContains(text, "private var promiseStep", "\(name) leftover promise tour step stays deleted.")
    try requireNotContains(text, "private var proofFocusStep", "\(name) leftover proof step stays deleted.")
    try requireNotContains(text, "private var resultStep", "\(name) leftover result step stays deleted.")
    try requireNotContains(text, "private var premiumStep", "\(name) leftover Premium first-run step stays deleted.")
    try requireNotContains(text, "private var premiumSetupStep", "\(name) leftover account-setup first-run step stays deleted.")
    try requireNotContains(text, "See ReFocus work before you decide", "\(name) leftover tour title stays deleted.")
    try requireNotContains(text, "Keep the same sites on Mac and iPhone", "\(name) leftover first-run account wall stays deleted.")
    try requireNotContains(text, "Use one account on your devices", "\(name) leftover first-run sign-in wall stays deleted.")
    try requireContains(text, "finishPermissionIfReady()", "\(name) leftover ready extra step must finish when the pipe comes on.")
    try requireNotContains(text, "You're ready to start", "\(name) leftover ready extra title stays deleted.")
    try requireNotContains(text, "Start Focus when you want the first session.", "\(name) leftover ready extra subtitle stays deleted.")
    try requireNotContains(text, "Sign in once", "\(name) leftover first-run account wall stays deleted.")
    try requireNotContains(text, "ProofFocusResultView", "\(name) leftover proof result view stays deleted.")
    try requireNotContains(text, "PRO", "\(name) must never say PRO.")
    try requireNotContains(text, "WebsitePresetPack", "\(name) must not remount leftover starter packs.")
    try requireNotContains(text, "macOnboardingWebsitePresetPacksSection", "\(name) must not remount leftover pack helpers.")
}

let opalURL = "https://mobbin.com/screens/ed54bc76-1c39-44cb-8e42-76c2ae9c64fe"
let calmURL = "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c"

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Onboarding Paid Step Sparse Plan", "Ledgers must record this sparse onboarding paid-step pass.")
    try requireContains(ledger, opalURL, "Ledgers must cite the Opal Mobbin reference used for this pass.")
    try requireContains(ledger, calmURL, "Ledgers must cite the Calm Mobbin reference used for this pass.")
    try requireContains(ledger, "VerifyOnboardingPaidStepSparsePlanContract.swift", "Ledgers must record the verifier for this pass.")
}

try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep this design/copy pass separate from purchase proof.")
try requireContains(physicalQA, "signed physical iPhone Screen Time/Safari blocking", "Physical QA must keep this design/copy pass separate from iPhone blocking proof.")
try requireContains(physicalQA, "live Mac/iPhone runtime sync", "Physical QA must keep this design/copy pass separate from live sync proof.")

print("Onboarding paid step sparse plan verified: live first-run is blockers; leftover promise/proof/result/Premium/ready first-run steps stay deleted.")
