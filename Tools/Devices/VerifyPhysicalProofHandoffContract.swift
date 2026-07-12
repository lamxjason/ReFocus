import Foundation

enum PhysicalProofHandoffContractError: Error, CustomStringConvertible {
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
        throw PhysicalProofHandoffContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PhysicalProofHandoffContractError.violation(message)
    }
}

let handoff = try source("Tools/Devices/RunPhysicalProofHandoff.swift")
let buildScript = try source("Tools/Release/build-xcode-from-temp-copy.sh")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try require(
    handoff.contains("Tools/Devices/VerifyPhysicalDeviceReadiness.swift") &&
        handoff.contains("scratch/qa") &&
        handoff.contains("physical-proof-handoff-") &&
        handoff.contains("readiness-output.txt") &&
        handoff.contains("mac-network-filter-runtime.txt") &&
        handoff.contains("handoff.md") &&
        handoff.contains("BLOCKED_BEFORE_PHYSICAL_PROOF") &&
        handoff.contains("READY_FOR_SIGNED_RUNTIME_PROOF"),
    "Physical proof handoff must run runtime diagnostics/readiness and write timestamped evidence."
)

try require(
    handoff.contains("func preferredPhysicalDeviceID(in output: String) -> String?") &&
        handoff.contains(#"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}"#) &&
        handoff.contains("firstMatch(for:"),
    "Physical proof handoff must prefer the xctrace hardware UDID before falling back to CoreDevice UUIDs."
)

try require(
    handoff.contains("func plainBlockingStatusBlock(in output: String) -> String") &&
        handoff.contains("let plainStatusBlock = plainBlockingStatusBlock(in: readiness.output)") &&
        handoff.contains("let infoChecks = lines(startingWith: \"INFO \", in: readiness.output)") &&
        handoff.contains("## Do First") &&
        handoff.contains("\\(plainStatusBlock)") &&
        handoff.contains("Saved sites are ready. Blocking is not.") &&
        handoff.contains("swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift") &&
        handoff.contains("Info rows:") &&
        handoff.contains("## Setup Notes") &&
        handoff.contains("swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto") &&
        handoff.contains("swift Tools/Signing/SetDevelopmentTeam.swift --auto") &&
        handoff.contains("Exact team fallback: `swift Tools/Signing/SetDevelopmentTeam.swift TEAMID`") &&
        handoff.contains("paid Apple Developer account with Network Extension enabled") &&
        handoff.contains("Apple Development certificate and Automatic Signing profiles") &&
        handoff.contains("Developer Mode must be on") &&
        handoff.contains("Mac browser blocking must pass this signed-runtime diagnostic") &&
        handoff.contains("Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift") &&
        handoff.contains("--require-ready") &&
        handoff.contains("REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=\\(deviceID)' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios") &&
        handoff.contains("Start the 60-second Runtime Proof Test") &&
        handoff.contains("## Mac Website Blocking Runtime") &&
        handoff.contains("Do not claim Chrome/Safari blocking") &&
        handoff.contains("Do not claim real iPhone blocking"),
    "Physical proof handoff must put live first actions before setup notes, the physical build command, runtime proof checklist, and proof boundary."
)

try require(
    buildScript.contains("--physical-ios") &&
        buildScript.contains("REFOCUS_PHYSICAL_IOS_DESTINATION") &&
        buildScript.contains("refocus-dd-temp-physical-ios"),
    "Temp-copy Xcode build script must support signed physical iOS builds."
)

try require(
    developmentStatus.contains("Physical Proof Handoff Runner") &&
        developmentStatus.contains("Physical Handoff Mac Runtime Evidence") &&
        developmentStatus.contains("Physical Proof Handoff Paste-Ready Command") &&
        developmentStatus.contains("Physical Proof Handoff First Actions") &&
        developmentStatus.contains("live `Blocking setup status`") &&
        developmentStatus.contains("RunPhysicalProofHandoff.swift") &&
        developmentStatus.contains("VerifyPhysicalProofHandoffContract.swift"),
    "DEVELOPMENT_STATUS.md must record the physical proof handoff runner."
)

try require(
    designQA.contains("Physical Proof Handoff Runner") &&
        designQA.contains("Physical Handoff Mac Runtime Evidence") &&
        designQA.contains("Physical Proof Handoff Paste-Ready Command") &&
        designQA.contains("Physical Proof Handoff First Actions") &&
        designQA.contains("live `Blocking setup status` actions") &&
        designQA.contains("one status, one explanation, one next command"),
    "DESIGN_QA.md must record the physical proof handoff runner and design rationale."
)

try require(
    mobbinReferences.contains("Physical Proof Handoff Runner") &&
        mobbinReferences.contains("Physical Handoff Mac Runtime Evidence") &&
        mobbinReferences.contains("Physical Proof Handoff Paste-Ready Command") &&
        mobbinReferences.contains("Physical Proof Handoff First Actions") &&
        mobbinReferences.contains("https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b") &&
        mobbinReferences.contains("https://mobbin.com/screens/7252919d-22aa-4a38-b779-dd4687e2b080") &&
        mobbinReferences.contains("https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862") &&
        mobbinReferences.contains("https://mobbin.com/screens/fb0dedcd-d1ee-4177-aea0-36b7635d06c8"),
    "MOBBIN_REFERENCES.md must record the setup-status reference used for the physical proof handoff."
)

try require(
    physicalQA.contains("Physical Proof Handoff Runner") &&
        physicalQA.contains("Physical Handoff Mac Runtime Evidence") &&
        physicalQA.contains("Physical Proof Handoff Paste-Ready Command") &&
        physicalQA.contains("Physical Proof Handoff First Actions") &&
        physicalQA.contains("live `Blocking setup status` block first") &&
        physicalQA.contains("RunPhysicalProofHandoff.swift") &&
        physicalQA.contains("does **not** prove StoreKit sandbox purchase"),
    "PHYSICAL_DEVICE_QA.md must record the proof handoff without overclaiming runtime proof."
)

print("Physical proof handoff verified: readiness output is packaged, physical build command is prepared, and signed-device proof remains gated.")
