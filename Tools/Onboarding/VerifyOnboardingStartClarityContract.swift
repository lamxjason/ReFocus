import Foundation

enum OnboardingStartClarityContractError: Error, CustomStringConvertible {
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
        throw OnboardingStartClarityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingStartClarityContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    contentView,
    "title: contentBlocker.isEnabled ? \"Safari is on\" : \"Turn on Safari\"",
    "iOS Safari onboarding must say the local extension is on, not broadly ready."
)
try requireContains(
    contentView,
    "return \"Start one focus\"",
    "iOS onboarding final title must point to the concrete first focus action."
)
try requireContains(
    contentView,
    "return \"Start Focus\"",
    "iOS onboarding final action must start Focus instead of opening another setup page."
)
try requireContains(
    contentView,
    "return hasAnyOnboardingBlockers ? \"Start Focus\" : \"Choose\"",
    "iOS onboarding shell must label the final step as Start Focus, not a vague ready state."
)
try requireContains(
    contentView,
    "return blockEnforcementManager.isScreenTimeAuthorized ? \"On\" : \"Optional\"",
    "iOS onboarding app permission state must say On, not Ready."
)
try requireContains(
    contentView,
    "return contentBlocker.isEnabled ? \"On\" : \"Turn on Safari\"",
    "iOS onboarding Safari state must say On, not Ready."
)
try requireContains(
    contentView,
    "return \"Selected for Focus.\"",
    "iOS onboarding selected blockers must read as selected, not ready."
)
try requireContains(
    contentView,
    "return \"Start Focus now.\"",
    "iOS onboarding final helper copy must lead directly into Focus."
)
try requireContains(
    contentView,
    "return \"Start Focus anytime.\"",
    "iOS onboarding next detail must avoid start-when-ready phrasing."
)
try requireContains(
    contentView,
    "return \"Start Focus\"",
    "macOS onboarding shell and final action must keep the Start Focus vocabulary."
)
try requireContains(
    contentView,
    "Start Focus on Mac.",
    "macOS onboarding app-only final state must say what starts, not that setup is ready."
)
try requireContains(
    contentView,
    "return \"Mac apps selected.\"",
    "macOS onboarding selected app copy must read as selected, not ready."
)
try requireContains(
    contentView,
    "Text(onboardingReadySupportDetail)",
    "iOS onboarding final step must keep support copy to one quiet line."
)

try requireNotContains(contentView, "\"Safari is ready\"", "Onboarding must not call Safari ready before a real blocking test.")
try requireNotContains(contentView, "Ready for a one-minute test.", "Onboarding must not use ready copy for the first focus test.")
try requireNotContains(contentView, "Ready to start.", "Onboarding final step must not use vague ready-to-start copy.")
try requireNotContains(contentView, "Ready for Focus.", "Onboarding selected blockers must not be called ready before Focus starts.")
try requireNotContains(contentView, "Ready on iPhone.", "Onboarding selected iPhone blockers must not be called ready before Focus starts.")
try requireNotContains(contentView, "Ready for selected apps.", "Onboarding permission rows must not call selected apps ready.")
try requireNotContains(contentView, "Start when ready.", "Onboarding next detail must name Start Focus directly.")
try requireNotContains(contentView, "These apps are ready here.", "macOS onboarding selected apps must not use ready language.")
try requireNotContains(contentView, "return \"See yearly plan\"", "Final onboarding Start action must not reopen the yearly plan after Skip for now.")
try requireNotContains(contentView, "finishOnboarding(tab: \"settings\", screen: \"sync\")", "Final onboarding Start action must not chain into sync settings.")
try requireNotContains(contentView, "badge: hasPaidDeviceSync ? \"Linked\" : (premiumManager.isPremium ? \"Link\" : \"$99/yr\")", "Onboarding must not use vague link badges for Mac/iPhone setup.")
try requireNotContains(contentView, "WhatsApp", "Current onboarding wording/design language must stay limited to Opal and Calm.")

try requireContains(
    mobbinReferences,
    "Onboarding Start Clarity",
    "MOBBIN_REFERENCES.md must record the Mobbin-backed onboarding start clarity pass."
)
try requireContains(
    mobbinReferences,
    "Onboarding Start Not Ready Copy",
    "MOBBIN_REFERENCES.md must record the Mobbin-backed onboarding Start-not-ready cleanup."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254",
    "Mobbin references must cite the inspected Opal setup completion flow."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245",
    "Mobbin references must cite the inspected Calm onboarding flow."
)

try requireContains(developmentStatus, "Onboarding Start Clarity", "DEVELOPMENT_STATUS.md must record the onboarding start clarity pass.")
try requireContains(designQA, "Onboarding Start Clarity", "DESIGN_QA.md must record the onboarding start clarity pass.")
try requireContains(physicalQA, "Onboarding Start Clarity", "PHYSICAL_DEVICE_QA.md must record the physical proof boundary for this pass.")
try requireContains(developmentStatus, "Onboarding Start Not Ready Copy", "DEVELOPMENT_STATUS.md must record the onboarding Start-not-ready cleanup.")
try requireContains(designQA, "Onboarding Start Not Ready Copy", "DESIGN_QA.md must record the onboarding Start-not-ready cleanup.")
try requireContains(physicalQA, "Onboarding Start Not Ready Copy", "PHYSICAL_DEVICE_QA.md must record the physical proof boundary for the Start-not-ready cleanup.")

print("Onboarding start clarity verified: first-run setup says on/set up/start, not ready/link, and Mobbin-backed proof boundaries are recorded.")
