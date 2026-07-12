import Foundation

enum MacFocusSetupContinuesToStartContractError: Error, CustomStringConvertible {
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
        throw MacFocusSetupContinuesToStartContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusSetupContinuesToStartContractError.missingContract(message)
    }
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        macFocus.contains("private func requestMacWebsiteBlockingSetup(startFocusAfterSetup: Bool = false)") &&
            macFocus.contains("await turnOnMacWebsiteBlockingFromFocus(startFocusAfterSetup: startFocusAfterSetup)") &&
            macFocus.contains("private func turnOnMacWebsiteBlockingFromFocus(startFocusAfterSetup: Bool = false) async"),
        "Mac Focus website setup must carry whether the user asked to start Focus after setup."
    )

    try require(
        macFocus.contains("} else if startFocusAfterSetup {\n            DispatchQueue.main.async {\n                startFocusSession()\n            }\n        }"),
        "After macOS accepts website setup from a Start action, Mac Focus must continue into the guarded Start Focus path."
    )

    try require(
        macFocus.components(separatedBy: "requestMacWebsiteBlockingSetup(startFocusAfterSetup: true)").count - 1 >= 2,
        "Both the primary Start button and routed Start Focus path must request setup-and-start when Mac website blocking is not ready."
    )

    try require(
        !macFocus.contains("if !allowEmptyProtection && needsMacWebsiteBlockingSetup {\n            requestMacWebsiteBlockingSetup()\n            return\n        }"),
        "The routed Start Focus path must not stop after setup without starting the session."
    )

    try require(
        macFocus.contains("action: networkManager.isEnabled ? refreshMacWebsiteProtectionStatus : { requestMacWebsiteBlockingSetup() }") &&
            macFocus.contains("action: { requestMacWebsiteBlockingSetup() }"),
        "The setup-only rows must remain available without surprise-starting Focus."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Mac Focus Setup Continues To Start"),
            "Status, design, Mobbin, and physical QA ledgers must record the Mac Focus setup-and-start fix."
        )
    }

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918") &&
            mobbinReferences.contains("https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390") &&
            mobbinReferences.contains("https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862"),
        "Mobbin references must cite the Opal setup-before-start screens used for this fix."
    )

    print("Mac Focus setup-and-start verified: signed Mac website setup can continue into Start Focus, while setup-only repair rows remain calm.")
} catch {
    let message = "Mac Focus setup-and-start verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
