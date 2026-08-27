import Foundation

enum WebsiteReadyStartFocusCTAContractError: Error, CustomStringConvertible {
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
        throw WebsiteReadyStartFocusCTAContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteReadyStartFocusCTAContractError.missingContract(message)
    }
}

do {
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    for (name, text) in [("iOS Sites", websiteList), ("Mac Sites", macWebsites)] {
        try require(
            !text.contains("websiteTogetherNotice") &&
                !text.contains("syncStatusNotice") &&
                text.contains("websiteCommandHeader") &&
                text.contains("addWebsiteSection"),
            "\(name) must not remount leftover together chrome. Start lives on Focus."
        )
    }

    try require(
        focus.contains("FocusIdleView(") &&
            macFocus.contains("FocusIdleView("),
        "Start Focus must stay on the live idle instrument."
    )

    try require(
        mobbinReferences.contains("Website Ready Start Focus CTA") &&
            mobbinReferences.contains("[Opal focus session setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)") &&
            mobbinReferences.contains("[Brave sync setup](https://mobbin.com/screens/f0a56495-eb02-476d-a864-5e08a29ea1cd)"),
        "MOBBIN_REFERENCES.md must record the ready-state Start Focus CTA references."
    )
    try require(
        designQA.contains("Website ready Start Focus CTA") &&
            designQA.contains("VerifyWebsiteReadyStartFocusCTAContract.swift") &&
            designQA.contains("/tmp/refocus-websites-start-focus-ready.png"),
        "DESIGN_QA.md must record ready-state Start Focus QA and screenshot evidence."
    )
    try require(
        developmentStatus.contains("Website Ready Start Focus CTA") &&
            developmentStatus.contains("VerifyWebsiteReadyStartFocusCTAContract.swift"),
        "DEVELOPMENT_STATUS.md must record the ready-state Start Focus CTA implementation and verifier."
    )

    print("Website ready Start Focus CTA verified: leftover together chrome is gone; Start lives on Focus.")
} catch {
    let message = "Website ready Start Focus CTA verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
