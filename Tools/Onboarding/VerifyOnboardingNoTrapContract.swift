import Foundation

// Contract: first-run can always finish.
//
// Live first-run is blockers, then permission only if a chosen pipe is
// off, then Focus. Opening Settings to grant Safari or Screen Time must
// not be the only action. Continue to Focus is not a receipt. Start
// repairs the pipe.

enum OnboardingNoTrapContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path): return "Missing file: \(path)"
        case .missingContract(let message): return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OnboardingNoTrapContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingNoTrapContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")
    let planner = try source("ReFocus/Core/Models/OnboardingProofStartPlanner.swift")
    let design = try source("DESIGN.md")

    try requireContains(
        planner,
        "static let permissionContinueTitle = \"Continue to Focus\"",
        "Permission continue copy must live on the planner."
    )
    try requireContains(
        planner,
        "static func showsPermissionContinueToFocus(",
        "Permission continue must be one planner decision."
    )
    try require(
        !planner.contains("Skip for now"),
        "Permission continue must not use leftover Skip for now copy."
    )

    for (path, text) in [("iOS", ios), ("Mac", mac)] {
        try requireContains(
            text,
            "if showsPermissionContinueToFocus {",
            "\(path) permission must mount the continue hatch."
        )
        try requireContains(
            text,
            "secondaryButton(OnboardingProofStartPlanner.permissionContinueTitle)",
            "\(path) permission continue must use the planner title."
        )
        try requireContains(
            text,
            "finishFirstRun()",
            "\(path) permission continue must finish first-run."
        )
        try require(
            !text.contains("Text(\"Skip for now\")") &&
                !text.contains("secondaryAction(\"Skip for now\")"),
            "\(path) live first-run must not remount leftover Skip for now."
        )
        try requireContains(
            text,
            "continueFromBlockers()",
            "\(path) blockers must be able to finish without a tour."
        )
    }

    try requireContains(
        ios,
        "if let settingsURL = URL(string: UIApplication.openSettingsURLString)",
        "iOS Safari / Screen Time repair must use the public Settings URL."
    )
    try require(
        !ios.contains("App-Prefs:SAFARI"),
        "The private App-Prefs scheme must not be used."
    )
    try requireContains(
        ios,
        "Settings > Apps > Safari > Extensions.",
        "iOS permission must spell the real Safari path."
    )
    try requireContains(
        ios,
        ".onChange(of: scenePhase)",
        "iOS first-run must refresh Safari status on return from Settings."
    )

    try requireContains(
        design,
        "Permission can continue to Focus without the pipe.",
        "DESIGN.md must lock that permission continue is not a receipt."
    )

    print("Onboarding no-trap verified: live permission can continue to Focus; Start repairs the pipe.")
} catch {
    print("Onboarding no-trap contract failed: \(error)")
    exit(1)
}
