import Foundation

enum FocusStartSafariSetupGateError: Error, CustomStringConvertible {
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
        throw FocusStartSafariSetupGateError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartSafariSetupGateError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusStartSafariSetupGateError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw FocusStartSafariSetupGateError.missingContract("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second),
          firstRange.lowerBound < secondRange.lowerBound else {
        throw FocusStartSafariSetupGateError.missingContract(message)
    }
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        focus.contains("@StateObject private var contentBlocker = SafariContentBlockerManager.shared") &&
            focus.contains("contentBlocker.checkBlockerStatus()"),
        "FocusSessionView must observe the iOS Safari Content Blocker status on the Start surface."
    )

    try require(
        focus.contains("private var needsSafariWebsiteBlockingSetup: Bool") &&
            focus.contains("!activeSessionWebsiteDomains.isEmpty && (isIOSSimulatorBuild || !contentBlocker.isEnabled)"),
        "Focus Start must compute the saved-websites-but-local-blocker-off state before offering protection."
    )

    try require(
            focus.contains("private var focusStartActionTitle: String") &&
            focus.contains("return \"Turn on Safari\"") &&
            focus.contains("return \"Start Focus\"") &&
            focus.contains("title: focusStartActionTitle"),
        "Focus Start primary action must say Turn on Safari on real iPhones and Start Focus in simulator while saved websites cannot block locally."
    )

    let startFocus = try section(focus, from: "private func startFocusSession(allowEmptyProtection: Bool = false)", to: "private func confirmStartStrict()")
    try requireOrder(
        startFocus,
        "if needsSafariWebsiteBlockingSetup",
        "if isIOSSimulatorBuild",
        "Safari setup must branch into simulator handling before the real-iPhone settings path."
    )
    try requireOrder(
        startFocus,
        "if isIOSSimulatorBuild",
        "performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)",
        "Simulator saved-site previews must start through a named path."
    )
    try requireOrder(
        startFocus,
        "performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)",
        "openSafariWebsiteBlockingSetup()",
        "Real iPhones must still open Safari settings after the simulator bypass."
    )
    try require(
        startFocus.contains("openSafariWebsiteBlockingSetup()") &&
            startFocus.contains("performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)") &&
            startFocus.contains("return"),
        "Focus Start Safari setup branch must start simulator previews but open settings and stop the start on real iPhones."
    )

    let websitePreflight = try section(focus, from: "private var websitePreflightRow: SessionPreflightRow", to: "private var syncPreflightRow: SessionPreflightRow")
    try require(
        websitePreflight.contains("title: \"Safari setup\"") &&
            websitePreflight.contains("Turn on Safari before Focus can block") &&
            websitePreflight.contains("action: openSafariWebsiteBlockingSetup"),
        "Focus preflight must show a simple Safari setup row for saved websites that cannot block yet."
    )

    try require(
            focus.contains("if needsSafariWebsiteBlockingSetup") &&
            focus.contains("return \"Turn on Safari\"") &&
            focus.contains("return \"Start Focus\"") &&
            focus.contains("Websites saved.") &&
            focus.contains("Start Focus anytime.") &&
            focus.contains("title: \"Safari setup\"") &&
            focus.contains("Turn on Safari before Focus can block saved sites.") &&
            focus.contains("Websites saved") &&
            focus.contains("private var shouldShowFocusNoticeAction: Bool") &&
            focus.contains("if needsSafariWebsiteBlockingSetup && isIOSSimulatorBuild") &&
            focus.contains("return false") &&
            focus.contains("private func openSafariWebsiteBlockingSetup()") &&
            focus.contains("UIApplication.openSettingsURLString"),
        "The compact repair strip must keep saved-sites-not-blocking copy plain, avoid a second simulator CTA, start simulator previews, and route real iPhones to iOS Settings."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Focus Start Safari Setup Gate"),
            "Ledgers must record the Focus Start Safari Setup Gate pass."
        )
    }

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
            mobbinReferences.contains("https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02"),
        "Mobbin references must cite the inspected Opal focus setup and Calm session-start screens."
    )

    print("Focus Start Safari setup gate verified: saved websites cannot start as iPhone website protection until Safari blocking is enabled, and simulator copy routes plainly to iPhone proof.")
} catch {
    print("Focus Start Safari setup gate verification failed: \(error)")
    exit(1)
}
