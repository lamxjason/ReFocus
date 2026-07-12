import Foundation

enum FocusModeStarterKitsVerificationError: Error, CustomStringConvertible {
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
        throw FocusModeStarterKitsVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusModeStarterKitsVerificationError.missingContract(message)
    }
}

func run() throws {
    let focusMode = try source("ReFocus/Core/Models/FocusMode.swift")
    let focusModesView = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        focusMode.contains("struct FocusModeStarterKit: Identifiable, Hashable") &&
            focusMode.contains("static let starterKits: [FocusModeStarterKit]") &&
            focusMode.contains("title: \"Deep work\"") &&
            focusMode.contains("title: \"Study\"") &&
            focusMode.contains("title: \"Social\"") &&
            focusMode.contains("title: \"Admin\"") &&
            !focusMode.contains("Deep Work Sprint") &&
            !focusMode.contains("Study Guard") &&
            !focusMode.contains("Social Reset") &&
            !focusMode.contains("Admin Sweep") &&
            focusMode.contains("youtube.com") &&
            focusMode.contains("instagram.com") &&
            focusMode.contains("amazon.com"),
        "FocusMode must define short outcome-named starter kits with real website domains."
    )

    try require(
        focusMode.contains("func makeMode() -> FocusMode") &&
            focusMode.contains("themeGradient.primaryHex") &&
            focusMode.contains("websiteDomains: websiteDomains") &&
            focusMode.contains("isStrictMode: isStrictMode"),
        "Starter kits must convert into real FocusMode values with duration, gradient, strictness, and website policy."
    )

    try require(
        focusModesView.contains("@State private var recentlyAppliedStarterKit: FocusModeStarterKit?") &&
            focusModesView.contains("@State private var recentlyAppliedStarterModeId: UUID?"),
        "FocusModesView must track the just-created starter kit so setup has a handoff state."
    )

    try require(
        focusModesView.contains("private var savedRoutinesSection: some View") &&
            focusModesView.contains("Text(\"Saved\")") &&
            focusModesView.contains("private var starterRoutineKitsSection: some View") &&
            focusModesView.contains("Starter routines") &&
            focusModesView.contains("Pick one. Edit later.") &&
            focusModesView.contains("ForEach(FocusModeStarterKit.starterKits)") &&
            focusModesView.contains("starterKitCard(") &&
            focusModesView.contains("starterKitMetadata(kit)") &&
            focusModesView.contains(".fill(DesignSystem.Colors.brand)") &&
            !focusModesView.contains("Text(kit.subtitle)") &&
            focusModesView.contains("No sites yet") &&
            !focusModesView.contains("No blocklist yet") &&
            !focusModesView.contains("Label(\"Strict\", systemImage: \"lock.fill\")") &&
            !focusModesView.contains("Text(\"ROUTINE LIBRARY\")") &&
            !focusModesView.contains("modeOverviewCard"),
        "FocusModesView must expose saved routines first, then compact neutral starter rows without duplicate overview chrome, technical blocklist copy, repeated blue action pills, or yellow strict badges."
    )

    try require(
        focusModesView.contains("private func applyStarterKit(_ kit: FocusModeStarterKit)") &&
            focusModesView.contains("modeManager.addMode(mode)") &&
            focusModesView.contains("modeManager.selectMode(mode)") &&
            focusModesView.contains("recentlyAppliedStarterKit = kit") &&
            focusModesView.contains("recentlyAppliedStarterModeId = mode.id"),
        "Applying a starter kit must create and select a real synced focus mode."
    )

    try require(
        focusModesView.contains("private var starterKitAppliedHandoffCard: some View") &&
            focusModesView.contains("Routine ready") &&
            focusModesView.contains("Start Focus") &&
            focusModesView.contains("Edit Routine") &&
            focusModesView.contains("startFocusFromStarterKit()") &&
            focusModesView.contains("editStarterKitRoutine()"),
        "Starter-kit application must end with Start Focus and Edit Routine handoff actions."
    )

    try require(
        focusModesView.contains("ReFocusDeepLinkKey.tab: \"focus\"") &&
            focusModesView.contains("ReFocusDeepLinkKey.screen: \"start-session\""),
        "Start Focus from a starter kit must use the existing guarded focus-start route."
    )

    try require(
        mobbinReferences.contains("Focus Mode Starter Kits") &&
            mobbinReferences.contains("routine templates") &&
            mobbinReferences.contains("template gallery"),
        "Mobbin references must record the focus-mode starter-kit benchmark pass."
    )

    try require(
        designQA.contains("Focus Mode Starter Kits") &&
            designQA.contains("saved routine") &&
            designQA.contains("Start Focus"),
        "Design QA must record the starter-kit interaction decision."
    )

    try require(
        developmentStatus.contains("Focus Mode Starter Kits") &&
            developmentStatus.contains("VerifyFocusModeStarterKitsContract.swift"),
        "Development status must record the starter-kit feature and verifier."
    )

    print("Focus mode starter kits verified: routine templates create real synced focus modes and hand off to start or edit.")
}

do {
    try run()
} catch {
    let message = "Focus mode starter kits verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
