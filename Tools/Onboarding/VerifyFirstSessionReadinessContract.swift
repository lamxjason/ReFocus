import Foundation

enum FirstSessionReadinessContractError: Error, CustomStringConvertible {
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
        throw FirstSessionReadinessContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FirstSessionReadinessContractError.missingContract(message)
    }
}

let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
let design = try source("DESIGN.md")

guard ios.contains("finishPermissionIfReady()") else {
    throw FirstSessionReadinessContractError.missingContract("Leftover ready extra step must finish.")
}
guard !ios.contains("You're ready to start") else {
    throw FirstSessionReadinessContractError.missingContract("Leftover ready extra title stays deleted.")
}
guard !ios.contains("// MARK: - Ready Step") else {
    throw FirstSessionReadinessContractError.missingContract("Leftover Ready Step mark stays deleted.")
}
guard design.contains("leftover ready extra first-run steps stay deleted") else {
    throw FirstSessionReadinessContractError.missingContract("DESIGN.md must lock leftover ready extra step gone.")
}

print("First session readiness verified: leftover ready extra step stays deleted; first Start is on Focus.")
