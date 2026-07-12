import Foundation

enum FocusStartLocalBlockingTruthContractError: Error, CustomStringConvertible {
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
        throw FocusStartLocalBlockingTruthContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartLocalBlockingTruthContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    macFocus,
    #"private func macStartBlockingPhrase(activeText: String, inactiveText: String) -> String"#,
    "Mac Focus must centralize active versus pre-start blocking language."
)

try requireContains(
    macFocus,
    #"macStartBlockingPhrase(activeText: "Blocking on Mac. Saved for iPhone.", inactiveText: "Start Focus to block here. Saved for iPhone.")"#,
    "Mac Focus must not say websites block on Mac before Focus starts."
)

try requireContains(
    macFocus,
    #"macStartBlockingPhrase(activeText: "Blocking on Mac. See plan for iPhone.", inactiveText: "Start Focus to block here. See plan for iPhone.")"#,
    "Mac unpaid website copy must separate local blocking from the upgrade path."
)

try requireContains(
    macFocus,
    #"macStartBlockingPhrase(activeText: "Blocking on Mac. Sign in for iPhone.", inactiveText: "Start Focus to block here. Sign in for iPhone.")"#,
    "Mac signed-out website copy must separate local blocking from account setup."
)

try requireContains(
    macFocus,
    #"macStartBlockingPhrase(activeText: "Sites blocking. Apps stay on Mac.", inactiveText: "Start Focus to block here. Apps stay on Mac.")"#,
    "Mac mixed app/site copy must make pre-start blocking conditional on starting Focus."
)

for stale in [
    #"return "Blocks on Mac. Saves to iPhone.""#,
    #"return "Blocks on Mac. See plan for iPhone.""#,
    #"return "Blocks on Mac. Sign in for iPhone.""#,
    #"return "Sites save to iPhone. Apps stay on Mac.""#
] {
    try requireNotContains(macFocus, stale, "Mac Focus must not keep pre-start copy that sounds like live blocking.")
}

try requireContains(
    focus,
    #"return activeBlockedAppCount == 0 ? "Start Focus to block in Safari." : "Start Focus to block Safari and apps.""#,
    "iPhone Focus setup must use Start Focus copy instead of promising Safari will block before the session starts."
)

try requireNotContains(
    focus,
    #"Safari will block saved sites here."#,
    "iPhone Focus must not say Safari will block before Focus starts."
)

try requireNotContains(
    focus,
    #"Safari and selected apps block here."#,
    "iPhone Focus must not say selected apps block before Focus starts."
)

let ledgerNeedles = [
    "Focus Start Local Blocking Truth",
    "VerifyFocusStartLocalBlockingTruthContract.swift",
    "Start Focus to block here",
    "Start Focus to block in Safari",
    "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
    "https://mobbin.com/screens/20f9def9-af6d-4bb1-b400-87e1d27ec373",
    "This pass does **not** prove"
]

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    for needle in ledgerNeedles {
        try requireContains(ledger, needle, "Ledgers must record the Focus local blocking truth pass.")
    }
}

print("Focus start local blocking truth verified: pre-start copy says Start Focus to block here, and active copy is reserved for running sessions.")
