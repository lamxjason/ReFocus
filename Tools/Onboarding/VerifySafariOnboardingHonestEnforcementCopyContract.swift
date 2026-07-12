import Foundation

enum SafariOnboardingHonestEnforcementCopyError: Error, CustomStringConvertible {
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
        throw SafariOnboardingHonestEnforcementCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SafariOnboardingHonestEnforcementCopyError.missingContract(message)
    }
}

func slice(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw SafariOnboardingHonestEnforcementCopyError.missingContract("Missing start marker: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw SafariOnboardingHonestEnforcementCopyError.missingContract("Missing end marker after \(startMarker): \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let safariStep = try slice(
        contentView,
        from: "// MARK: - Safari Step",
        to: "private var onboardingWebsitePresetPacksSection"
    )

    try require(
        !safariStep.contains("\"Website enforcement ready\"") &&
            !safariStep.contains("Your website policy can now protect Safari during focus sessions.") &&
            !safariStep.contains("Distracting domains can be blocked in Safari.") &&
            !safariStep.contains("badge: contentBlocker.isEnabled ? \"Ready\""),
        "Safari onboarding must not imply website blocking is proven just because the content blocker is enabled."
    )

    try require(
        safariStep.contains("\"Safari is on\"") &&
            safariStep.contains("Saved sites can block during Focus.") &&
            safariStep.contains("title: \"Safari\"") &&
            safariStep.contains("Settings > Apps > Safari > Extensions.") &&
            safariStep.contains("badge: contentBlocker.isEnabled ? \"On\""),
        "Safari onboarding must frame enabled content-blocker state as a simple Safari setup state without claiming signed-device proof is complete."
    )

    try require(
        developmentStatus.contains("Safari Onboarding Honest Enforcement Copy") &&
            developmentStatus.contains("VerifySafariOnboardingHonestEnforcementCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Safari onboarding honest-enforcement verifier."
    )

    try require(
        designQA.contains("Safari Onboarding Honest Enforcement Copy") &&
            designQA.contains("VerifySafariOnboardingHonestEnforcementCopyContract.swift"),
        "DESIGN_QA.md must record the Safari onboarding honest-enforcement verifier."
    )

    try require(
        mobbinReferences.contains("Safari Onboarding Honest Enforcement Copy") &&
            mobbinReferences.contains("Enabled extension is not the same as proven blocking"),
        "MOBBIN_REFERENCES.md must record the Safari onboarding honest-enforcement references."
    )

    print("Safari onboarding honest enforcement copy verified: enabled Safari rules are prepared for proof, not claimed as proven blocking.")
} catch {
    let message = "Safari onboarding honest enforcement copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
