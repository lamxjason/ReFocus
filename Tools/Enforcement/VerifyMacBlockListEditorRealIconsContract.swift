import Foundation

enum MacBlockListEditorRealIconsContractError: Error, CustomStringConvertible {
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
        throw MacBlockListEditorRealIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacBlockListEditorRealIconsContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw MacBlockListEditorRealIconsContractError.violation("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacBlockListEditorRealIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let editor = try section(
        macFocus,
        from: "struct MacBlockingEditorSheet: View",
        to: "#endif"
    )

    try requireContains(editor, "private var blockEditorIconStack: some View", "Mac Block List editor must have one real-object header icon stack.")
    try requireContains(editor, "private var blockEditorSummary: String", "Mac Block List editor must summarize the actual selected app/site counts.")
    try requireContains(editor, "MacAppIconStack(", "Mac Block List editor must show real Mac app icons when apps are selected.")
    try requireContains(editor, "WebsiteFaviconStack(", "Mac Block List editor must show saved-site favicons when websites are selected.")
    try requireContains(editor, "ReFocusTargetMark(kind: .blocklist", "Mac Block List editor must reserve generic artwork for the empty header fallback.")
    try requireContains(editor, "private var appSectionIcon: some View", "Apps section header must swap to real app icons after selection.")
    try requireContains(editor, "private var websiteSectionIcon: some View", "Websites section header must swap to real favicons after selection.")
    try requireContains(editor, "emptyEditorRow(", "Empty sections must stay actionable instead of dead filler text.")
    try requireContains(editor, "ReFocusTargetMark(kind: kind", "Empty editor rows may use generic marks only because no real selected target exists yet.")

    try require(!editor.contains("Image(systemName: ReFocusIconography.Setup.localApps)"), "Mac Block List editor must not lead the Apps section with the generic local-app glyph once this real-icon path exists.")
    try require(!editor.contains("Image(systemName: ReFocusIconography.Website.policy)"), "Mac Block List editor must not lead the Websites section with the generic policy glyph once this real-icon path exists.")
    try require(!editor.contains("Text(\"No apps blocked\")"), "Mac Block List editor must not show the old dead No apps blocked filler.")
    try require(!editor.contains("Text(\"No websites blocked\")"), "Mac Block List editor must not show the old dead No websites blocked filler.")

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Mac Block List Editor Real Icons", "Ledgers must record the Mac editor real-icon pass.")
        try requireContains(ledger, "VerifyMacBlockListEditorRealIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f", "Ledgers must cite the inspected Opal app-blocker reference.")
        try requireContains(ledger, "https://mobbin.com/screens/57df3f70-da5e-419e-8db6-f986762c73b2", "Ledgers must cite the inspected Opal website-blocker reference.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep the runtime proof boundary explicit.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must not imply live sync proof from editor icon polish.")

    print("Mac Block List editor real icons verified: selected apps/sites lead with real icons, empty rows stay actionable, and proof boundaries remain honest.")
} catch {
    let message = "Mac Block List editor real-icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
