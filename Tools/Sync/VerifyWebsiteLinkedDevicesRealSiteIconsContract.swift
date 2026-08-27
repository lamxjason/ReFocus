import Foundation

enum WebsiteLinkedDevicesRealSiteIconsContractError: Error, CustomStringConvertible {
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
        throw WebsiteLinkedDevicesRealSiteIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteLinkedDevicesRealSiteIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for (name, text) in [("iOS Websites", iosWebsites), ("macOS Websites", macWebsites)] {
        try require(
            !text.contains("websiteLinkedDevicesStrip") &&
                !text.contains("websiteLinkedDevicesCompactLine") &&
                !text.contains("websiteSavedSitesStatusIcon") &&
                !text.contains("shouldShowWebsiteLinkedDevicesCompactLine"),
            "\(name) must not remount leftover linked-device chrome that claimed Mac and iPhone."
        )
        try requireContains(
            text,
            "WebsiteInteriorHonestyPlanner",
            "\(name) live Sites must keep honesty on the header planner."
        )
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Website Linked Devices Real Site Icons", "Ledgers must record this linked-device real-site icon pass.")
        try requireContains(ledger, "VerifyWebsiteLinkedDevicesRealSiteIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Ledgers must cite the inspected Calm settings-row reference.")
        try requireContains(ledger, "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58", "Ledgers must cite the inspected Opal selected-app/block-list reference.")
        try requireContains(ledger, "source/build", "Ledgers must keep this as source/build proof, not physical runtime proof.")
    }

    print("Website linked-device saved-site icons verified: leftover linked-device strip is gone; live Sites stays header honesty.")
} catch {
    let message = "Website linked-device saved-site icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
