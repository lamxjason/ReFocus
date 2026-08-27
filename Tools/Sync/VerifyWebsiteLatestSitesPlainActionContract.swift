import Foundation

enum WebsiteLatestSitesPlainActionContractError: Error, CustomStringConvertible {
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
let currentPass = "Website Latest Sites Plain Action"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteLatestSitesPlainActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteLatestSitesPlainActionContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteLatestSitesPlainActionContractError.violation("Missing section: \(start)")
    }

    let remainingRange = startRange.upperBound..<text.endIndex
    let endRange = text.range(of: "\n## ", range: remainingRange)
    let endIndex = endRange?.lowerBound ?? text.endIndex
    return String(text[startRange.lowerBound..<endIndex])
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for (name, text, savedMessage) in [
        ("WebsiteListView", websites, "Latest sites saved here."),
        ("MacWebsitesView", macWebsites, "Latest sites saved on Mac.")
    ] {
        try requireContains(text, #"Label("Get latest sites""#, "\(name) must use a plain pull action.")
        try requireNotContains(text, "recordWebsiteSyncReceipt", "\(name) leftover unused Sites receipt recording stays gone. WebsiteSyncManager persist stays. Blocks still records.")
        try requireNotContains(text, "leftoverReceiptReadyTitle", "\(name) leftover unused leftoverReceiptReadyTitle stays gone.")
        try requireNotContains(text, "currentWebsiteSyncReceiptStatusTitle", "\(name) leftover unused Sites receipt status helpers stay gone.")
        try requireNotContains(text, "syncRetryError", "\(name) leftover unused local syncRetryError stays gone.")
        try requireContains(text, savedMessage, "\(name) must confirm the action without use/list wording.")
        try requireContains(text, "Account code:", "\(name) support summary must avoid account-list wording.")
        try requireContains(text, "Paired device code:", "\(name) support summary must avoid paired-list wording.")

        for banned in [
            #"Label("Use saved sites""#,
            #"recordWebsiteSyncReceipt(action: "Use saved sites")"#,
            "Used saved sites",
            "Account list:",
            "Mac list:",
            "Paired device list:",
            "Use this list",
            "Use this Mac",
            "Use this iPhone"
        ] {
            try requireNotContains(text, banned, "\(name) must not return to vague use/list copy.")
        }
    }

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, "## 2026-06-26 \(currentPass)"),
        ("DESIGN_QA.md", designQA, "## 2026-06-26 \(currentPass)"),
        ("MOBBIN_REFERENCES.md", mobbinReferences, "## 2026-06-26: \(currentPass)"),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, "## 2026-06-26 \(currentPass)")
    ]

    for (path, text, header) in ledgers {
        let current = try section(text, from: header)
        try requireContains(current, "VerifyWebsiteLatestSitesPlainActionContract.swift", "\(path) must record this guard.")
        try requireContains(current, "VerifyOpalCalmWebsiteSyncRepairCopyContract.swift", "\(path) must record the updated repair guard.")
        try requireContains(current, "https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471", "\(path) must cite the inspected Opal account/settings row.")
        try requireContains(current, "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33", "\(path) must cite the inspected Calm settings rows.")
        try requireContains(current, "Get latest sites", "\(path) must record the customer-facing replacement.")
        try requireNotContains(current, "Use saved sites", "\(path) current pass must not preserve the rejected action phrase.")
    }

    print("Website latest-sites action verified: Websites and Mac Websites use Get latest sites and avoid vague use/list copy.")
} catch {
    let message = "Website latest-sites action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
