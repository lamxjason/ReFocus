import Foundation

enum HardModeCalmLabelContractError: Error, CustomStringConvertible {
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
        throw HardModeCalmLabelContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw HardModeCalmLabelContractError.missingContract(message)
    }
}

do {
    let settings = try source("ReFocus/Features/HardMode/HardModeSettingsView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for label in [
        #"Text("Plan")"#,
        #"Text("Focus lock")"#,
        #"Text("Lock summary")"#,
        #"Text("Exit history")"#,
        #"title: "Fixed $1.99 exit""#,
        #"detail: "Same purchase every time.""#
    ] {
        try require(
            settings.contains(label),
            "Hard Mode settings must use calm trust labels. Missing: \(label)"
        )
    }

    for label in [
        #"Text("PREMIUM")"#,
        #"Text("MINIMUM COMMITMENT")"#,
        #"Text("COMMITMENT RECEIPT")"#,
        #"Text("EXIT HISTORY")"#,
        #"Fixed $1.99 emergency exit"#,
        #"emergency exit uses the same fixed StoreKit purchase every time."#
    ] {
        try require(
            !settings.contains(label),
            "Hard Mode settings must not use the old severe/generic label. Unexpected: \(label)"
        )
    }

    try require(
        references.contains("Hard Mode Calm Labels") &&
            references.contains("Opal completed-session result") &&
            references.contains("Calm weekly progress") &&
            references.contains("Mobbin MCP auth blocked"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm reference boundary and current Mobbin MCP auth status."
    )

    try require(
        designQA.contains("Hard Mode Calm Labels") &&
            designQA.contains("VerifyHardModeCalmLabelContract.swift") &&
            developmentStatus.contains("Hard Mode Calm Labels") &&
            developmentStatus.contains("VerifyHardModeCalmLabelContract.swift") &&
            physicalQA.contains("Hard Mode Calm Labels"),
        "Design, development, and physical QA ledgers must record the Hard Mode label pass."
    )

    print("Hard Mode calm labels verified: Strict Mode keeps fixed-price trust behavior with calmer plan, lock, summary, and history labels.")
} catch {
    let message = "Hard Mode calm label verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
