import Foundation

// Contract: first-run onboarding can ALWAYS be completed.
//
// The confirmed customer-journey audit found the worst possible first-run
// defect: with saved sites and the Safari content blocker off, the final
// step's only action bounced back to the Safari step, dismiss was disabled,
// and force-quit re-presented the same trapped flow — onboarding could never
// finish. The escape hatch, the honest Settings path copy, and the
// return-from-Settings status refresh below keep that trap closed.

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

do {
    let contentView = try source("ReFocus/App/ContentView.swift")

    // 1. The final step offers an escape hatch in exactly the trapped state
    //    (saved sites + Safari blocker off), and it finishes onboarding.
    try require(
        contentView.contains("if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled {"),
        "readyStep must detect the sites-saved-but-Safari-off state."
    )
    guard let hatchRange = contentView.range(of: "if !websiteSyncManager.blockedWebsites.isEmpty && !contentBlocker.isEnabled {") else {
        throw OnboardingNoTrapContractError.missingContract("escape-hatch condition missing")
    }
    let afterHatch = String(contentView[hatchRange.upperBound...].prefix(400))
    try require(
        afterHatch.contains("finishOnboarding("),
        "The escape hatch must complete onboarding, not merely change steps."
    )
    try require(
        afterHatch.contains("Text(\"Skip for now\")"),
        "The escape hatch keeps the calm, consistent 'Skip for now' voice."
    )

    // 2. No dead App-Prefs deep link: the Settings button must use the public
    //    openSettingsURLString, and the row copy must spell out the real path.
    try require(
        !contentView.contains("App-Prefs:SAFARI"),
        "The private App-Prefs scheme must not be used (always false via canOpenURL; App Store risk)."
    )
    try require(
        contentView.contains("Settings > Apps > Safari > Extensions."),
        "The Safari step must spell out the real Settings path for the toggle."
    )

    // 3. Returning from Settings refreshes the blocker status so the flow
    //    notices the toggle flipped.
    try require(
        contentView.contains(".onChange(of: scenePhase)"),
        "Onboarding must observe scenePhase to refresh Safari status on return from Settings."
    )

    print("Onboarding no-trap contract verified: the final step always offers a way to finish, the Settings path is honest, and returning from Settings refreshes blocker status.")
} catch {
    print("Onboarding no-trap contract failed: \(error)")
    exit(1)
}
