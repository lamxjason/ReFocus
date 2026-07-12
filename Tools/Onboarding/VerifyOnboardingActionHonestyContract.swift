import Foundation

enum OnboardingActionHonestyError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractViolation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractViolation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OnboardingActionHonestyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingActionHonestyError.contractViolation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OnboardingActionHonestyError.missingFile(path)
    }
}

func slice(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw OnboardingActionHonestyError.contractViolation("Missing start marker: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw OnboardingActionHonestyError.contractViolation("Missing end marker after \(startMarker): \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func sliceAfter(_ text: String, anchor: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let anchorRange = text.range(of: anchor) else {
        throw OnboardingActionHonestyError.contractViolation("Missing anchor: \(anchor)")
    }
    let tail = String(text[anchorRange.lowerBound..<text.endIndex])
    return try slice(tail, from: startMarker, to: endMarker)
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var searchStart = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: searchStart..<text.endIndex) else {
            throw OnboardingActionHonestyError.contractViolation(message)
        }
        searchStart = range.upperBound
    }
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let iosWelcome = try slice(contentView, from: "// MARK: - Welcome Step", to: "// MARK: - Sync Step")
try requireOrder(
    iosWelcome,
    [
        "onboardingWebsitePresetPacksSection",
        "Button {",
        "if websiteSyncManager.blockedWebsites.isEmpty",
        "finishOnboarding(tab: \"blocks\", screen: \"websites\")",
        "withAnimation { currentStep = 1 }",
        "Text(websiteSyncManager.blockedWebsites.isEmpty ? \"Add websites\" : \"Continue\")",
        ".buttonStyle(.primary)",
        "Button {",
        "withAnimation { currentStep = 1 }",
        "Text(\"Skip for now\")",
    ],
    "iOS onboarding welcome must quick-add websites first, keep Add websites honest when empty, and continue after a starter list is saved."
)
try require(
    !iosWelcome.contains("Text(\"I already added sites\")") &&
        !iosWelcome.contains("withAnimation { currentStep = 4 }"),
    "iOS onboarding welcome must not use the old vague existing-sites shortcut."
)

let macWelcome = try sliceAfter(
    contentView,
    anchor: "struct MacOnboardingView",
    from: "private var welcomeStep: some View",
    to: "private var syncStep: some View"
)
try requireOrder(
    macWelcome,
    [
        "macOnboardingWebsitePresetPacksSection",
        "primaryAction(hasWebsitePolicy ? \"Continue\" : \"Add websites\")",
        "if hasWebsitePolicy",
        "withAnimation(DesignSystem.Animation.standard) { currentStep = 1 }",
        "onComplete(.websites)",
        "secondaryAction(\"Skip for now\")",
        "withAnimation(DesignSystem.Animation.standard) { currentStep = 1 }"
    ],
    "macOS onboarding welcome must quick-add websites first, keep Add Websites honest when empty, and continue after a starter list is saved."
)
try require(
    !macWelcome.contains("secondaryAction(\"I already added sites\")") &&
        !macWelcome.contains("withAnimation(DesignSystem.Animation.standard) { currentStep = 3 }"),
    "macOS onboarding welcome must not use the old vague existing-sites shortcut."
)

try require(
    developmentStatus.contains("Onboarding Add Websites Action Honesty") &&
        developmentStatus.contains("VerifyOnboardingActionHonestyContract.swift"),
    "DEVELOPMENT_STATUS.md must record the onboarding action-honesty pass."
)

try require(
    designQA.contains("Onboarding Add Websites Action Honesty") &&
        designQA.contains("`Add Websites` still opens Websites when no site is saved"),
    "DESIGN_QA.md must record the action-label audit and decision."
)

try require(
    mobbinReferences.contains("Onboarding Add Websites Action Honesty") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Calm"),
    "MOBBIN_REFERENCES.md must record the Opal/Calm references used for the action-honesty pass."
)

try require(
    physicalQA.contains("Onboarding Add Websites Action Honesty") &&
        physicalQA.contains("physical runtime proof blocked"),
    "PHYSICAL_DEVICE_QA.md must keep the physical runtime boundary explicit for this onboarding pass."
)

try requireFile("scratch/qa/onboarding-action-honesty-20260617/ios-onboarding-add-websites.png")
try requireFile("scratch/qa/onboarding-action-honesty-20260617/mac-onboarding-add-websites.png")

print("Onboarding action honesty verified: Add Websites opens Websites on iOS and macOS, while Mac/iPhone setup remains a secondary path.")
