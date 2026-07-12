import Foundation

enum MacWebsitesCompactLinkedDevicesError: Error, CustomStringConvertible {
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
        throw MacWebsitesCompactLinkedDevicesError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsitesCompactLinkedDevicesError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    macWebsites,
    "private var websiteLinkedDevicesCompactLine: some View",
    "Native Mac Websites must define the compact linked-device line it renders in the header."
)
try requireContains(
    macWebsites,
    "private var websiteLinkedDevicesCompactText: String",
    "Native Mac Websites must keep the compact line copy in the native Mac file."
)
try requireContains(
    macWebsites,
    "return \"\\(websiteSharedListValue) on Mac and iPhone\"",
    "Native Mac Websites compact status must use the same Mac and iPhone matched-copy pattern as shared Websites."
)
try requireContains(
    macWebsites,
    "return \"\\(websiteSharedListValue) saved on Mac\"",
    "Native Mac Websites compact status must avoid implying iPhone blocking before proof."
)

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Mac Websites Compact Linked Devices",
        "QA ledgers must record the native Mac compact linked-device compile fix."
    )
}
try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862",
    "Mobbin references must keep the setup-status reference attached to Mac/iPhone status fix."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/8e235bbd-3136-4ac7-b6c1-3275af019e9c",
    "Mobbin references must keep the unavailable linked-device reference attached to Mac/iPhone status fix."
)

print("Mac Websites compact linked-device helper verified: native Mac Websites defines the header helper it renders and keeps saved-vs-matched copy honest.")
