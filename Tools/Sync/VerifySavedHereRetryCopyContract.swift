import Foundation

enum SavedHereRetryCopyContractError: Error, CustomStringConvertible {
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
        throw SavedHereRetryCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SavedHereRetryCopyContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

func sourceSection(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw SavedHereRetryCopyContractError.missingContract("Missing ledger section: \(startToken)")
    }

    let tail = source[start.lowerBound...]
    if let end = tail.range(of: endToken) {
        return String(tail[..<end.lowerBound])
    }

    return String(tail)
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQASavedHere = try sourceSection(designQA, from: "## 2026-06-19 Saved Here Retry Copy", to: "## 2026-06-19 Sync Sign-In Simple Next Action")
    let developmentSavedHere = try sourceSection(developmentStatus, from: "### 2026-06-19 Saved Here Retry Copy", to: "### 2026-06-19 Sync Sign-In Simple Next Action")
    let physicalSavedHere = try sourceSection(physicalQA, from: "## 2026-06-19 Saved Here Retry Copy", to: "## 2026-06-19 Sync Sign-In Simple Next Action")
    let mobbinSavedHere = try sourceSection(mobbinReferences, from: "## 2026-06-19: Saved Here Retry Copy", to: "## 2026-06-19: Sync Sign-In Simple Next Action")

    try requireContains(focus, "return \"Sites saved here\"", "Focus notice must say the sites are saved locally.")
    try requireContains(focus, "return \"Retry so \\(pairedDeviceStatusTitle) gets the same sites.\"", "Focus notice detail must name the paired-device retry.")
    try requireContains(focus, "return \"Retry\"", "Focus notice action must say Retry for sync failures.")
    try requireContains(focus, "retryWebsitePolicySync()", "Focus retry action must call the retry helper.")
    try requireContains(focus, "detail: \"Saved here. Retry for \\(pairedDeviceStatusTitle).\"", "Focus sync row must use saved-here retry copy.")
    try requireContains(focus, "action: retryWebsitePolicySync", "Focus sync row must route to retry, not diagnostics.")

    try requireContains(settings, "return connectedDevicesUpdateOtherDeviceTitle", "Settings linked-device handoff must name the device being updated.")
    try requireContains(settings, "return connectedDevicesUpdateOtherDeviceDetail", "Settings linked-device copy must not imply the local sites disappeared.")
    try requireContains(settings, "title: \"Retry\"", "Settings history row must use the same retry language.")

    try requireContains(websites, "return \"Saved here. Retry for \\(otherDeviceShortTitle).\"", "Shared Websites sync-failure copy must preserve the saved-here state.")
    try requireContains(macWebsites, "return \"Saved here. Retry for iPhone.\"", "Mac Websites sync-failure copy must preserve the saved-here state.")
    try requireContains(websites, "return \"Added here. Retry for \\(otherDeviceShortTitle).\"", "Shared Websites post-add handoff must route to retry.")
    try requireContains(macWebsites, "return \"Added here. Retry for iPhone.\"", "Mac Websites post-add handoff must route to retry.")

    try requireContains(macFocus, "return \"Saved on Mac. Retry for iPhone.\"", "Mac Focus summary must keep the local saved state clear.")
    try requireContains(macFocus, "detail: \"Saved here. Retry for iPhone.\"", "Mac Focus sync preflight must use saved-here retry copy.")
    try requireContains(macFocus, "action: retryMacWebsitePolicySync", "Mac Focus sync preflight must route to retry, not diagnostics.")

    let appSources = [focus, macFocus, settings, websites, macWebsites]
    for appSource in appSources {
        try requireNotContains(appSource, "Websites did not save", "Visible app copy must not imply saved sites disappeared.")
        try requireNotContains(appSource, "Some changes did not save. Try once more.", "Visible app copy must not use vague did-not-save copy for linked-device retry.")
        try requireNotContains(appSource, "Could not save sites", "Visible app copy must not hide saved-local state behind could-not-save copy.")
        try requireNotContains(appSource, "Save these sites again before using Mac and iPhone.", "Visible app copy must not ask the user to save again when retry is the action.")
    }

    for ledger in [designQASavedHere, developmentSavedHere, physicalSavedHere, mobbinSavedHere] {
        try requireContains(ledger, "Saved Here Retry Copy", "All ledgers must record the saved-here retry copy pass.")
        try requireContains(ledger, "Sites saved here", "All ledgers must record the new Focus notice title.")
        try requireNotContains(ledger, "WhatsApp", "Saved-here retry ledgers must use only Opal and Calm references.")
    }

    try requireContains(mobbinSavedHere, "https://mobbin.com/screens/93ea9332-6a17-4f88-973d-bdd4fd68cc6c", "Mobbin references must cite the Opal notification/setup permission screen.")
    try requireContains(mobbinSavedHere, "https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b", "Mobbin references must cite the Opal Screen Time access gate.")
    try requireContains(mobbinSavedHere, "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918", "Mobbin references must cite the Opal Screen Time permission explanation.")
    try requireContains(mobbinSavedHere, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Mobbin references must cite Calm settings row language.")
    try requireContains(mobbinSavedHere, "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff", "Mobbin references must cite Calm account/subscription row language.")

    print("Saved-here retry copy verified: website sync failures preserve the local saved state and route the user to Retry instead of diagnostics or did-not-save copy.")
} catch {
    let message = "Saved-here retry copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
