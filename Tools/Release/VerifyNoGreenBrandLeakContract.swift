import Foundation

enum NoGreenBrandLeakContractError: Error, CustomStringConvertible {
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
        throw NoGreenBrandLeakContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NoGreenBrandLeakContractError.missingContract(message)
    }
}

func requireNoBrandGreen(in text: String, file: String) throws {
    let banned = [
        "Color.green",
        "Color.mint",
        "63F0C4",
        "5EF2C4",
        "16BFD2",
        "13BFD2",
        "A7FFE3",
        "A8FFE5",
        "10B981",
        "34D399",
        "6EE7B7",
        "14B8A6",
        "5EEAD4",
        "99F6E4",
        "2F80ED",
        "102015",
        "132016",
        "18281A",
        "1B2A1D",
        "20351F",
        "23351F",
        "2A3A26",
        "5B6F3A",
        "94A96A",
        "A7C77B",
        "BFE98A",
        "C8F36B",
        "C9F27A",
        "DDF5C7"
    ]

    for token in banned {
        try require(!text.contains(token), "\(file) must not use \(token) as visible product chrome.")
    }
}

func requireNoOffBrandProtectionOverlayColor(in text: String, file: String) throws {
    let banned = [
        "2D1B4E",
        "4A2C6A",
        "1A5276",
        "2C8B9E",
        "1A2744"
    ]

    for token in banned {
        try require(!text.contains(token), "\(file) must not use the old saturated protection overlay color \(token).")
    }
}

func requireNoForcedDarkShell(in text: String, file: String) throws {
    try require(
        !text.contains(".preferredColorScheme(.dark)"),
        "\(file) must not force the rejected dark shell over the paper/ink brand system."
    )
}

