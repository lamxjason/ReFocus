import Foundation

enum MacOnboardingQASnapshotRoutingContractError: Error, CustomStringConvertible {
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
        throw MacOnboardingQASnapshotRoutingContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacOnboardingQASnapshotRoutingContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let app = try source("ReFocus/App/ReFocusApp.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let design = try source("DESIGN.md")

    try requireContains(app, "private static func macOnboardingSnapshotRoute(", "Mac QA snapshot routing must map live first-run routes.")
    try requireContains(app, "MacOnboardingView(", "Mac first-run snapshots must render MacOnboardingView.")
    try requireContains(app, "return .blockers", "Mac QA leftover tour/account routes must not invent a leftover walk.")
    try requireContains(app, "return .permission", "Mac QA permission stays a live first-run route.")
    try requireNotContains(app, "onboarding-promise", "Leftover tour QA alias stays deleted.")
    try requireNotContains(app, "onboarding-ready", "Leftover ready QA alias stays deleted.")
    try requireNotContains(app, "onboarding-sync", "Leftover account/sync QA alias stays deleted.")
    try requireNotContains(contentView, "onboarding-promise", "ContentView leftover tour QA alias stays deleted.")
    try requireNotContains(contentView, "onboarding-ready", "ContentView leftover ready QA alias stays deleted.")
    try requireNotContains(contentView, "onboarding-sync", "ContentView leftover account/sync QA alias stays deleted.")
    try requireContains(design, "Leftover tour and account QA aliases stay deleted.", "DESIGN.md must lock leftover tour/account aliases gone.")

    print("Mac onboarding QA snapshot routing verified: leftover tour/account/ready aliases stay deleted; live blockers/permission stay.")
} catch {
    let message = "Mac onboarding QA snapshot routing verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
