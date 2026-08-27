import Foundation

enum FirstSessionNextActionContractError: Error, CustomStringConvertible {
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
        throw FirstSessionNextActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FirstSessionNextActionContractError.missingContract(message)
    }
}

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let design = try source("DESIGN.md")

guard ios.contains("finishFirstRun()") else {
    throw FirstSessionNextActionContractError.missingContract("First-run must finish to Focus.")
}
guard !ios.contains("// MARK: - Ready Step") else {
    throw FirstSessionNextActionContractError.missingContract("Leftover Ready Step stays deleted.")
}
guard !ios.contains("You're ready to start") else {
    throw FirstSessionNextActionContractError.missingContract("Leftover ready extra title stays deleted.")
}
guard design.contains("The first Start on Focus is the real session.") else {
    throw FirstSessionNextActionContractError.missingContract("DESIGN.md must lock first Start on Focus.")
}

print("First session next action verified: leftover ready extra step stays deleted; next action is Focus.")
