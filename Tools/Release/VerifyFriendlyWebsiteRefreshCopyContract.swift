import Foundation

enum FriendlyWebsiteRefreshCopyError: Error, CustomStringConvertible {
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
        throw FriendlyWebsiteRefreshCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FriendlyWebsiteRefreshCopyError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let activeCopy = [settings, macWebsites, macFocus].joined(separator: "\n")

    let bannedPhrases = [
        "Send sites",
        "will get these saved sites",
        "Sites are different",
        "Websites differ",
        "Devices have different sites",
        "Your devices have different sites",
        "Your other device has different saved sites.",
        "different website list",
        "Mac and iPhone need one shared set.",
        "Refresh sites",
        "Needs sync",
        "Sync needs a retry",
        "Sync is offline",
        "Sync setup needed"
    ]

    for phrase in bannedPhrases {
        try require(!activeCopy.contains(phrase), "First-scan website refresh copy must not reintroduce '\(phrase)'.")
    }

    try requireContains(settings, "return connectedDevicesKeepCurrentListTitle", "Settings connected-device conflict title should use the same plain check action.")
    try requireContains(settings, "\"Check \\(connectedDevicesOtherDeviceLabel)\"", "Settings conflict title should make the Mac/iPhone check obvious.")
    try requireContains(settings, "\"Check \\(connectedDevicesOtherDeviceLabel)\"", "Settings conflict action should name the other device being checked.")
    try requireContains(settings, "return connectedDevicesSavedSiteCountText", "Settings website row status should keep the saved-site count visible for mismatched saved sites.")
    try requireContains(settings, "Saved here. Open ReFocus on \\(connectedDevicesOtherDeviceLabel).", "Settings mismatch detail should explain the saved-sites outcome.")
    try require(!settings.contains("return \"Use this list\""), "Settings conflict copy must not say Use this list.")
    try require(!settings.contains("This list becomes the saved sites on Mac and iPhone."), "Settings mismatch detail must not use list jargon.")
    try requireContains(macWebsites, "return \"Open iPhone\"", "macOS website proof title should use one plain next step.")
    try requireContains(macWebsites, "return \"Open ReFocus on iPhone.\"", "macOS website mismatch detail should explain the next step.")
    try requireContains(macWebsites, "Text(\"Saved sites on Mac and iPhone.\")", "macOS conflict card should describe the outcome, not list choice.")
    try requireContains(macFocus, "subtitle: \"Saved sites on Mac and iPhone.\"", "Mac Focus should say saved sites, not website list.")

    try requireContains(developmentStatus, "Friendly Website Refresh Copy", "DEVELOPMENT_STATUS.md must record this copy pass.")
    try requireContains(designQA, "Friendly Website Refresh Copy", "DESIGN_QA.md must record this copy pass.")
    try requireContains(mobbinReferences, "Friendly Website Refresh Copy", "MOBBIN_REFERENCES.md must record Mobbin references for this pass.")
    try requireContains(physicalQA, "Friendly Website Refresh Copy", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/f4c14b70-c644-42ff-ace3-fb74ccd9a874", "Mobbin references must cite Opal settings rows.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff", "Mobbin references must cite Calm subscription/settings rows.")

    print("Friendly website refresh copy verified: Settings mismatch states lead with Check Mac/iPhone actions, Mobbin references are ledgered, and physical proof remains gated.")
} catch {
    let message = "Friendly website refresh copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
