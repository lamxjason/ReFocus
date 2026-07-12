import Foundation

enum PhysicalReadinessInstallCommandContractError: Error, CustomStringConvertible {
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
        throw PhysicalReadinessInstallCommandContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PhysicalReadinessInstallCommandContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var cursor = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: cursor..<text.endIndex) else {
            throw PhysicalReadinessInstallCommandContractError.violation(
                "\(message)\nMissing or out of order: \(token)"
            )
        }
        cursor = range.upperBound
    }
}

let readiness = try source("Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    readiness,
    "func preferredXcodebuildPhysicalDevice(from records: [DeviceRecord]) -> DeviceRecord?",
    "Physical readiness must centralize the iPhone install destination choice."
)

try requireContains(
    readiness,
    #"^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}$"#,
    "Physical readiness must recognize the xctrace hardware UDID format that xcodebuild accepts."
)

try requireOrder(
    readiness,
    [
        "$0.source == \"xctrace\" &&",
        "$0.state == \"available\" &&",
        "$0.source == \"xctrace\" &&",
        "records.first { $0.source == \"devicectl\" && $0.state == \"available\" }",
        "records.first { $0.source == \"devicectl\" }"
    ],
    "Physical readiness must prefer xctrace hardware UDIDs before CoreDevice UUIDs."
)

try requireContains(
    readiness,
    "REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=\\(device.identifier)' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios",
    "Physical readiness must print the temp-copy physical iOS build command, not a direct Documents xcodebuild command."
)

try requireContains(
    readiness,
    "Uses the iPhone hardware UDID from xctrace; CoreDevice IDs above are diagnostics.",
    "Physical readiness must explain why the printed ID can differ from CoreDevice diagnostics."
)

try requireContains(
    readiness,
    "Falls back to the CoreDevice ID because xctrace did not report a hardware UDID.",
    "Physical readiness must state when it had to fall back from the preferred hardware UDID."
)

try require(
    !readiness.contains("xcodebuild -scheme ReFocus -destination 'platform=iOS,id=\\(device.identifier)' build"),
    "Physical readiness must not drift back to the direct xcodebuild command."
)

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Physical Readiness Install Command",
        "All QA ledgers must record the physical readiness install-command proof pass."
    )
}

try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8",
    "Mobbin references must cite the inspected Opal setup-status screen."
)

try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb",
    "Mobbin references must cite the inspected Calm status/action screen."
)

print("Physical readiness install command verified: readiness prefers the xctrace hardware UDID and prints the temp-copy physical iOS build command.")
