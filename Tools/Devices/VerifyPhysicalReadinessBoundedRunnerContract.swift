import Foundation

enum PhysicalReadinessBoundedRunnerContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected bounded physical-readiness runner contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PhysicalReadinessBoundedRunnerContractError.missingFile(relativePath)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw PhysicalReadinessBoundedRunnerContractError.missingPattern(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

let readiness = try source("Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try requireContains(
    readiness,
    "readabilityHandler",
    "The readiness runner must collect subprocess output asynchronously instead of waiting for EOF."
)
try requireContains(
    readiness,
    "outputData.append(data)",
    "The readiness runner must preserve subprocess output while commands are still running."
)
try requireContains(
    readiness,
    "Date().addingTimeInterval(2)",
    "Timed-out Xcode/CoreDevice commands need a short termination grace window."
)
try requireContains(
    readiness,
    "kill(process.processIdentifier, SIGKILL)",
    "Timed-out subprocesses must be force-killed if terminate() does not exit."
)
try requireContains(
    readiness,
    "func readinessStep(_ message: String)",
    "The readiness verifier must print checkpoints so long device/Xcode gates do not look frozen."
)
try requireContains(
    readiness,
    "readinessStep(\"Preparing temp source copy for generic iOS build settings\")",
    "The longest source-copy/build-settings phase must be visibly checkpointed."
)
try requireContains(
    readiness,
    "let physicalPrerequisitesFailed",
    "The physical readiness gate must identify when signing/device prerequisites already block runtime proof."
)
try requireContains(
    readiness,
    "Source/build contract refresh",
    "The readiness report must explicitly name skipped source refresh work when physical prerequisites fail."
)
try requireContains(
    readiness,
    "enum ReadinessStatus",
    "The readiness report must distinguish pass/fail gates from neutral information rows."
)
try requireContains(
    readiness,
    #"let label = check.status == .info ? "INFO" : (check.passed ? "PASS" : "FAIL")"#,
    "The readiness report must not print skipped/not-yet-checkable rows as fake PASS rows."
)
try requireContains(
    readiness,
    "status: provisioningProfilesAreRequiredNow ? .passFail : .info",
    "Provisioning profiles must be informational until the Apple account and Apple Development certificate are ready."
)
try requireContains(
    readiness,
    "name: \"Source/build contract refresh\",\n        passed: true,",
    "Skipped source/build refresh rows may stay non-blocking."
)
try requireContains(
    readiness,
    "status: .info",
    "Skipped source/build refresh rows must render as INFO, not PASS."
)
try requireContains(
    readiness,
    "Skipped because signing/device/Mac filter prerequisites already block physical proof",
    "The readiness gate must prioritize the real physical blockers instead of spending minutes on unrelated source refreshes."
)
try requireContains(
    readiness,
    "Checking macOS Network Filter runtime",
    "The physical readiness gate must visibly check the built Mac Network Filter runtime."
)
try requireContains(
    readiness,
    "Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift\", \"--require-ready\"",
    "The physical readiness gate must fail when the built Mac app cannot actually block browser traffic."
)
try requireContains(
    readiness,
    "name: \"macOS Network Filter runtime\"",
    "The physical readiness report must include a first-class Mac Network Filter runtime row."
)
try requireContains(
    readiness,
    "swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready",
    "The required validation checklist must include the Mac runtime diagnostic before iPhone install proof."
)
try requireContains(
    readiness,
    "timeoutSeconds: 60",
    "Default and temp source-copy subprocesses need a bounded timeout so readiness cannot disappear into repeated waits."
)
try requireContains(
    readiness,
    "timeoutSeconds: 120",
    "Xcode build-settings and Swift verifier checks need bounded but realistic timeouts to avoid false negatives."
)
try requireNotContains(
    readiness,
    "readDataToEndOfFile()",
    "The physical readiness verifier must not block forever waiting for a pipe EOF."
)
try requireContains(
    developmentStatus,
    "Physical Readiness Bounded Runner",
    "Development status must record the bounded physical-readiness runner pass."
)
try requireContains(
    physicalQA,
    "Physical Readiness Bounded Runner",
    "Physical QA must record the bounded physical-readiness runner pass."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd",
    "Mobbin references must cite the inspected Opal setup/status reference."
)

print("Physical readiness bounded runner verified: subprocess output is streamed, timed-out commands terminate, and the verifier no longer waits on readDataToEndOfFile().")
