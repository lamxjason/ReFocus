import Foundation

enum ObjectIconNoExtraChromeContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingSection(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingSection(let token):
            return "Missing section: \(token)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let websiteScreenshotPath = "scratch/qa/object-icon-border-followup-20260623/iphone17-websites-clean-object-icons.png"
let blocksScreenshotPath = "scratch/qa/object-icon-border-followup-20260623/iphone17-blocks-clean-object-icons.png"
let compiledAppIconPath = "scratch/qa/object-icon-border-followup-20260623/compiled-ios-appicon-120.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ObjectIconNoExtraChromeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ObjectIconNoExtraChromeContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw ObjectIconNoExtraChromeContractError.missingFile(path)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw ObjectIconNoExtraChromeContractError.missingSection(startToken)
    }

    guard let end = text.range(of: endToken, range: startRange.upperBound..<text.endIndex)?.lowerBound else {
        throw ObjectIconNoExtraChromeContractError.missingSection(endToken)
    }

    return String(text[startRange.lowerBound..<end])
}

func block(_ text: String, from startToken: String, through closingToken: String, occurrence: Int = 1) throws -> String {
    var searchStart = text.startIndex
    var foundRange: Range<String.Index>?

    for _ in 0..<occurrence {
        guard let range = text.range(of: startToken, range: searchStart..<text.endIndex) else {
            throw ObjectIconNoExtraChromeContractError.missingSection(startToken)
        }

        foundRange = range
        searchStart = range.upperBound
    }

    guard let startRange = foundRange else {
        throw ObjectIconNoExtraChromeContractError.missingSection(startToken)
    }

    guard let end = text.range(of: closingToken, range: startRange.upperBound..<text.endIndex)?.upperBound else {
        throw ObjectIconNoExtraChromeContractError.missingSection(closingToken)
    }

    return String(text[startRange.lowerBound..<end])
}

