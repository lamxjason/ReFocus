import Foundation

enum BlackWhiteRoutineSimplicityError: Error, CustomStringConvertible {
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
        throw BlackWhiteRoutineSimplicityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlackWhiteRoutineSimplicityError.violation(message)
    }
}

do {
    let focusMode = try source("ReFocus/Core/Models/FocusMode.swift")
    let focusModesView = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let noGreenVerifier = try source("Tools/Release/VerifyNoGreenBrandLeakContract.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for banned in ["F2ECE1", "BEB7AA", "E8DDD3", "B7B2A8"] {
        try require(!focusMode.contains(banned), "FocusMode must not keep warm cream/stone token \(banned) in routine metadata.")
        try require(!focusModesView.contains(banned), "FocusModesView must not render warm cream/stone token \(banned).")
    }

    try require(
        focusMode.contains("color: String = \"F7F8FA\"") &&
            focusMode.contains("case .violet: return \"F7F8FA\"") &&
            focusMode.contains("case .aurora: return \"F7F8FA\"") &&
            focusMode.contains("case .violet: return \"A8ADB7\"") &&
            focusMode.contains("case .aurora: return \"A8ADB7\""),
        "Routine defaults and ThemeGradient values must collapse to the paper/ink/blue brand palette."
    )

    try require(
        focusModesView.contains("private var pageAccentColor: Color {\n        DesignSystem.Colors.accent\n    }") &&
            !focusModesView.contains("return selected.primaryColor"),
        "Focus Modes chrome must not repaint itself from the selected routine."
    )

    try require(
        !focusModesView.contains("Text(\"COLOR\")") &&
            !focusModesView.contains("gradientButton(gradient)") &&
            !focusModesView.contains("private func gradientButton") &&
            !focusModesView.contains("ForEach(ThemeGradient.allCases"),
        "Routine editing must remove the visible color picker; it adds noise without helping people block."
    )

	    try require(
	        focusModesView.contains("Text(\"Routines\")") &&
	            focusModesView.contains("Text(\"Reuse a setup.\")") &&
	            focusModesView.contains("private var savedRoutinesSection: some View") &&
	            focusModesView.contains("Text(\"Saved\")") &&
	            focusModesView.contains("Text(\"Starter routines\")") &&
	            focusModesView.contains("Text(\"Pick one. Edit later.\")") &&
	            focusModesView.contains("existingMode == nil ? \"Add\" : (isSelectedKit ? \"On\" : \"Use\")") &&
	            focusModesView.contains("starterKitMetadata(kit)") &&
	            focusModesView.contains("No sites yet") &&
	            !focusModesView.contains("No blocklist yet") &&
	            !focusModesView.contains("Label(\"Strict\", systemImage: \"lock.fill\")") &&
	            !focusModesView.contains("modeOverviewCard") &&
	            !focusModesView.contains("Text(\"ROUTINE LIBRARY\")"),
	        "Routine list copy and layout must be short and friendly: saved routines first, starter routines second, no duplicate overview card, no technical blocklist copy, and no yellow strict badges."
	    )

	    try require(
	        focusModesView.contains(".foregroundStyle(DesignSystem.Colors.background)") &&
	            focusModesView.contains(".fill(DesignSystem.Colors.brand)") &&
	            focusModesView.contains("HStack(alignment: .center, spacing: DesignSystem.Spacing.sm)") &&
	            focusModesView.contains(".font(.system(size: 11, weight: .medium))") &&
	            !focusModesView.contains("Text(kit.subtitle)") &&
	            focusModesView.contains(".accessibilityLabel(\"\\(starterKitActionTitle(existingMode: existingMode, isSelectedKit: isSelectedKit)) \\(kit.title)\")") &&
	            !focusModesView.contains(".buttonStyle(.borderedProminent)\n            .controlSize(.small)\n            .tint(kitColor)") &&
	            !focusModesView.contains("rowActionButton(systemName: \"doc.on.doc\""),
	        "Starter routine rows must stay compact, with readable paper text on the ink action pill instead of repeated blue or blank white-on-white controls."
	    )

    try require(
        noGreenVerifier.contains("VerifyBlackWhiteRoutineSimplicityContract.swift") &&
            noGreenVerifier.contains("F7F8FA") &&
            noGreenVerifier.contains("A8ADB7") &&
            !noGreenVerifier.contains("case .violet: return \"F2ECE1\"") &&
            !noGreenVerifier.contains("case .violet: return \"BEB7AA\""),
        "The older no-green verifier must be updated to guard the new black-white routine reset."
    )

    try require(
        mobbinReferences.contains("Black-White Routine Simplicity") &&
            mobbinReferences.contains("Routine First-Scan Simplicity") &&
            mobbinReferences.contains("https://mobbin.com/screens/c533bc4b-e477-453b-bf9d-f2ac69c000e3") &&
            mobbinReferences.contains("https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1") &&
            mobbinReferences.contains("https://mobbin.com/screens/1daf8541-8410-4ffa-965a-7a50a4b435ea") &&
            mobbinReferences.contains("https://mobbin.com/screens/bf19f903-f76a-478b-be4f-68647da10406") &&
            designQA.contains("Black-White Routine Simplicity") &&
            designQA.contains("Routine First-Scan Simplicity") &&
            designQA.contains("/Users/jasonlam/Documents/Re:Focus/scratch/qa/routine-first-scan-simplicity-20260617/ios-routines-final.png") &&
            developmentStatus.contains("Black-White Routine Simplicity") &&
            developmentStatus.contains("Routine First-Scan Simplicity") &&
            developmentStatus.contains("/tmp/refocus-dd-routine-firstscan-ios") &&
            developmentStatus.contains("/tmp/refocus-dd-routine-firstscan-macos"),
        "Ledgers must record both routine simplification passes, the fresh Mobbin references, the final first-scan screenshot, and the build proof paths."
    )

    print("Black-white routine simplicity verified: routine screens use one brand accent, no cream swatches, and shorter preset copy.")
} catch {
    let message = "Black-white routine simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
