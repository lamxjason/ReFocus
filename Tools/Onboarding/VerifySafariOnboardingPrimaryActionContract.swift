import Foundation

enum SafariOnboardingPrimaryActionError: Error, CustomStringConvertible {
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
        throw SafariOnboardingPrimaryActionError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SafariOnboardingPrimaryActionError.missingContract(message)
    }
}

func slice(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw SafariOnboardingPrimaryActionError.missingContract("Missing start marker: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw SafariOnboardingPrimaryActionError.missingContract("Missing end marker after \(startMarker): \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/safari-onboarding-primary-action-20260618/ios-onboarding-safari-primary.png"

    let safariActions = try slice(
        contentView,
        from: "} actions: {\n            if contentBlocker.isEnabled {",
        to: "        }\n        .onAppear {\n            contentBlocker.checkBlockerStatus()"
    )

    try require(
        safariActions.contains("if contentBlocker.isEnabled") &&
            safariActions.contains("Text(\"Continue\")") &&
            safariActions.contains(".buttonStyle(.primary)") &&
            safariActions.range(of: "if contentBlocker.isEnabled")!.lowerBound < safariActions.range(of: ".buttonStyle(.primary)")!.lowerBound,
        "Safari enabled onboarding must render Continue as the primary action, not a text-style link."
    )

    try require(
        contentView.contains("ForEach(Array(WebsitePresetPack.starterPacks.prefix(3)))") &&
            contentView.contains("Choose a starter list. Edit anytime."),
        "Safari onboarding must keep the first-run starter list short enough that the primary action remains clear."
    )

    try require(
        safariActions.contains("Open Settings") &&
            safariActions.contains("else {") &&
            safariActions.contains("DesignSystem.Colors.textMuted"),
        "Safari disabled onboarding must keep Open Settings primary and Skip for now as a quiet fallback."
    )

    try require(
        developmentStatus.contains("Safari Onboarding Primary Action") &&
            developmentStatus.contains("VerifySafariOnboardingPrimaryActionContract.swift") &&
            developmentStatus.contains(screenshotPath) &&
            !developmentStatus.contains("| Safari Onboarding Primary Action | 🔄"),
        "DEVELOPMENT_STATUS.md must record the Safari onboarding primary-action pass."
    )

    try require(
        designQA.contains("Safari Onboarding Primary Action") &&
            designQA.contains("Opal setup reference") &&
            designQA.contains(screenshotPath),
        "DESIGN_QA.md must record the Safari onboarding primary-action design decision."
    )

    try require(
        physicalQA.contains("Safari Onboarding Primary Action: **passed source/Mobbin/contract/screenshot/build verification; physical runtime proof blocked**") &&
            !physicalQA.contains("Safari Onboarding Primary Action: **source/Mobbin/contract verification in progress"),
        "PHYSICAL_DEVICE_QA.md must record this slice as verified while keeping physical runtime proof blocked."
    )

    try require(
        mobbinReferences.contains("Safari Onboarding Primary Action") &&
            mobbinReferences.contains("https://mobbin.com/screens/502b160e-bd5a-40a5-8445-f1978787f26d"),
        "MOBBIN_REFERENCES.md must record the Mobbin setup reference for the Safari primary action."
    )

    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Safari onboarding primary-action screenshot evidence must exist."
    )

    print("Safari onboarding primary action verified: enabled Safari setup keeps Continue as the visible primary action, while disabled setup keeps Open Settings primary.")
} catch {
    let message = "Safari onboarding primary action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
