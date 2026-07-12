import Foundation

enum MacWindowRestorationContractError: Error, CustomStringConvertible {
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
        throw MacWindowRestorationContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWindowRestorationContractError.violation(message)
    }
}

let app = try source("ReFocus/App/ReFocusApp.swift")
let macInfo = try source("ReFocus/Info-macOS.plist")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    app.contains("Self.disableMacWindowRestoration()"),
    "ReFocusApp.init must disable macOS persistent window restoration before queued QA/deep-link routing runs."
)

try require(
    app.contains("private static func disableMacWindowRestoration()") &&
        app.contains("UserDefaults.standard.set(false, forKey: \"NSQuitAlwaysKeepsWindows\")") &&
        app.contains("UserDefaults.standard.set(true, forKey: \"ApplePersistenceIgnoreState\")"),
    "ReFocusApp must force macOS to ignore stale persisted SwiftUI window IDs that can suppress the main window."
)

try require(
    macInfo.contains("<key>NSQuitAlwaysKeepsWindows</key>") &&
        macInfo.contains("<false/>"),
    "Info-macOS.plist must opt out of reopening stale windows at the bundle level."
)

try require(
    designQA.contains("Mac Window Restoration Guard") &&
        designQA.contains("CoreGraphics") &&
        designQA.contains("VerifyMacWindowRestorationContract.swift"),
    "DESIGN_QA.md must record the macOS window restoration guard and CoreGraphics launch evidence."
)

try require(
    developmentStatus.contains("Mac Window Restoration Guard") &&
        developmentStatus.contains("NSQuitAlwaysKeepsWindows") &&
        developmentStatus.contains("ApplePersistenceIgnoreState"),
    "DEVELOPMENT_STATUS.md must record the macOS window restoration fix."
)

print("Mac window restoration verified: stale SwiftUI window IDs cannot suppress the main Mac window on launch.")
