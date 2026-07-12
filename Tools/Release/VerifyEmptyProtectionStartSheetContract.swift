import Foundation

enum EmptyProtectionStartSheetContractError: Error, CustomStringConvertible {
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
        throw EmptyProtectionStartSheetContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw EmptyProtectionStartSheetContractError.missingContract(message)
    }
}

func markdownSection(_ source: String, header: String) throws -> String {
    guard let start = source.range(of: header) else {
        throw EmptyProtectionStartSheetContractError.missingContract("Missing markdown section: \(header)")
    }

    let remaining = source[start.upperBound..<source.endIndex]
    if let next = remaining.range(of: "\n## ") {
        return String(source[start.lowerBound..<next.lowerBound])
    }

    return String(source[start.lowerBound..<source.endIndex])
}

func run() throws {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let sheetSection = try markdownSection(mobbinReferences, header: "## 2026-06-26: Focus Start Opal Calm Single Action")
    let screenshotPath = "scratch/qa/focus-active-value-loop-20260617/after/ios-active-session.png"

    try require(
            focus.contains("struct EmptyProtectionStartSheet: View") &&
            focus.contains("Text(\"Nothing will block yet\")") &&
            focus.contains("Text(\"Start a timer, or choose sites and apps first.\")") &&
            focus.contains("Button(\"Choose what to block\", action: onSetBlockers)") &&
            focus.contains("Button(\"Timer only\", action: onStartWithoutBlocking)") &&
            focus.contains("Button(\"Not now\", action: onCancel)") &&
            !focus.contains("Text(\"Saved sites can sync. Apps stay local.\")") &&
            !focus.contains("protectionScopeRow(") &&
            !focus.contains("Text(\"Add websites first if you want ReFocus to block distractions.\")"),
        "The empty protection sheet must stay plain, action-led, and free of sync/scope explainer rows."
    )

    try require(
            focus.contains(".sheet(isPresented: $showingEmptyProtectionWarning, onDismiss: cancelEmptyProtectionStart)") &&
            focus.contains("private var localAppsProtectionLabel: String") &&
            focus.contains("return \"iPhone only\"") &&
            focus.contains("private func openEmptyProtectionBlockerSetup()") &&
            focus.contains("private func startWithoutProtection()") &&
            focus.contains("private func cancelEmptyProtectionStart()") &&
            !focus.contains("localAppsLabel: localAppsProtectionLabel") &&
            !focus.contains(".confirmationDialog(\n            \"Start without blocking?\""),
        "iOS Focus must present the branded sheet and keep blocker setup / start-without-blocking / cancel behavior explicit."
    )

    try require(
            macFocus.contains(".sheet(isPresented: $showingEmptyProtectionWarning, onDismiss: cancelEmptyProtectionStart)") &&
            macFocus.contains("EmptyProtectionStartSheet(") &&
            macFocus.contains("private func openEmptyProtectionBlockerSetup()") &&
            macFocus.contains("blockingEditorTab = .apps") &&
            macFocus.contains("private func startWithoutProtection()") &&
            macFocus.contains("private func cancelEmptyProtectionStart()") &&
            !macFocus.contains("localAppsLabel: \"Mac apps\"") &&
            !macFocus.contains(".confirmationDialog(\n            \"Start without blocking?\""),
        "macOS Focus must use the same branded empty-protection sheet and open the Websites editor from the primary action."
    )

    try require(
        sheetSection.contains("[Focus session](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)") &&
            sheetSection.contains("[Block setup](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)") &&
            sheetSection.contains("[Session start](https://mobbin.com/screens/6c398958-ef13-4273-be7b-4fc10e95d447)") &&
            sheetSection.contains("Nothing will block yet"),
        "MOBBIN_REFERENCES.md must record the current Opal/Calm references for the empty-protection sheet."
    )

    try require(
        designQA.contains("Empty Protection Start Sheet") &&
            designQA.contains(screenshotPath) &&
            designQA.contains("VerifyEmptyProtectionStartSheetContract.swift"),
        "DESIGN_QA.md must record the empty-protection sheet screenshot and verifier."
    )

    try require(
        developmentStatus.contains("Empty Protection Start Sheet") &&
            developmentStatus.contains("VerifyEmptyProtectionStartSheetContract.swift") &&
            developmentStatus.contains(screenshotPath),
        "DEVELOPMENT_STATUS.md must record the empty-protection sheet pass."
    )

    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Missing prior iOS empty-protection sheet screenshot evidence at \(screenshotPath)."
    )

    try require(
        physicalQA.contains("Empty Protection Start Sheet") &&
            physicalQA.contains("does **not** prove real Screen Time shields") &&
            physicalQA.contains("live Mac/iPhone runtime sync"),
        "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary for this UI slice."
    )

    print("Empty protection start sheet verified: iOS and macOS use a branded no-icon sheet, lead with the empty state, and avoid sync/scope explainer rows.")
}

do {
    try run()
} catch {
    let message = "Empty protection start sheet verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
