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

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
let model = try source("ReFocus/Features/Onboarding/OnboardingModel.swift")
let contentView = try source("ReFocus/App/ContentView.swift")
let app = try source("ReFocus/App/ReFocusApp.swift")
let design = try source("DESIGN.md")
let planner = try source("ReFocus/Core/Models/OnboardingProofStartPlanner.swift")

try requireContains(model, "case blockers = 1", "Live first-run must stay blockers first.")
try requireContains(model, "case permission = 2", "Live first-run permission stays only for a chosen pipe that is off.")
try requireContains(planner, "shouldFinishPermission(", "Leftover ready extra step must finish when the pipe comes on.")
try requireContains(design, "leftover ready extra first-run steps stay deleted", "DESIGN.md must lock leftover ready extra step gone.")
try requireContains(design, "No tour. No account.", "DESIGN.md must lock no tour and no account.")

for (name, text) in [("iOS", ios), ("macOS", mac), ("ContentView", contentView), ("ReFocusApp", app)] {
    try requireNotContains(text, "You're ready to start", "\(name) leftover ready extra title stays deleted.")
    try requireNotContains(text, "onboarding-promise", "\(name) leftover tour QA alias stays deleted.")
    try requireNotContains(text, "onboarding-proof", "\(name) leftover proof QA alias stays deleted.")
    try requireNotContains(text, "onboarding-result", "\(name) leftover result QA alias stays deleted.")
    try requireNotContains(text, "onboarding-premium", "\(name) leftover account/Premium QA alias stays deleted.")
    try requireNotContains(text, "onboarding-sync", "\(name) leftover account/sync QA alias stays deleted.")
    try requireNotContains(text, "onboarding-ready", "\(name) leftover ready QA alias stays deleted.")
}

for (name, text) in [("iOS", ios), ("macOS", mac)] {
    try requireNotContains(text, "Sign in once", "\(name) leftover first-run account wall stays deleted.")
    try requireNotContains(text, "$99/year", "\(name) leftover first-run paid-plan wall stays deleted.")
    try requireNotContains(text, "Use one account", "\(name) leftover first-run sign-in wall stays deleted.")
    try requireContains(text, "finishPermissionIfReady()", "\(name) leftover ready extra step must auto-finish.")
}

print("Onboarding leftover ready/account simplicity verified: leftover ready extra step and leftover tour/account aliases stay deleted.")
