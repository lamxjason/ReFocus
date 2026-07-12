import Foundation

enum OnboardingOpalCalmFirstRunSimplicityError: Error, CustomStringConvertible {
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
        throw OnboardingOpalCalmFirstRunSimplicityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingOpalCalmFirstRunSimplicityError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OnboardingOpalCalmFirstRunSimplicityError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OnboardingOpalCalmFirstRunSimplicityError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iosOnboarding = try section(
        contentView,
        from: "struct OnboardingFlowView: View",
        to: "struct MacContentView: View"
    )
    let macOnboarding = try section(
        contentView,
        from: "struct MacOnboardingView: View",
        to: "private extension View"
    )
    let onboardingSource = iosOnboarding + macOnboarding

    let requiredTokens = [
        "title: \"Add sites\"",
        "subtitle: \"Start with the sites you keep opening. You can add more later.\"",
        "Text(\"Choose a starter list. Edit anytime.\")",
        "Text(\"Skip for now\")",
        "private var onboardingHeaderTitle: String",
        "private var onboardingHeaderSubtitle: String",
        "Text(onboardingHeaderTitle)",
        "Text(onboardingHeaderSubtitle)",
        "return \"Plan\"",
        "return \"Yearly plan\"",
        "eyebrow: \"Yearly plan\"",
        "title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"",
        "subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"",
        "Text(\"Annual\")",
        "\"$99/year. Sites on Mac and iPhone.\"",
        "Text(\"Apps stay on each device.\")",
        "Text(\"Apps stay on Mac.\")",
        "title: \"Apps on iPhone\"",
        "title: \"Apps on Mac\"",
        "subtitle: \"Websites work without app picks.\"",
        "title: \"Safari\"",
        "detail: contentBlocker.isEnabled ? \"Saved sites can block during Focus.\" : \"Settings > Apps > Safari > Extensions.\"",
        "title: \"Sites\"",
        "detail: \"Saved sites do not need app picks.\"",
        "Text(onboardingReadySupportDetail)",
        "Yearly plan adds Mac and iPhone.",
        "Safari is the only setup left.",
        "$99/year. Sites on Mac and iPhone.",
        "return \"Sign in once.\"",
        "return \"Choose what to block\"",
        "return \"Choose what to block.\"",
        "return \"Start here. Mac can wait.\"",
        "return \"Start here. iPhone can wait.\""
    ]

    for token in requiredTokens {
        try requireContains(onboardingSource, token, "Onboarding must keep Opal/Calm first-run language short, object-led, and action-led.")
    }

    let rejectedTokens = [
        "Continue on iPhone",
        "Continue on Mac",
        "Apps are optional",
        "Websites are separate",
        "Settings path",
        "Settings > Safari > Extensions > ReFocus.",
        "Pick one now. More are in Websites.",
        "Review setup before Safari blocks them.",
        "Set up Mac next.",
        "Mac + iPhone",
        "Pick a starter list. Edit it anytime.",
        "Saved sites still work",
        "Choose apps or sites",
        "Turn on iPhone blocking",
        "Pick what ReFocus should block first.",
        "No blockers yet",
        "Choose one site or app.",
        "eyebrow: \"Mac and iPhone\"",
        "Text(premiumManager.isPremium ? \"Sign in once on Mac and iPhone.\" : \"$99/year for Mac and iPhone.\")",
        "Mac and iPhone sync is in the yearly plan.",
        "Start here. Add Mac later.",
        "Start here. Add iPhone later.",
        "Start here. Add Mac when ready.",
        "Start here. Add iPhone when ready.",
        "Set up Mac once.",
        "Set up Mac for saved sites.",
        "Set up Mac to block them.",
        "Text(\"Details\")"
    ]

    for token in rejectedTokens {
        try requireNotContains(onboardingSource, token, "Onboarding must not drift back to wordy setup-checklist copy.")
    }

    let ledgerNeedles = [
        "Onboarding Opal Calm First Run Simplicity",
        "VerifyOnboardingOpalCalmFirstRunSimplicityContract.swift",
        "https://mobbin.com/flows/91394aa7-8b77-461f-b95a-ad3f177e98f3",
        "https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b",
        "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245",
        "https://mobbin.com/screens/1c39558d-3f43-42bf-b2f6-3f2c37b495e3"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm onboarding simplicity pass.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep onboarding source proof separate from real blocking and live sync proof.")

    print("Onboarding Opal/Calm first-run simplicity verified: iOS and macOS onboarding stay short, object-led, and free of setup-checklist drift.")
} catch {
    let message = "Onboarding Opal/Calm first-run simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