do {
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let selectedRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireFile(websiteScreenshotPath)
    try requireFile(blocksScreenshotPath)
    try requireFile(compiledAppIconPath)

    let compactSuccess = try section(
        favicon,
        from: "} else if style == .compact {",
        to: "} else {"
    )
    try requireContains(
        compactSuccess,
        ".frame(width: size, height: size)",
        "Compact real favicons must occupy the object slot directly."
    )
    try requireNotContains(
        compactSuccess,
        ".fill(AppTheme.elevatedBackground)",
        "Compact real favicons must not sit inside a secondary elevated badge."
    )
    try requireNotContains(
        compactSuccess,
        ".strokeBorder(",
        "Compact real favicons must not draw a border around the object icon."
    )

    let fallbackRenderer = try section(
        favicon,
        from: "private struct WebsiteBrandFallbackIcon",
        to: "private struct WebsiteBrandFallback"
    )
    try requireNotContains(
        fallbackRenderer,
        "strokeBorder",
        "Fallback website icons must not draw a border around known brand marks or unknown site marks."
    )
    try require(
        !fallbackRenderer.contains("style == .compact ?"),
        "Compact fallback icons must not restore compact-specific border logic."
    )

    let faviconStack = try section(
        favicon,
        from: "struct WebsiteFaviconStack: View",
        to: "/// Website row component"
    )
    let overflowBadge = try block(
        faviconStack,
        from: "if extraCount > 0 {",
        through: ".fixedSize(horizontal: true, vertical: false)"
    )
    try requireNotContains(
        overflowBadge,
        ".overlay",
        "Object-icon overflow badges should stay quiet and avoid another outline."
    )

    let tokenRow = try section(
        selectedRail,
        from: "private func tokenRow<IconContent: View, TitleContent: View>",
        to: "}\n}\n#endif"
    )
    try requireContains(
        tokenRow,
        ".frame(width: 36, height: 36)",
        "Selected app/category/web-domain token icons must render in a stable bare slot."
    )
    try requireNotContains(
        tokenRow,
        ".fill(DesignSystem.Colors.backgroundSubtle.opacity(0.66))",
        "Selected-token rows should not put selected app icons inside another filled card row."
    )
    try requireNotContains(
        tokenRow,
        "Circle()",
        "Selected-token remove affordances must stay bare and not add another circular badge beside the app icon."
    )
    try requireContains(
        tokenRow,
        "Image(systemName: ReFocusIconography.AppSelection.removeTarget)",
        "Selected-token remove affordances must be a bare icon action, not another icon-and-text badge."
    )
    try requireNotContains(
        tokenRow,
        "Label(\"Remove\", systemImage: ReFocusIconography.AppSelection.removeTarget)",
        "Selected-token rows must not show a repeated Remove label beside every app icon."
    )
    try requireContains(
        tokenRow,
        ".overlay(alignment: .bottom)",
        "Selected-token rows should use a quiet list separator for structure instead of filled icon/card chrome."
    )
    try requireNotContains(
        tokenRow,
        ".strokeBorder(DesignSystem.Colors.border, lineWidth: 1)",
        "Selected-token rows must not reintroduce a heavy outline around app icons."
    )

    let focusIconStack = try section(
        focus,
        from: "private var focusProtectionIconStack: some View",
        to: "private var focusProtectionSummaryText: String"
    )
    try requireNotContains(
        focusIconStack,
        ".strokeBorder(DesignSystem.Colors.borderSubtle",
        "Focus summary overflow must not add a bordered chip beside clean app/site object icons."
    )

    let iosWebsiteRow = try section(
        iosWebsites,
        from: "struct WebsiteRowView: View",
        to: "#Preview"
    )
    try requireContains(
        iosWebsiteRow,
        ".overlay(alignment: .topTrailing)",
        "iOS saved-site rows should mark newly added sites with a small adjacent dot instead of an icon border."
    )
    try requireContains(
        iosWebsiteRow,
        ".fill(DesignSystem.Colors.accent)",
        "iOS saved-site rows should keep the new-site accent as a small filled dot."
    )
    try requireNotContains(
        iosWebsiteRow,
        "Circle()\n                            .strokeBorder(DesignSystem.Colors.accent",
        "iOS saved-site favicons must not regain a circular accent border."
    )
    try requireNotContains(
        iosWebsiteRow,
        ".strokeBorder(isNew ? DesignSystem.Colors.accent",
        "iOS saved-site rows must not draw a row-wide accent border for new items."
    )
    try requireNotContains(
        iosWebsiteRow,
        ".strokeBorder(DesignSystem.Colors.border, lineWidth: 1)",
        "iOS saved-site rows must not draw a permanent card border around clean website favicons."
    )
    try requireNotContains(
        iosWebsiteRow,
        ".fill(isNew ? DesignSystem.Colors.accent",
        "iOS saved-site rows must not fill the whole row for new items; the icon stays clean with an adjacent dot only."
    )

    let macWebsiteRow = try section(
        macWebsites,
        from: "struct MacWebsiteRowView: View",
        to: "#Preview"
    )
    try requireContains(
        macWebsiteRow,
        ".overlay(alignment: .topTrailing)",
        "macOS saved-site rows should mark newly added sites with a small adjacent dot instead of an icon border."
    )
    try requireNotContains(
        macWebsiteRow,
        "RoundedRectangle(cornerRadius: 9, style: .continuous)\n                            .strokeBorder(DesignSystem.Colors.accent",
        "macOS saved-site favicons must not regain a rounded accent border."
    )
    try requireNotContains(
        macWebsiteRow,
        "isNew ? DesignSystem.Colors.accent",
        "macOS saved-site rows must not draw row-wide accent chrome around new website icons."
    )
    try requireNotContains(
        macWebsiteRow,
        ".strokeBorder(\n                    isHovered ? DesignSystem.Colors.border : Color.clear,",
        "macOS saved-site rows must not add a hover stroke around clean website favicons."
    )
    try requireNotContains(
        macWebsiteRow,
        ".fill(isNew ? DesignSystem.Colors.accent",
        "macOS saved-site rows must not fill the whole row for new items; the icon stays clean with an adjacent dot only."
    )
    try requireNotContains(
        macWebsiteRow,
        "createdAt.formatted",
        "Leftover unused Mac Sites row added-date stays gone."
    )
    try requireContains(
        macWebsiteRow,
        "Text(website.domain)",
        "Mac saved-site rows keep the live site host."
    )
    try requireContains(
        macWebsiteRow,
        "Text(statusText)",
        "Mac saved-site rows keep the live block state."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Object Icon No Extra Chrome",
            "Ledgers must record the no-extra-chrome icon correction."
        )
        try requireContains(
            ledger,
            "Object Icon Border Follow-Up",
            "Ledgers must record the follow-up that removed new-site icon/row borders."
        )
        try requireContains(
            ledger,
            "VerifyObjectIconNoExtraChromeContract.swift",
            "Ledgers must include the no-extra-chrome verifier."
        )
        try requireContains(
            ledger,
            websiteScreenshotPath,
            "Ledgers must include fresh Website list screenshot proof for the no-extra-chrome follow-up."
        )
        try requireContains(
            ledger,
            blocksScreenshotPath,
            "Ledgers must include fresh Blocks overview screenshot proof for the no-extra-chrome follow-up."
        )
        try requireContains(
            ledger,
            compiledAppIconPath,
            "Ledgers must include the rebuilt compiled app icon proof for the no-extra-chrome follow-up."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58",
            "Ledgers must cite the Opal selected app block list reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f",
            "Ledgers must cite the Opal app lists reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
            "Ledgers must cite the latest Opal selected app rows reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
            "Ledgers must cite the Calm clean settings/list-row reference."
        )
    }

    print("Object icon no-extra-chrome verified: favicons, selected app rows, and remove actions no longer add bordered wrappers around object identity.")
} catch {
    let message = "Object icon no-extra-chrome verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
