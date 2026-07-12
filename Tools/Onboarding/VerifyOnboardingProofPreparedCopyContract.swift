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

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingProofPreparedCopyError.missingContract(message)
    }
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let firstSessionContract = try source("Tools/Onboarding/VerifyFirstSessionReadinessContract.swift")
    let macFirstSessionContract = try source("Tools/Onboarding/VerifyMacFirstSessionReadinessContract.swift")

    try require(
        !contentView.contains("\"Protection ready\"") &&
            !contentView.contains("\"Ready for a protected session\"") &&
            !contentView.contains("App blocking is ready for focus sessions.") &&
            !contentView.contains("not considered ready until permission") &&
            !contentView.contains("claiming sync is ready") &&
            !contentView.contains("Prove Mac is ready") &&
            !contentView.contains("Text(\"\\(macReadyCount)/\\(macReadyTotal) READY\")"),
        "Onboarding must not call app, sync, or first-session protection ready before a signed runtime proof."
    )

    try require(
            contentView.contains("\"Start one focus\"") &&
            contentView.contains("Text(onboardingReadySupportDetail)") &&
            contentView.contains("return \"Choose what to block\"") &&
            contentView.contains("return \"Turn on Safari\"") &&
            contentView.contains("return \"Start Focus\"") &&
            contentView.contains("Yearly plan adds Mac and iPhone.") &&
            contentView.contains("Start here. Mac can wait.") &&
            contentView.contains("$99/year. Sites on Mac and iPhone.") &&
            contentView.contains("return \"Sign in once.\"") &&
            !contentView.contains("Text(\"\\(onboardingReadyCount)/\\(onboardingReadyTotal) done\")"),
        "iOS onboarding must frame the final first-session step as one friendly next action with setup details tucked away, not a proven-protection dashboard."
    )

    try require(
            contentView.contains("private var macReadyNextDetail: String") &&
            contentView.contains("return \"Choose what to block\"") &&
            contentView.contains("Turn on Mac for saved sites.") &&
            contentView.contains("$99/year. Sites on Mac and iPhone.") &&
            contentView.contains("Start here. iPhone can wait.") &&
            contentView.contains("return \"Update saved sites.\"") &&
            contentView.contains("return premiumManager.isPremium ? \"Update saved sites\" : \"See yearly plan\"") &&
            contentView.contains("return \"Start Focus\"") &&
            !contentView.contains("before relying on website blocking") &&
            !contentView.contains("Text(\"\\(macReadyCount)/\\(macReadyTotal) done\")"),
        "macOS onboarding must distinguish prepared setup from proven app, filter, and sync enforcement without a visible score/progress dashboard."
    )

    try require(
        firstSessionContract.contains("stepTitles") &&
            firstSessionContract.contains("Start Focus") &&
            macFirstSessionContract.contains("Mac Ready step"),
        "Existing onboarding readiness contracts must remain in force while the visible copy becomes proof-honest."
    )

    try require(
        developmentStatus.contains("Onboarding Proof Prepared Copy") &&
            developmentStatus.contains("VerifyOnboardingProofPreparedCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the onboarding proof-prepared copy verifier."
    )

    try require(
        designQA.contains("Onboarding Proof Prepared Copy") &&
            designQA.contains("VerifyOnboardingProofPreparedCopyContract.swift"),
        "DESIGN_QA.md must record the onboarding proof-prepared copy verifier."
    )

    try require(
        mobbinReferences.contains("Onboarding Proof Prepared Copy") &&
            mobbinReferences.contains("First-run readiness is prepared evidence, not proven protection."),
        "MOBBIN_REFERENCES.md must record the onboarding proof-prepared copy reference."
    )

    print("Onboarding proof-prepared copy verified: first-session onboarding says prepared until signed runtime proof validates blocking and sync.")
} catch {
    let message = "Onboarding proof-prepared copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
