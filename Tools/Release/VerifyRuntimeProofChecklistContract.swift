import Foundation

enum RuntimeProofChecklistContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofChecklistContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofChecklistContractError.missingContract(message)
    }
}

func section(named heading: String, in source: String) throws -> String {
    guard let start = source.range(of: heading) else {
        throw RuntimeProofChecklistContractError.missingContract("Missing section: \(heading)")
    }

    let sectionStart = start.lowerBound
    let searchStart = source.index(after: sectionStart)
    let nextSection = source.range(of: "\n## ", range: searchStart..<source.endIndex)?.lowerBound ?? source.endIndex
    return String(source[sectionStart..<nextSection])
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let protectionReferences = try section(named: "## 2026-06-26: Protection Opal Calm Help Summary Language", in: mobbinReferences)

try require(
    settings.contains("@State private var runtimeProofChecklistCopiedAt: Date?"),
    "Settings must track runtime proof checklist copy confirmation."
)

try require(
        settings.contains("private var runtimeProofChecklistPanel: some View") &&
        settings.contains("\"Test once\"") &&
        settings.contains("\"Run a one-minute Focus on each device.\"") &&
        settings.contains("return \"Copy steps\"") &&
        settings.contains("\"Copy steps\"") &&
        settings.contains("\"Share steps\"") &&
        !settings.contains("runtimeProofUnprovenCopy") &&
        !settings.contains("\"Not proven until tested on signed Mac and iPhone\""),
    "Protection check must expose a friendly visible test-once checklist with direct copy/share actions. Leftover unused unproven-state copy stays deleted."
)

try require(
    settings.contains("runtimeProofChecklistPanel") &&
        settings.contains("protectionSupportReportPanel") &&
        settings.contains("title: \"Try Focus\"") &&
        !settings.contains("title: \"Physical checks\""),
    "Runtime proof checklist must be part of the Protection diagnostics flow before support export."
)

try require(
    settings.contains("private var runtimeProofReport: String") &&
        settings.contains("\"ReFocus Blocking Steps\"") &&
        settings.contains("\"Generated: \\(supportReportDate(Date()))\"") &&
        settings.contains("\"Support ID: \\(supportPublicIdentifier)\"") &&
        settings.contains("\"Mac and iPhone check: still needed\"") &&
        settings.contains("\"1. Build and install the signed iPhone app\"") &&
        settings.contains("\"2. Sign into the same paid/test account on Mac and iPhone\"") &&
        settings.contains("\"3. Authorize Screen Time and select at least one app/category\"") &&
        settings.contains("\"4. Tap Check blocking, or start a focus session, and verify the selected app is shielded\"") &&
        settings.contains("\"5. Verify the same timer and active website snapshot on Mac\"") &&
        settings.contains("\"6. Verify a scheduled shield applies without the app foregrounded\"") &&
        settings.contains("\"7. Enable Safari Content Blocker and verify root/subdomain blocking\"") &&
        settings.contains("\"8. Verify Mac website edits sync to iPhone without relaunch\"") &&
        settings.contains("\"9. Activate the signed macOS Network Filter and verify root/subdomain blocking\"") &&
        settings.contains("\"10. Stop/end protection and verify shields and rules relax\""),
    "Runtime proof report must include the physical QA checklist required before claiming real blocking works."
)

try require(
    settings.contains("private func copyRuntimeProofChecklist()") &&
        settings.contains("copyToPasteboard(runtimeProofReport)") &&
        settings.contains("runtimeProofChecklistCopiedAt = Date()") &&
        settings.contains("ShareLink(item: runtimeProofReport)"),
    "Runtime proof checklist must support clipboard and system-share handoff."
)

try require(
    physicalQA.contains("Required Runtime Proof After The Gate Passes") &&
        physicalQA.contains("verify the selected app is shielded") &&
        physicalQA.contains("Network Filter extension") &&
        physicalQA.contains("Do not mark physical iOS blocking or full app-runtime cross-device sync as complete"),
    "PHYSICAL_DEVICE_QA.md must retain the authoritative runtime proof gate."
)

try require(
    protectionReferences.contains("This pass uses only Opal and Calm wording/design language") &&
        protectionReferences.contains("https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8") &&
        protectionReferences.contains("https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973") &&
        protectionReferences.contains("https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4") &&
        protectionReferences.contains("https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b") &&
        !protectionReferences.contains("Tailscale") &&
        !protectionReferences.contains("ExpressVPN") &&
        !protectionReferences.contains("WhatsApp") &&
        !protectionReferences.contains("Waterllama"),
    "Current protection proof references must stay limited to Opal and Calm."
)

try require(
    developmentStatus.contains("Runtime Proof Checklist") &&
        developmentStatus.contains("Settings Plain Blocking Check") &&
        developmentStatus.contains("VerifyRuntimeProofChecklistContract.swift") &&
        developmentStatus.contains("Copy steps"),
    "DEVELOPMENT_STATUS.md must record the Runtime Proof Checklist implementation and verifier."
)

try require(
    designQA.contains("Runtime Proof Checklist") &&
        designQA.contains("Settings Plain Blocking Check") &&
        designQA.contains("VerifyRuntimeProofChecklistContract.swift") &&
        designQA.contains("not proven until tested on signed Mac and iPhone") &&
        designQA.contains("Test once"),
    "DESIGN_QA.md must record design QA and Mobbin rationale for runtime proof checklist."
)

print("Runtime Proof Checklist verified: diagnostics exposes an honest copy/share physical proof runbook with calm visible test copy backed by Mobbin references and the physical QA gate.")
