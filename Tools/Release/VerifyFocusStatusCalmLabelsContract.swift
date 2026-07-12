import Foundation

enum FocusStatusCalmLabelsContractError: Error, CustomStringConvertible {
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
        throw FocusStatusCalmLabelsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStatusCalmLabelsContractError.missingContract(message)
    }
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let combined = [focus, macFocus].joined(separator: "\n")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for label in [
        #"Text("Active now")"#,
        #"Text("Until")"#,
        #"Text("Free time")"#,
        #"Text("Scheduled")"#,
        #"Text("On break")"#,
        #"Text("Paused")"#,
        #"sessionIsStrict ? "Locked" : "Focusing") : "Set""#,
        #"return sessionIsStrict ? "Locked" : "Focusing""#,
        #"return "Set""#
    ] {
        try require(
            combined.contains(label),
            "Focus status labels must use sentence-case copy. Missing: \(label)"
        )
    }

    for label in [
        #"Text("active now")"#,
        #"Text("until")"#,
        #"Text("free time")"#,
        #"Text("scheduled")"#,
        #"Text("on break")"#,
        #"Text("paused")"#,
        #""locked" : "focusing") : "set""#,
        #"return sessionIsStrict ? "locked" : "focusing""#
    ] {
        try require(
            !combined.contains(label),
            "Focus status labels must not keep lower-case strings that depend on uppercase transforms. Unexpected: \(label)"
        )
    }

    try require(
        !combined.contains(".textCase(.uppercase)") &&
            !combined.contains(".tracking(2)") &&
            !combined.contains(".tracking(1.6)") &&
            !combined.contains(".tracking(3)"),
        "Focus status labels must not use uppercase transforms or wide badge tracking."
    )

    try require(
        references.contains("Focus Status Calm Labels") &&
            references.contains("Opal completed-session result") &&
            references.contains("Calm weekly progress") &&
            references.contains("Mobbin MCP auth blocked"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm reference boundary and current Mobbin MCP auth status."
    )

    try require(
        designQA.contains("Focus Status Calm Labels") &&
            designQA.contains("VerifyFocusStatusCalmLabelsContract.swift") &&
            developmentStatus.contains("Focus Status Calm Labels") &&
            developmentStatus.contains("VerifyFocusStatusCalmLabelsContract.swift") &&
            physicalQA.contains("Focus Status Calm Labels"),
        "Design, development, and physical QA ledgers must record the Focus status label pass."
    )

    print("Focus status calm labels verified: iOS and Mac Focus status copy is sentence case without uppercase transforms or wide badge tracking.")
} catch {
    let message = "Focus status calm labels verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
