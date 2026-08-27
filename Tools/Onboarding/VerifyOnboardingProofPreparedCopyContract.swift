import Foundation

enum OnboardingProofPreparedCopyError: Error, CustomStringConvertible {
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
        throw OnboardingProofPreparedCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let design = try source("DESIGN.md")

    guard !ios.contains("ProofFocusResultView") else {
        throw OnboardingProofPreparedCopyError.missingContract("Leftover proof result view stays deleted.")
    }
    guard !ios.contains("Sign in once") else {
        throw OnboardingProofPreparedCopyError.missingContract("Leftover first-run account wall stays deleted.")
    }
    guard !ios.contains("You're ready to start") else {
        throw OnboardingProofPreparedCopyError.missingContract("Leftover ready extra title stays deleted.")
    }
    guard design.contains("Leftover promise, proof, result, Premium, and leftover ready extra first-run steps stay deleted.") else {
        throw OnboardingProofPreparedCopyError.missingContract("DESIGN.md must lock leftover proof/ready steps gone.")
    }

    print("Onboarding leftover proof/ready copy verified: leftover proof and leftover ready extra steps stay deleted.")
} catch {
    print("Onboarding leftover proof/ready copy failed: \(error)")
    exit(1)
}
