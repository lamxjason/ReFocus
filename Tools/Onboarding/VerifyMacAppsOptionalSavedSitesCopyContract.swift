import Foundation

enum MacAppsOptionalSavedSitesCopyError: Error, CustomStringConvertible {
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
        throw MacAppsOptionalSavedSitesCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacAppsOptionalSavedSitesCopyError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacAppsOptionalSavedSitesCopyError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw MacAppsOptionalSavedSitesCopyError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let macAppsStep = try section(
    contentView,
    from: "private var appsStep: some View",
    to: "private var readyStep: some View"
)

try require(
    macAppsStep.contains("eyebrow: \"Mac apps\"") &&
        macAppsStep.contains("title: \"Apps on Mac\"") &&
        macAppsStep.contains("subtitle: \"Websites work without app picks.\"") &&
        macAppsStep.contains("secondaryAction(\"Skip apps\")"),
    "Mac onboarding must keep app blocking optional."
)

try require(
    !macAppsStep.contains("title: \"Websites are separate\"") &&
        !macAppsStep.contains("Saved sites do not require app selection.") &&
        !macAppsStep.contains("badge: \"Same\")"),
    "Mac Apps onboarding must not explain shared saved sites with contradictory separate/same copy."
)

try require(
    macAppsStep.contains("title: \"Sites\"") &&
        macAppsStep.contains("detail: \"Saved sites do not need app picks.\"") &&
        macAppsStep.contains("badge: \"Separate\""),
    "Mac Apps onboarding must say that saved websites remain the Mac+iPhone path even when app blocking is skipped."
)

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try require(
        ledger.contains("Mac Apps Optional Saved Sites Copy"),
        "Ledgers must record the Mac Apps optional saved-sites copy pass."
    )
}

try require(
    mobbinReferences.contains("https://mobbin.com/screens/0f1a011c-228d-4885-97bf-5fba181a5ff8") &&
        mobbinReferences.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
        mobbinReferences.contains("https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492"),
    "Mobbin references must cite the fresh Opal setup and WhatsApp linked-device references for this pass."
)

print("Mac Apps optional saved-sites copy verified: Mac app blocking stays optional and saved sites still read as the Mac+iPhone path.")
