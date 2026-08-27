import Foundation

enum OnboardingStartClarityContractError: Error, CustomStringConvertible {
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
        throw OnboardingStartClarityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingStartClarityContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
let design = try source("DESIGN.md")

for (name, text) in [("iOS", ios), ("macOS", mac)] {
    try requireContains(text, "finishPermissionIfReady()", "\(name) leftover ready extra step must finish.")
    try requireNotContains(text, "You're ready to start", "\(name) leftover ready extra title stays deleted.")
    try requireNotContains(text, "Ready to start.", "\(name) leftover ready-to-start copy stays deleted.")
    try requireNotContains(text, "Ready for Focus.", "\(name) leftover ready-for-Focus copy stays deleted.")
    try requireNotContains(text, "Start when ready.", "\(name) leftover start-when-ready copy stays deleted.")
    try requireNotContains(text, "Sign in once", "\(name) leftover first-run account wall stays deleted.")
}

try requireContains(design, "No tour. No account.", "DESIGN.md must lock no tour and no account.")
try requireContains(design, "No \"You're ready to start.\"", "DESIGN.md must lock leftover ready extra title gone.")

print("Onboarding start clarity verified: leftover ready extra step stays deleted; first-run is not a tour or account wall.")
