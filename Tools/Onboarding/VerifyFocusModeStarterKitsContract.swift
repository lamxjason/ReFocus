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

    try require(
        !focusMode.contains("struct FocusModeStarterKit") &&
            !focusMode.contains("static let starterKits") &&
            !focusMode.contains("deep-work-sprint") &&
            !focusMode.contains("study-guard") &&
            !focusMode.contains("social-reset") &&
            !focusMode.contains("admin-sweep"),
        "FocusMode must not keep starter-kit packs. Defaults plus New routine are the add path."
    )

    try require(
        focusModesView.contains("private var savedRoutinesSection: some View") &&
            !focusModesView.contains("Text(\"Saved\")") &&
            !focusModesView.contains("FocusModeStarterKit") &&
            !focusModesView.contains("starterRoutineKitsSection") &&
            !focusModesView.contains("Starter routines") &&
            !focusModesView.contains("Pick one. Edit later.") &&
            !focusModesView.contains("applyStarterKit") &&
            !focusModesView.contains("Routine ready") &&
            !focusModesView.contains("shouldLeadWithStarterRoutines"),
        "Routines must be the saved list plus New. No pack gallery or ready handoff."
    )

    print("Focus mode starter kits verified: packs are gone; Routines is saved list plus New.")
}

do {
    try run()
} catch {
    let message = "Focus mode starter kits verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
