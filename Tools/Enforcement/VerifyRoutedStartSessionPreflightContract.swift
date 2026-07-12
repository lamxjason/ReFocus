import Foundation

enum RoutedStartSessionPreflightError: Error, CustomStringConvertible {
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
        throw RoutedStartSessionPreflightError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RoutedStartSessionPreflightError.missingContract(message)
    }
}

let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    focus.contains("case \"active-session\", \"start-session\":") &&
        focus.contains("startRoutedFocusSession()"),
    "FocusSessionView routed start-session handling must call a preflight-aware route helper."
)

try require(
    focus.contains("private func startRoutedFocusSession()") &&
        focus.contains("guard !isTimerActive else { return }") &&
        focus.contains("startFocusSession()"),
    "Routed starts must reuse startFocusSession so empty-target, strict-mode, and paywall guards still run."
)

try require(
    !focus.contains("case \"active-session\", \"start-session\":\n            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {\n                if !isTimerActive {\n                    performStartSession(isStrict: false)\n                }\n            }"),
    "Routed start-session must not call performStartSession directly and bypass protection preflight."
)

try require(
    macFocus.contains("case \"active-session\", \"start-session\":") &&
        macFocus.contains("startRoutedFocusSession()"),
    "MacFocusView routed start-session handling must call a preflight-aware route helper."
)

try require(
    macFocus.contains("private func startRoutedFocusSession()") &&
        macFocus.contains("guard !isTimerActive else { return }") &&
        macFocus.contains("startFocusSession()"),
    "Mac routed starts must reuse startFocusSession so empty-target, signed-build, strict-mode, and paywall guards still run."
)

try require(
    mobbinReferences.contains("Runtime Proof Test Focus") &&
        mobbinReferences.contains("Start Session Protection Preflight") &&
        mobbinReferences.contains("Run Test Focus"),
    "Mobbin references must connect runtime proof starts to the existing protected-start preflight benchmark."
)

try require(
    designQA.contains("Routed Start Session Preflight") &&
        designQA.contains("startRoutedFocusSession") &&
        designQA.contains("VerifyRoutedStartSessionPreflightContract.swift"),
    "DESIGN_QA.md must record the routed start preflight hardening."
)

try require(
    developmentStatus.contains("Routed Start Session Preflight") &&
        developmentStatus.contains("startRoutedFocusSession") &&
        developmentStatus.contains("VerifyRoutedStartSessionPreflightContract.swift"),
    "DEVELOPMENT_STATUS.md must record the routed start preflight hardening."
)

print("Routed Start Session Preflight verified: start-session routes reuse the visible protected-start guards.")
