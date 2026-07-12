import Foundation

enum VariableRewardRemovalError: Error, CustomStringConvertible {
    case missingFile(String)
    case unexpectedFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .unexpectedFile(let path):
            return "Deprecated variable reward file still exists: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw VariableRewardRemovalError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireMissing(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard !FileManager.default.fileExists(atPath: url.path) else {
        throw VariableRewardRemovalError.unexpectedFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw VariableRewardRemovalError.missingContract(message)
    }
}

func run() throws {
    try requireMissing("ReFocus/Core/Managers/RewardManager.swift")
    try requireMissing("ReFocus/Features/Timer/RewardPopupView.swift")

    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let stats = try source("ReFocus/Core/Managers/StatsManager.swift")
    let calmContract = try source("Tools/Release/VerifyCalmDefaultExperienceContract.swift")
    let runtimeProofContract = try source("Tools/Release/VerifyRuntimeProofTestSessionContract.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        !macFocus.contains("RewardManager") &&
            !macFocus.contains("RewardPopupView") &&
            !macFocus.contains("showingRewardPopup") &&
            !macFocus.contains("earnedReward") &&
            !macFocus.contains("claimReward"),
        "MacFocusView must not own or present the deprecated variable reward flow."
    )

    try require(
        !stats.contains("RewardManager") &&
            !stats.contains("consumeDoubleXP") &&
            !stats.contains("Double XP reward"),
        "StatsManager must use predictable XP math and must not consume variable reward bonuses."
    )

    try require(
        calmContract.contains("let macFocus = try source(\"ReFocus/Platform/macOS/MacFocusView.swift\")") &&
            calmContract.contains("!macFocus.contains(\"RewardManager\")") &&
            calmContract.contains("!macFocus.contains(\"RewardPopupView\")"),
        "The calm-default contract must also guard macOS against reward-loop regressions."
    )

    try require(
        runtimeProofContract.contains("let macFocus = try source(\"ReFocus/Platform/macOS/MacFocusView.swift\")") &&
            runtimeProofContract.contains("!macFocus.contains(\"RewardPopupView(\")"),
        "The runtime-proof contract must also guard macOS proof sessions against reward popup regressions."
    )

    try require(
        productPrinciples.contains("### Critical: Remove Variable Rewards System ✅ REMOVED") &&
            productPrinciples.contains("`RewardManager.swift` and `RewardPopupView.swift` have been deleted") &&
            !productPrinciples.contains("Future Action:\n- Remove `RewardManager.swift` entirely"),
        "PRODUCT_PRINCIPLES.md must record variable rewards as removed, not future cleanup."
    )

    try require(
        developmentStatus.contains("Variable Reward Removal") &&
            developmentStatus.contains("VerifyVariableRewardRemovalContract.swift") &&
            developmentStatus.contains("RewardManager.swift` and `RewardPopupView.swift` are deleted"),
        "DEVELOPMENT_STATUS.md must record the Variable Reward Removal pass and verifier."
    )

    try require(
        mobbinReferences.contains("Variable Reward Removal") &&
            mobbinReferences.contains("Calm") &&
            mobbinReferences.contains("Todoist"),
        "MOBBIN_REFERENCES.md must record calm completion/progress references for Variable Reward Removal."
    )

    try require(
        designQA.contains("Variable Reward Removal") &&
            designQA.contains("predictable progress") &&
            designQA.contains("VerifyVariableRewardRemovalContract.swift"),
        "DESIGN_QA.md must record the variable reward removal decision and verifier."
    )

    print("Variable Reward Removal verified: random reward managers, popups, and double-XP reward hooks are removed from iOS/macOS focus completion.")
}

do {
    try run()
} catch {
    let message = "Variable Reward Removal verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
