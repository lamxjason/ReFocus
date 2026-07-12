import Foundation

enum FocusSavedSitesRouteTimerFirstContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/focus-saved-sites-route-timer-first-20260622/iphone17-focus-saved-sites-after.png"
let beforeScreenshotPath = "scratch/qa/focus-saved-sites-route-timer-first-20260622/iphone17-focus-saved-sites-before.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusSavedSitesRouteTimerFirstContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusSavedSitesRouteTimerFirstContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusSavedSitesRouteTimerFirstContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusSavedSitesRouteTimerFirstContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw FocusSavedSitesRouteTimerFirstContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let macContent = try section(
        contentView,
        from: "struct MacContentView: View",
        to: "struct MacOnboardingView: View"
    )

    let iosSavedSitesCase = try section(
        contentView,
        from: "case \"focus-safari-off\", \"focus-saved-sites\":",
        to: "case \"blocks-saved-sites\""
    )
    let iosTimerRoute = try section(
        contentView,
        from: "private func isTimerFirstFocusRoute(_ route: String?) -> Bool",
        to: "private func isExplicitScheduleRoute"
    )
    let iosSavedPreview = try section(
        contentView,
        from: "private func prepareSavedSitesPreviewForQA()",
        to: "private func prepareSyncSignInRecoveryPreviewForQA()"
    )

    let macSavedSitesCase = try section(
        macContent,
        from: "case \"focus-safari-off\", \"focus-saved-sites\":",
        to: "case \"onboarding\", \"setup\":"
    )
    let macTimerRoute = try section(
        macContent,
        from: "private func isTimerFirstFocusRoute(_ route: String?) -> Bool",
        to: "private func isExplicitScheduleRoute"
    )
    let macSavedPreview = try section(
        macContent,
        from: "private func prepareSavedSitesPreviewForQA()",
        to: "private func prepareSyncSignInRecoveryPreviewForQA()"
    )

    try requireFile(beforeScreenshotPath)
    try requireFile(screenshotPath)

    try require(
        iosSavedSitesCase.contains("prepareSavedSitesPreviewForQA()") &&
            iosSavedSitesCase.contains("focusViewMode = FocusViewMode.timer.rawValue") &&
            iosSavedSitesCase.contains("selectedTab = 0"),
        "iOS saved-site Focus routes must seed saved sites, force Timer, and land on Focus."
    )

    try require(
        iosTimerRoute.contains("\"focus-safari-off\", \"focus-saved-sites\""),
        "iOS route classifier must treat saved-site Focus routes as timer-first, even if Schedule was previously selected."
    )

    try require(
        iosSavedPreview.contains("focusViewMode = FocusViewMode.timer.rawValue") &&
            iosSavedPreview.contains("WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()"),
        "iOS saved-site QA preview must seed the websites and reset Focus to Timer."
    )

    try require(
        macSavedSitesCase.contains("prepareSavedSitesPreviewForQA()") &&
            macSavedSitesCase.contains("focusViewMode = FocusViewMode.timer.rawValue") &&
            macSavedSitesCase.contains("selectedSectionRaw = MacSection.focus.rawValue"),
        "macOS saved-site Focus routes must seed saved sites, force Timer, and land on Focus."
    )

    try require(
        macTimerRoute.contains("\"focus-safari-off\", \"focus-saved-sites\""),
        "macOS route classifier must treat saved-site Focus routes as timer-first, even if Schedule was previously selected."
    )

    try require(
        macSavedPreview.contains("focusViewMode = FocusViewMode.timer.rawValue") &&
            macSavedPreview.contains("WebsiteSyncManager.shared.seedPreviewWebsitesForSyncRecoveryQA()"),
        "macOS saved-site QA preview must seed the websites and reset Focus to Timer."
    )

    try require(
        focusSession.contains("case \"focus-safari-off\", \"focus-saved-sites\":") &&
            focusSession.contains("viewModeString = FocusViewMode.timer.rawValue"),
        "Mounted iOS FocusSessionView must handle saved-site routes as timer-first."
    )

    try require(
        macFocus.contains("case \"focus-safari-off\", \"focus-saved-sites\":") &&
            macFocus.contains("viewModeString = ViewMode.timer.rawValue"),
        "Mounted MacFocusView must handle saved-site routes as timer-first."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Focus Saved Sites Timer-First Route") &&
                ledger.contains("VerifyFocusSavedSitesRouteTimerFirstContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
                ledger.contains("https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5") &&
                ledger.contains("source/build/simulator") &&
                ledger.contains("real Screen Time") &&
                ledger.contains("live Mac/iPhone sync"),
            "All ledgers must record the Mobbin-backed saved-site timer-first route proof and physical/runtime boundary."
        )
    }

    print("Focus saved-sites timer-first route verified: saved-site Focus routes force Timer in app shells and mounted Focus views, with Mobbin and screenshot evidence.")
} catch {
    let message = "Focus saved-sites timer-first route verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
