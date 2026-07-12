import Foundation

struct CommandResult {
    let status: Int32
    let output: String
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func run(_ executable: String, _ arguments: [String], timeoutSeconds: TimeInterval = 180) -> CommandResult {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    process.currentDirectoryURL = root

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe

    do {
        try process.run()
    } catch {
        return CommandResult(status: 127, output: "Failed to run \(executable): \(error.localizedDescription)")
    }

    let deadline = Date().addingTimeInterval(timeoutSeconds)
    var timedOut = false

    while process.isRunning {
        if Date() >= deadline {
            timedOut = true
            process.terminate()
            break
        }
        usleep(100_000)
    }

    process.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    let output = String(data: data, encoding: .utf8) ?? ""
    return CommandResult(
        status: timedOut ? 124 : process.terminationStatus,
        output: timedOut ? "Timed out after \(Int(timeoutSeconds))s.\n\(output)" : output
    )
}

func isoTimestamp() -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.string(from: Date())
}

func folderTimestamp() -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "yyyyMMdd-HHmmss"
    return formatter.string(from: Date())
}

func write(_ text: String, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: url, atomically: true, encoding: .utf8)
}

func lines(startingWith prefix: String, in output: String) -> [String] {
    output
        .split(separator: "\n")
        .map(String.init)
        .filter { $0.hasPrefix(prefix) }
}

func firstMatch(for pattern: String, in output: String) -> String? {
    guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
    let range = NSRange(output.startIndex..<output.endIndex, in: output)
    guard let match = regex.firstMatch(in: output, range: range),
          let matchRange = Range(match.range, in: output) else {
        return nil
    }
    return String(output[matchRange])
}

func preferredPhysicalDeviceID(in output: String) -> String? {
    // xcodebuild accepts the hardware UDID from xctrace. Prefer it over CoreDevice's
    // service UUID so the generated command is the one a developer can paste.
    firstMatch(for: #"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}"#, in: output) ??
        firstMatch(for: #"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}"#, in: output)
}

func plainBlockingStatusBlock(in output: String) -> String {
    guard let startRange = output.range(of: "Blocking setup status"),
          let endRange = output.range(of: "\nReFocus physical device readiness", range: startRange.upperBound..<output.endIndex) else {
        return """
        Saved sites are ready. Blocking is not.
        Next: run `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` and fix the first failed setup row.
        """
    }

    return String(output[startRange.lowerBound..<endRange.lowerBound])
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

let outputRoot = root
    .appendingPathComponent("scratch/qa")
    .appendingPathComponent("physical-proof-handoff-\(folderTimestamp())", isDirectory: true)

let macRuntimeDiagnostic = run("/usr/bin/swift", ["Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift"], timeoutSeconds: 120)
let macRuntimePath = outputRoot.appendingPathComponent("mac-network-filter-runtime.txt")
try write(macRuntimeDiagnostic.output, to: macRuntimePath)

let readiness = run("/usr/bin/swift", ["Tools/Devices/VerifyPhysicalDeviceReadiness.swift"], timeoutSeconds: 240)
let readinessPath = outputRoot.appendingPathComponent("readiness-output.txt")
try write(readiness.output, to: readinessPath)

let failedChecks = lines(startingWith: "FAIL ", in: readiness.output)
let passedChecks = lines(startingWith: "PASS ", in: readiness.output)
let infoChecks = lines(startingWith: "INFO ", in: readiness.output)
let deviceID = preferredPhysicalDeviceID(in: readiness.output) ?? "<physical-device-id>"
let proofCommand = "REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=\(deviceID)' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios"
let plainStatusBlock = plainBlockingStatusBlock(in: readiness.output)

let status = readiness.status == 0 ? "READY_FOR_SIGNED_RUNTIME_PROOF" : "BLOCKED_BEFORE_PHYSICAL_PROOF"
let handoff = """
# ReFocus Physical Proof Handoff

Generated: \(isoTimestamp())
Status: \(status)

## Do First

\(plainStatusBlock)

After those rows pass, rerun:

```bash
swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift
```

## Current Gate

Readiness output: \(readinessPath.path)
Mac runtime diagnostic: \(macRuntimePath.path)

Passed checks:
\(passedChecks.isEmpty ? "- None" : passedChecks.map { "- \($0)" }.joined(separator: "\n"))

Failed checks:
\(failedChecks.isEmpty ? "- None" : failedChecks.map { "- \($0)" }.joined(separator: "\n"))

Info rows:
\(infoChecks.isEmpty ? "- None" : infoChecks.map { "- \($0)" }.joined(separator: "\n"))

## Setup Notes

- ReFocus team helper, if the project team is ever missing:
  - Preview: `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto`
  - Apply: `swift Tools/Signing/SetDevelopmentTeam.swift --auto`
  - Exact team fallback: `swift Tools/Signing/SetDevelopmentTeam.swift TEAMID`
- Xcode must be signed into a paid Apple Developer account with Network Extension enabled.
- Xcode must have an Apple Development certificate and Automatic Signing profiles for the app and extensions.
- iPhone must be unlocked, trusted, available to Xcode, and Developer Mode must be on.
- Mac browser blocking must pass this signed-runtime diagnostic:

```bash
swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready
```

## Next Command After The Gate Passes

```bash
\(proofCommand)
```

## Required Runtime Proof

1. Install the signed iPhone build on the physical iPhone.
2. Sign into the same paid/test Apple account on Mac and iPhone.
3. Authorize Screen Time and select at least one app/category.
4. Start the 60-second Runtime Proof Test and verify the selected app is shielded.
5. Verify the same timer and active website snapshot appears on Mac.
6. Create or enable a schedule and verify shields apply without the app foregrounded.
7. Enable the ReFocus Safari Content Blocker and verify root-domain plus subdomain blocking.
8. On macOS, add/remove a website and verify realtime sync appears on iPhone without relaunch.
9. Activate the signed macOS Network Filter and verify synced root-domain plus subdomain blocking.
10. Start Focus. Test a saved site in Chrome and Safari.
11. Stop/end protection and verify app shields and website rules relax.

## Mac Website Blocking Runtime

- Diagnostic: \(macRuntimePath.path)
- Required command after signing: `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready`
- Do not claim Chrome/Safari blocking until the signed app and embedded Network Filter pass this diagnostic, macOS registers the extension, Focus is active, and real browser navigation is observed.

## Boundary

Do not claim real iPhone blocking, Safari blocking, macOS Network Filter blocking, StoreKit purchase behavior, or live Mac/iPhone runtime sync until this checklist is completed on signed physical devices.
"""

let handoffPath = outputRoot.appendingPathComponent("handoff.md")
try write(handoff, to: handoffPath)

print("Physical proof handoff: \(status)")
print("Evidence folder: \(outputRoot.path)")
print("Handoff: \(handoffPath.path)")
print("Readiness output: \(readinessPath.path)")
print("Mac runtime diagnostic: \(macRuntimePath.path)")

if readiness.status != 0 {
    print("")
    print("Blocked checks:")
    for line in failedChecks {
        print("- \(line)")
    }
    exit(1)
}
