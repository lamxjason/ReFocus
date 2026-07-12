import Foundation

enum ContractError: Error, CustomStringConvertible {
    case missing(String)
    case order(String)

    var description: String {
        switch self {
        case .missing(let message), .order(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    guard text.contains(needle) else {
        throw ContractError.missing(message)
    }
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard
        let firstRange = text.range(of: first),
        let secondRange = text.range(of: second),
        firstRange.lowerBound < secondRange.lowerBound
    else {
        throw ContractError.order(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ContractError.missing("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ContractError.missing("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let primaryAction = try section(
        settings,
        from: "private var premiumProtectionPrimaryActionTitle: String",
        to: "private var openOtherDeviceSetupTitle: String"
    )
    let primaryIcon = try section(
        settings,
        from: "private var premiumProtectionPrimaryActionIcon: String",
        to: "private func runPremiumProtectionPrimaryAction()"
    )
    let runPrimaryAction = try section(
        settings,
        from: "private func runPremiumProtectionPrimaryAction()",
        to: "private func openFirstProtectedSetupFromSettings()"
    )
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        settings,
        "private var macBlockingNeedsSignedBuild: Bool",
        "Settings must expose the same runtime signed-build gate as Focus and Websites."
    )
    try requireContains(
        settings,
        "return \"Chrome not blocked\"",
        "Premium setup title must use the same plain cannot-block state as Websites."
    )
    try requireContains(
        settings,
        "return \"Chrome still opens.\"",
        "Premium setup summary must explain the runtime boundary in plain browser language."
    )
    try requireContains(
        primaryAction,
        "if macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "Premium setup primary action must be Set up Mac when saved sites exist but the Mac build cannot block."
    )
    try requireContains(
        primaryIcon,
        "if macBlockingNeedsSignedBuild { return ReFocusIconography.Premium.diagnostics }",
        "Premium setup primary icon must use diagnostics for the signed-build repair state."
    )
    try requireOrder(
        primaryAction,
        "if macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "if !deviceRegistry.hasRecentlySeenOtherDevice { return openOtherDeviceSetupTitle }",
        "Set up Mac must win over cross-device setup once saved websites exist."
    )
    try requireOrder(
        runPrimaryAction,
        "if macBlockingNeedsSignedBuild {\n            refreshProtectionDiagnostics()\n            showingProtectionDiagnostics = true\n            return\n        }",
        "if !deviceRegistry.hasRecentlySeenOtherDevice {",
        "The Settings action must open diagnostics for unsigned Mac builds before routing to paired-device setup."
    )
    try requireContains(
        settings,
        "private var macWebsiteBlockingSetupDetail: String",
        "Settings readiness rows must use a signed-build-aware Mac website blocking detail."
    )
    try requireContains(
        settings,
        "if macBlockingNeedsSignedBuild { return \"Set up\" }",
        "Settings readiness rows must label unsigned/ad-hoc builds as a setup-needed state."
    )
    try requireContains(
        settings,
        "macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on\"",
        "Settings readiness rows must offer Set up Mac or Turn on instead of a fake Refresh-only path."
    )

    try requireContains(developmentStatus, "Settings Mac Signed Build Gate", "DEVELOPMENT_STATUS.md must record the Settings signed-build gate.")
    try requireContains(designQA, "Settings Mac Signed Build Gate", "DESIGN_QA.md must record the Settings signed-build design check.")
    try requireContains(physicalQA, "Settings Mac Signed Build Gate", "PHYSICAL_DEVICE_QA.md must record the runtime proof boundary.")
    try requireContains(mobbinReferences, "Settings Mac Signed Build Gate", "MOBBIN_REFERENCES.md must record the Mobbin references for this repair.")

    print("Settings Mac signed-build gate verified: saved websites cannot route through sync/device actions before Set up Mac when the running Mac build lacks website-blocking entitlements.")
} catch {
    let message = "Settings Mac signed-build gate verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
