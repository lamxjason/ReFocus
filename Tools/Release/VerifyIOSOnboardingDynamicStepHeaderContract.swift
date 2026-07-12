import Foundation

enum IOSOnboardingDynamicStepHeaderContractError: Error, CustomStringConvertible {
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
        throw IOSOnboardingDynamicStepHeaderContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw IOSOnboardingDynamicStepHeaderContractError.violation(message)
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
        throw IOSOnboardingDynamicStepHeaderContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw IOSOnboardingDynamicStepHeaderContractError.violation("Missing section end after \(start): \(end)")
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
    let syncStep = try section(
        iosOnboarding,
        from: "// MARK: - Sync Step",
        to: "private func setupRow("
    )

    let headerTokens = [
        "Text(onboardingHeaderTitle)",
        "Text(onboardingHeaderSubtitle)",
        "private var onboardingHeaderTitle: String",
        "private var onboardingHeaderSubtitle: String",
        "return \"Plan\"",
        "return \"Yearly plan\"",
        "return \"Apps\"",
        "return \"Safari\"",
        "return \"Start\""
    ]

    for token in headerTokens {
        try requireContains(iosOnboarding, token, "iOS onboarding shell header must change with the current step instead of staying stuck on saved sites.")
    }

    let syncTokens = [
        "eyebrow: \"Yearly plan\"",
        "title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"",
        "subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"",
        "Text(\"Annual\")",
        "Text(premiumManager.isPremium ? \"Use one account.\" : \"$99/year. Sites on Mac and iPhone.\")",
        "Text(\"Apps stay on each device.\")",
        "Text(premiumManager.isPremium ? \"Continue\" : \"See yearly plan\")"
    ]

    for token in syncTokens {
        try requireContains(syncStep, token, "iOS onboarding paid step must use Opal/Calm-style plan-first copy.")
    }

    let rejectedSyncTokens = [
        "eyebrow: \"Mac and iPhone\"",
        "title: \"Mac and iPhone\"",
        "Sign in once on Mac and iPhone.",
        "$99/year for Mac and iPhone."
    ]

    for token in rejectedSyncTokens {
        try requireNotContains(syncStep, token, "iOS onboarding paid step must not drift back to repeated device/setup copy.")
    }

    let ledgerNeedles = [
        "iOS Onboarding Dynamic Step Header",
        "VerifyIOSOnboardingDynamicStepHeaderContract.swift",
        "https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b",
        "https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254",
        "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245",
        "https://mobbin.com/flows/bdd52f6f-3495-46c7-b68a-3363523e08f6"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the iOS onboarding dynamic-header pass with Opal/Calm references.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep source/design proof separate from real blocking, purchase, and sync proof.")

    print("iOS onboarding dynamic step header verified: shell header changes per step, paid step is plan-first, ledgers cite Opal/Calm, and proof boundaries remain explicit.")
} catch {
    let message = "iOS onboarding dynamic step header verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
