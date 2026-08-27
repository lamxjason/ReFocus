import Foundation

enum IOSOnboardingDynamicStepHeaderContractError: Error, CustomStringConvertible {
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
        throw IOSOnboardingDynamicStepHeaderContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw IOSOnboardingDynamicStepHeaderContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let design = try source("DESIGN.md")

    try requireContains(ios, "finishPermissionIfReady()", "iOS leftover ready extra step must finish.")
    try requireNotContains(ios, "Text(onboardingHeaderTitle)", "Leftover tour step header stays deleted.")
    try requireNotContains(ios, "return \"Plan\"", "Leftover first-run plan header stays deleted.")
    try requireNotContains(ios, "return \"Yearly plan\"", "Leftover first-run yearly-plan header stays deleted.")
    try requireNotContains(ios, "Use one account.", "Leftover first-run account wall stays deleted.")
    try requireNotContains(ios, "See yearly plan", "Leftover first-run paid-plan wall stays deleted.")
    try requireNotContains(ios, "You're ready to start", "Leftover ready extra title stays deleted.")
    try requireContains(design, "No wordmark. No step count.", "DESIGN.md must lock leftover tour chrome gone.")

    print("iOS onboarding dynamic step header verified: leftover tour header and leftover account wall stay deleted.")
} catch {
    let message = "iOS onboarding dynamic step header verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
