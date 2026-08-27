import Foundation

enum IOSOnboardingStartNoAmbushContractError: Error, CustomStringConvertible {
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
        throw IOSOnboardingStartNoAmbushContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw IOSOnboardingStartNoAmbushContractError.violation(message)
    }
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let design = try source("DESIGN.md")

    try require(ios.contains("finishPermissionIfReady()"), "Leftover ready extra step must finish, not ambush with another page.")
    try require(!ios.contains("You're ready to start"), "Leftover ready extra title stays deleted.")
    try require(!ios.contains("// MARK: - Ready Step"), "Leftover Ready Step stays deleted.")
    try require(!ios.contains("Sign in once"), "Leftover first-run account wall stays deleted.")
    try require(design.contains("No tour. No account."), "DESIGN.md must lock no tour and no account.")

    print("iOS onboarding start no-ambush verified: leftover ready extra step and leftover account wall stay deleted.")
} catch {
    let message = "iOS onboarding start no-ambush verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