do {
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let richGradients = try source("ReFocus/DesignSystem/RichGradients.swift")
    let focusMode = try source("ReFocus/Core/Models/FocusMode.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let sessionReview = try source("ReFocus/Features/Timer/SessionReviewView.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let premiumPaywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let regretOverlay = try source("ReFocus/Features/RegretPrevention/RegretPreventionView.swift")
    let regretSettings = try source("ReFocus/Features/RegretPrevention/RegretWindowsSettingsView.swift")
    let emergencyExit = try source("ReFocus/Features/HardMode/EmergencyExitView.swift")
    let hardModeSettings = try source("ReFocus/Features/HardMode/HardModeSettingsView.swift")
    let accentColorAsset = try source("ReFocus/Assets.xcassets/AccentColor.colorset/Contents.json")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
            designSystem.contains("static let background = Color(hex: \"F6F7FB\")") &&
            designSystem.contains("static let brand = Color(hex: \"101114\")") &&
            designSystem.contains("static let accent = Color(hex: \"101114\")") &&
            designSystem.contains("static let info = Color(hex: \"626874\")") &&
            designSystem.contains("static let accentGradient = LinearGradient(\n            colors: [Color(hex: \"101114\"), Color(hex: \"343842\")]") &&
            designSystem.contains("static let success = positive") &&
            designSystem.contains("static let positive = brand") &&
            !designSystem.contains("static let accent = Color(hex: \"FFFFFF\")") &&
            !designSystem.contains("86A8FF") &&
            !designSystem.contains("D9E5FF"),
        "DesignSystem must keep pale paper, ink actions, and one quiet steel sync/proof signal while avoiding green, olive, or generic-blue product chrome."
    )
    try require(
        websites.contains("prompt: Text(\"website.com\")") &&
            websites.contains(".foregroundStyle(DesignSystem.Colors.textSecondary)") &&
            websites.contains(".background(DesignSystem.Colors.backgroundElevated.opacity(0.94))"),
        "Website add field must keep a readable explicit prompt instead of a nearly invisible system placeholder."
    )

    try requireNoBrandGreen(in: designSystem, file: "DesignSystem.swift")
    try requireNoBrandGreen(in: richGradients, file: "RichGradients.swift")
    try requireNoBrandGreen(in: contentView, file: "ContentView.swift")
    try requireNoBrandGreen(in: scheduleEditor, file: "ScheduleEditorView.swift")
    try requireNoBrandGreen(in: sessionReview, file: "SessionReviewView.swift")
    try requireNoBrandGreen(in: focusSession, file: "FocusSessionView.swift")
    try requireNoBrandGreen(in: macFocus, file: "MacFocusView.swift")
    try requireNoBrandGreen(in: macWebsites, file: "MacWebsitesView.swift")
    try requireNoBrandGreen(in: websites, file: "WebsiteListView.swift")
    try requireNoBrandGreen(in: premiumPaywall, file: "PremiumPaywallView.swift")
    try requireNoBrandGreen(in: regretOverlay, file: "RegretPreventionView.swift")
    try requireNoBrandGreen(in: regretSettings, file: "RegretWindowsSettingsView.swift")
    try requireNoBrandGreen(in: emergencyExit, file: "EmergencyExitView.swift")
    try requireNoBrandGreen(in: hardModeSettings, file: "HardModeSettingsView.swift")
    try requireNoOffBrandProtectionOverlayColor(in: premiumPaywall, file: "PremiumPaywallView.swift")
    try requireNoOffBrandProtectionOverlayColor(in: regretOverlay, file: "RegretPreventionView.swift")
    try requireNoOffBrandProtectionOverlayColor(in: regretSettings, file: "RegretWindowsSettingsView.swift")
    try requireNoOffBrandProtectionOverlayColor(in: emergencyExit, file: "EmergencyExitView.swift")
    try requireNoForcedDarkShell(in: contentView, file: "ContentView.swift")
    try requireNoForcedDarkShell(in: scheduleEditor, file: "ScheduleEditorView.swift")
    try requireNoForcedDarkShell(in: sessionReview, file: "SessionReviewView.swift")
    try requireNoForcedDarkShell(in: regretSettings, file: "RegretWindowsSettingsView.swift")
    try requireNoForcedDarkShell(in: hardModeSettings, file: "HardModeSettingsView.swift")
    try require(
        contentView.contains(".preferredColorScheme(.light)") &&
            scheduleEditor.contains(".preferredColorScheme(.light)") &&
            sessionReview.contains(".preferredColorScheme(.light)") &&
            regretSettings.contains(".preferredColorScheme(.light)") &&
            hardModeSettings.contains(".preferredColorScheme(.light)"),
        "Main app, focus subflows, guard times, and strict-mode settings must explicitly use the paper shell instead of the rejected dark shell."
    )
    try require(
        regretOverlay.contains("DesignSystem.Colors.background") &&
            regretOverlay.contains("DesignSystem.Colors.backgroundSubtle") &&
            regretOverlay.contains("DesignSystem.Colors.backgroundCardHover.opacity(0.42)") &&
            regretOverlay.contains("private var protectionColor: Color {\n        DesignSystem.Colors.accentMuted") &&
            !regretSettings.contains("RichGradients.ink") &&
            !regretSettings.contains("RichGradients.midnight") &&
            regretSettings.contains("DesignSystem.Colors.backgroundCardHover.opacity(0.58)") &&
            regretSettings.contains("DesignSystem.Colors.accentMuted.opacity(0.10)") &&
            regretSettings.contains(".fill(DesignSystem.Colors.backgroundCard)") &&
            regretSettings.contains(".tint(DesignSystem.Colors.accent)") &&
            emergencyExit.contains("DesignSystem.Colors.background,\n                    DesignSystem.Colors.backgroundSubtle"),
        "Protection overlays and Regret Prevention setup must use the same graphite/paper/stone palette as the rest of the app."
    )
    try require(
        !premiumPaywall.contains("PremiumFeatureRow(") &&
            !premiumPaywall.contains("GradientFeatureRow(") &&
            !premiumPaywall.contains("gradient: RichGradients."),
        "Premium paywall must not keep old feature-card or named-gradient marketing components in the unpaid first path."
    )
    try require(
        accentColorAsset.contains("\"red\" : \"0.063\"") &&
            accentColorAsset.contains("\"green\" : \"0.067\"") &&
            accentColorAsset.contains("\"blue\" : \"0.078\""),
        "AccentColor asset must use the same ink action color as DesignSystem.Colors.accent."
    )
    try require(
        !accentColorAsset.contains("\"red\" : \"0.000\"") &&
            !accentColorAsset.contains("\"green\" : \"0.808\"") &&
            !accentColorAsset.contains("\"blue\" : \"0.820\""),
        "AccentColor asset must not keep the old green/cyan system accent."
    )

    try require(
        focusMode.contains("case .violet: return \"F7F8FA\"") &&
            focusMode.contains("case .amber: return \"F7F8FA\"") &&
            focusMode.contains("case .rose: return \"F7F8FA\"") &&
            focusMode.contains("case .aurora: return \"F7F8FA\"") &&
            focusMode.contains("case .violet: return \"A8ADB7\"") &&
            focusMode.contains("case .amber: return \"A8ADB7\"") &&
            focusMode.contains("case .rose: return \"A8ADB7\"") &&
            focusMode.contains("case .aurora: return \"A8ADB7\"") &&
            focusMode.contains("color: String = \"F7F8FA\"") &&
            !focusMode.contains("F2ECE1") &&
            !focusMode.contains("BEB7AA") &&
            !focusMode.contains("D9E5FF") &&
            focusMode.contains("case \"10B981\", \"34D399\", \"6EE7B7\": return .slate") &&
            focusMode.contains("case \"14B8A6\", \"5EEAD4\", \"99F6E4\", \"06B6D4\": return .ocean"),
        "ThemeGradient must collapse old saturated values into the neutral ReFocus mode palette."
    )

    try require(
        macFocus.contains(".tint(DesignSystem.Colors.accent)") &&
            macFocus.contains("private var modeColor: Color {\n        if scheduleManager.isOnBreak {\n            return DesignSystem.Colors.caution\n        }\n        return DesignSystem.Colors.brand") &&
            macFocus.contains("private var scheduleAccentColor: Color {\n        DesignSystem.Colors.brand\n    }") &&
            focusSession.contains("private var scheduleAccentColor: Color {\n        DesignSystem.Colors.brand\n    }"),
        "Focus screens must keep app chrome ink-action based while avoiding mode, schedule, or generic blue repainting."
    )

    try require(
        scheduleList.contains("private var pageAccentColor: Color {\n        DesignSystem.Colors.accent") &&
            scheduleList.contains("Text(\"Add\")") &&
            scheduleList.contains("Text(automationOverviewTitle)") &&
            scheduleList.contains("No schedule yet") &&
            scheduleList.contains("Text(scheduleManager.activeSchedule == nil ? \"Off\" : \"On\")") &&
            focusSession.contains(".fill(DesignSystem.Colors.accent)\n                    .frame(width: segmentWidth)") &&
            focusSession.contains("viewMode == mode ? DesignSystem.Colors.background : DesignSystem.Colors.textSecondary") &&
            focusSession.contains("private var selectedScheduleDetail: String") &&
            focusSession.contains("Text(selectedScheduleDetail)") &&
            focusSession.contains("Text(\"Manage\")") &&
            macFocus.contains(".fill(DesignSystem.Colors.accent)\n                    .frame(width: segmentWidth)") &&
            macFocus.contains("viewMode == mode ? DesignSystem.Colors.background : DesignSystem.Colors.textSecondary") &&
            macFocus.contains("Text(selectedScheduleSummary)") &&
            macFocus.contains("Text(\"Manage\")"),
        "Schedule and routine controls must use ink selected toggles plus one selected schedule row instead of pale brand-green fills, generic-blue fills, or chip parades."
    )

    try require(
            designQA.contains("No-Green Brand Reset") &&
            designQA.contains("Ink-Action No-Green Brand Lock") &&
            designQA.contains("Paper Shell No-Green Reset") &&
            designQA.contains("forced dark") &&
            designQA.contains("0.0000%` saturated green") &&
            designQA.contains("Paper-Blue Brand Reset") &&
            designQA.contains("VerifyNoGreenBrandLeakContract.swift") &&
            developmentStatus.contains("No-Green Brand Reset") &&
            developmentStatus.contains("Ink-Action No-Green Brand Lock") &&
            developmentStatus.contains("Paper Shell No-Green Reset") &&
            developmentStatus.contains("/tmp/refocus-dd-ink-action-ios") &&
            developmentStatus.contains("Paper-Blue Brand Reset") &&
            developmentStatus.contains("VerifyNoGreenBrandLeakContract.swift") &&
            developmentStatus.contains("VerifyBlackWhiteRoutineSimplicityContract.swift") &&
            mobbinReferences.contains("No-Green Brand Reset") &&
            mobbinReferences.contains("Ink-Action No-Green Brand Lock") &&
            mobbinReferences.contains("Paper Shell No-Green Reset") &&
            mobbinReferences.contains("Paper-Blue Brand Reset") &&
            mobbinReferences.contains("Black-White Routine Simplicity") &&
            mobbinReferences.contains("Opal") &&
            mobbinReferences.contains("Calm") &&
            mobbinReferences.contains("Current design reference rule: new wording and design-language passes use Opal and Calm only."),
        "Ledgers must record the no-green reset, Opal/Calm Mobbin references, and verifier."
    )

    print("No-green brand leak verified: product chrome stays paper/ink with blue reserved for sync proof, no forced dark shells, and old saturated mode values are muted.")
} catch {
    let message = "No-green brand leak verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
