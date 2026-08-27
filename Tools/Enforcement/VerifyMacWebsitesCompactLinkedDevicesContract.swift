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

try require(
    !macWebsites.contains("websiteLinkedDevicesCompactLine") &&
        !macWebsites.contains("websiteLinkedDevicesCompactText") &&
        !macWebsites.contains("websiteLinkedDevicesStrip") &&
        !macWebsites.contains("shouldShowWebsiteLinkedDevicesCompactLine"),
    "Native Mac Sites must not remount leftover linked-device chrome that claimed Mac and iPhone."
)
try requireContains(
    macWebsites,
    "WebsiteInteriorHonestyPlanner",
    "Native Mac Sites must keep honesty on the live header."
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

print("Mac Websites compact linked-device helper verified: leftover compact line is gone; live Sites stays header honesty.")
