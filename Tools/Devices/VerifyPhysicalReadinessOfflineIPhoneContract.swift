import Foundation

enum PhysicalReadinessOfflineIPhoneError: Error, CustomStringConvertible {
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
        throw PhysicalReadinessOfflineIPhoneError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PhysicalReadinessOfflineIPhoneError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var cursor = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: cursor..<text.endIndex) else {
            throw PhysicalReadinessOfflineIPhoneError.violation("\(message)\nMissing or out of order: \(token)")
        }
        cursor = range.upperBound
    }
}

do {
    let readiness = try source("Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireOrder(
        readiness,
        [
            "if let device = availableDevices.first {",
            "} else if !unavailableDevices.isEmpty {",
            "} else if devicectl.status != 0 || xctrace.status != 0 {"
        ],
        "Physical readiness must prefer actionable physical-device observations before falling back to a generic listing failure."
    )

    try requireContains(
        readiness,
        "Physical device is visible but not available:",
        "Readiness output must tell the user when an iPhone is visible but offline instead of hiding it behind a listing timeout."
    )
    try requireContains(
        readiness,
        "Unlock it, trust this Mac, and keep it online.",
        "Readiness output must give the plain next action for an offline iPhone."
    )
    try requireContains(
        readiness,
        "iPhone: unlock, trust this Mac, turn on Developer Mode, and reconnect.",
        "The first-action block must use plain iPhone recovery wording."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Physical Readiness Offline iPhone",
            "All QA ledgers must record the offline-iPhone readiness proof pass."
        )
        try requireContains(
            ledger,
            "scratch/qa/goal-continuation-20260626/physical-readiness-current/readiness.log",
            "All QA ledgers must point to the saved current readiness log."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/2b27afad-7efd-4e3f-9aee-d5122e18d6a0",
        "Mobbin references must cite the inspected Opal account/status row."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79",
        "Mobbin references must cite the inspected Calm account/status row."
    )

    print("Physical readiness offline-iPhone contract verified: visible offline devices are reported as actionable status rows and proof remains gated.")
} catch {
    FileHandle.standardError.write(Data("Physical readiness offline-iPhone verification failed: \(error)\n".utf8))
    exit(1)
}
