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

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw IOSOnboardingStartNoAmbushContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw IOSOnboardingStartNoAmbushContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iosOnboarding = try section(
        contentView,
        from: "struct OnboardingFlowView: View",
        to: "struct MacContentView: View"
    )
    let readyStep = try section(
        iosOnboarding,
        from: "// MARK: - Ready Step",
        to: "// MARK: - Actions"
    )
    let readyActionTitle = try section(
        iosOnboarding,
        from: "private var onboardingReadyPrimaryActionTitle: String",
        to: "private var onboardingReadyNextDetail: String"
    )
    let readyAction = try section(
        iosOnboarding,
        from: "private func runOnboardingReadyPrimaryAction()",
        to: "private func finishOnboarding("
    )

    try requireContains(readyStep, "Text(onboardingReadySupportDetail)", "iOS Start step must use one quiet support line instead of a checklist disclosure.")
    try requireContains(iosOnboarding, "private var onboardingReadySupportDetail: String", "iOS Start step must centralize its support copy.")
    try requireNotContains(readyStep, "DisclosureGroup", "iOS Start step must not hide setup diagnostics behind a disclosure in first-run.")
    try requireNotContains(readyStep, "Text(\"What's included\")", "iOS Start step must not read like a setup checklist.")

    try requireContains(readyActionTitle, "return \"Choose what to block\"", "Empty onboarding Start state must choose blockers.")
    try requireContains(readyActionTitle, "return \"Turn on Safari\"", "Saved-site onboarding Start state must only stop for missing Safari.")
    try requireContains(readyActionTitle, "return \"Start Focus\"", "Ready onboarding Start state must start Focus.")
    try requireNotContains(readyActionTitle, "See yearly plan", "Final onboarding Start action must not reopen the yearly plan after Skip for now.")
    try requireNotContains(readyActionTitle, "Sign in with Apple", "Final onboarding Start action must not chain into account setup.")
    try requireNotContains(readyActionTitle, "Update Mac and iPhone", "Final onboarding Start action must not chain into device diagnostics.")

    try requireContains(readyAction, "finishOnboarding(tab: \"blocks\")", "Empty onboarding Start action must route to blockers.")
    try requireContains(readyAction, "withAnimation { currentStep = 3 }", "Saved-site onboarding Start action must route to Safari only when Safari is missing.")
    try requireContains(readyAction, "finishOnboarding(tab: \"focus\", screen: \"runtime-proof-test\")", "Ready onboarding Start action must route into Focus.")
    try requireNotContains(readyAction, "showingPaywall = true", "Final onboarding Start action must not surprise-open the paywall.")
    try requireNotContains(readyAction, "finishOnboarding(tab: \"settings\", screen: \"sync\")", "Final onboarding Start action must not send users to sync settings.")
    try requireNotContains(readyAction, "finishOnboarding(tab: \"settings\", screen: \"connected-devices\")", "Final onboarding Start action must not send users to device diagnostics.")

    for token in [
        "Start here. Mac can wait.",
        "Yearly plan adds Mac and iPhone.",
        "Safari is the only setup left.",
        "Change sites and apps anytime."
    ] {
        try requireContains(readyStep, token, "iOS Start support copy must stay short and Opal/Calm-aligned.")
    }

    let ledgerNeedles = [
        "iOS Onboarding Start No Ambush",
        "VerifyIOSOnboardingStartNoAmbushContract.swift",
        "https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254",
        "https://mobbin.com/flows/4e2af26e-876e-40e3-a590-edf12cd53a99",
        "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245",
        "https://mobbin.com/flows/bdd52f6f-3495-46c7-b68a-3363523e08f6"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the iOS onboarding Start no-ambush pass with Opal/Calm references.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep source/design proof separate from real blocking, purchase, and sync proof.")

    print("iOS onboarding Start no-ambush verified: final onboarding action starts Focus when ready, only stops for Safari, and does not surprise-open paywall or settings.")
} catch {
    let message = "iOS onboarding Start no-ambush verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
