import Darwin
import Foundation

struct CommandResult {
    let command: String
    let status: Int32
    let output: String
}

enum ReadinessStatus {
    case passFail
    case info
}

struct ReadinessCheck {
    let name: String
    let passed: Bool
    let detail: String
    let status: ReadinessStatus

    init(name: String, passed: Bool, detail: String, status: ReadinessStatus = .passFail) {
        self.name = name
        self.passed = passed
        self.detail = detail
        self.status = status
    }
}

struct DeviceRecord {
    let identifier: String
    let state: String
    let model: String
    let source: String
    let rawLine: String
}

struct DeviceDiagnostic {
    let identifier: String
    let name: String
    let model: String
    let osVersion: String?
    let pairingState: String?
    let tunnelState: String?
    let developerModeStatus: String?
    let ddiServicesAvailable: Bool?

    var summary: String {
        var parts = ["\(name) (\(model))"]
        if let osVersion, !osVersion.isEmpty {
            parts.append("iOS \(osVersion)")
        }
        if let pairingState, !pairingState.isEmpty {
            parts.append("pairing \(pairingState)")
        }
        if let tunnelState, !tunnelState.isEmpty {
            parts.append("tunnel \(tunnelState)")
        }
        if let developerModeStatus, !developerModeStatus.isEmpty {
            parts.append("Developer Mode \(developerModeStatus)")
        }
        if let ddiServicesAvailable {
            parts.append("DDI services \(ddiServicesAvailable ? "available" : "unavailable")")
        }
        return parts.joined(separator: ", ")
    }
}

struct XcodeProvisioningTeam {
    let id: String
    let name: String
    let type: String
    let isFreeProvisioningTeam: Bool

    var canSignProtectedEntitlements: Bool {
        !isFreeProvisioningTeam &&
            !type.localizedCaseInsensitiveContains("personal")
    }

    var summary: String {
        "\(name) (\(id), \(type), \(isFreeProvisioningTeam ? "free" : "paid"))"
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let projectFile = root.appendingPathComponent("ReFocus.xcodeproj/project.pbxproj")
let preferredCopyTool = "/usr/bin/ditto"
let fallbackCopyTool = "/usr/bin/rsync"

func readinessStep(_ message: String) {
    FileHandle.standardOutput.write(Data("[readiness] \(message)\n".utf8))
}

func run(
    _ executable: String,
    _ arguments: [String],
    timeoutSeconds: TimeInterval = 60,
    currentDirectory: URL? = nil
) -> CommandResult {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    process.currentDirectoryURL = currentDirectory

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    let outputLock = NSLock()
    var outputData = Data()

    pipe.fileHandleForReading.readabilityHandler = { handle in
        let data = handle.availableData
        guard !data.isEmpty else { return }

        outputLock.lock()
        outputData.append(data)
        outputLock.unlock()
    }

    do {
        try process.run()
    } catch {
        pipe.fileHandleForReading.readabilityHandler = nil
        return CommandResult(
            command: ([executable] + arguments).joined(separator: " "),
            status: 127,
            output: "Failed to run command: \(error.localizedDescription)"
        )
    }

    let deadline = Date().addingTimeInterval(timeoutSeconds)
    var didTimeOut = false

    while process.isRunning {
        if Date() >= deadline {
            didTimeOut = true
            process.terminate()
            let hardKillDeadline = Date().addingTimeInterval(2)
            while process.isRunning && Date() < hardKillDeadline {
                usleep(100_000)
            }
            if process.isRunning {
                kill(process.processIdentifier, SIGKILL)
            }
            break
        }
        usleep(100_000)
    }

    process.waitUntilExit()
    usleep(100_000)
    pipe.fileHandleForReading.readabilityHandler = nil

    outputLock.lock()
    let capturedOutput = outputData
    outputLock.unlock()

    let output = String(data: capturedOutput, encoding: .utf8) ?? ""
    let trimmedOutput = output.trimmingCharacters(in: .whitespacesAndNewlines)
    return CommandResult(
        command: ([executable] + arguments).joined(separator: " "),
        status: didTimeOut ? 124 : process.terminationStatus,
        output: didTimeOut
            ? "Timed out after \(Int(timeoutSeconds))s. \(trimmedOutput)"
            : trimmedOutput
    )
}

func makeTemporaryXcodeSourceCopy() -> (url: URL?, detail: String) {
    let tempParent = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    var template = tempParent
        .appendingPathComponent("refocus-physical-readiness.XXXXXX", isDirectory: true)
        .path
    guard let rawTemplate = template.withUTF8({ buffer -> UnsafeMutablePointer<CChar>? in
        let pointer = UnsafeMutablePointer<CChar>.allocate(capacity: buffer.count + 1)
        for index in 0..<buffer.count {
            pointer[index] = CChar(bitPattern: buffer[index])
        }
        pointer[buffer.count] = 0
        return pointer
    }) else {
        return (nil, "Could not allocate temporary source path.")
    }
    defer { rawTemplate.deallocate() }

    guard let createdPath = mkdtemp(rawTemplate) else {
        return (nil, "Could not create temporary source path.")
    }

    let copyRoot = URL(fileURLWithPath: String(cString: createdPath), isDirectory: true)
    let paths = [
        "Package.swift",
        "ReFocus.xcodeproj",
        "ReFocus",
        "ReFocusActivityReport",
        "ReFocusContentBlocker",
        "ReFocusDeviceMonitor",
        "ReFocusNetworkFilter",
        "ReFocusShield",
        "ReFocusWidget"
    ]

    var copied: [String] = []
    var failures: [String] = []

    for path in paths {
        let sourceURL = root.appendingPathComponent(path)
        guard FileManager.default.fileExists(atPath: sourceURL.path) else {
            continue
        }

        readinessStep("Copying \(path) into temp source")
        let destinationURL = copyRoot.appendingPathComponent(path)
        let result: CommandResult
        if FileManager.default.isExecutableFile(atPath: preferredCopyTool) {
            result = run(
                preferredCopyTool,
                ["--norsrc", sourceURL.path, destinationURL.path],
                timeoutSeconds: 60
            )
        } else {
            result = run(
                fallbackCopyTool,
                ["-a", "--exclude", ".DS_Store", sourceURL.path, copyRoot.path + "/"],
                timeoutSeconds: 60
            )
        }

        if result.status == 0 {
            copied.append(path)
        } else {
            failures.append("\(path): \(result.output)")
        }
    }

    if failures.isEmpty {
        return (
            copyRoot,
            "using temp source copy \(copyRoot.path) with \(copied.joined(separator: ", "))"
        )
    }

    return (
        nil,
        "temporary source copy failed at \(copyRoot.path): \(failures.joined(separator: " | "))"
    )
}

func projectDevelopmentTeams() throws -> [String] {
    let project = try String(contentsOf: projectFile, encoding: .utf8)
    let pattern = #"DEVELOPMENT_TEAM = ([^;]*);"#
    let regex = try NSRegularExpression(pattern: pattern)
    let range = NSRange(project.startIndex..<project.endIndex, in: project)

    return regex.matches(in: project, range: range).compactMap { match in
        guard let valueRange = Range(match.range(at: 1), in: project) else { return nil }
        return String(project[valueRange])
            .trimmingCharacters(in: CharacterSet(charactersIn: "\" "))
    }
}

func parseDevicectlDevices(_ output: String) -> [DeviceRecord] {
    let pattern = #"([0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12})\s+([A-Za-z-]+)\s+(.+)$"#
    guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

    return output.split(separator: "\n").compactMap { lineSubsequence in
        let line = String(lineSubsequence)
        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        guard let match = regex.firstMatch(in: line, range: range),
              let identifierRange = Range(match.range(at: 1), in: line),
              let stateRange = Range(match.range(at: 2), in: line),
              let modelRange = Range(match.range(at: 3), in: line) else {
            return nil
        }

        let model = String(line[modelRange])
        guard model.localizedCaseInsensitiveContains("iPhone")
            || model.localizedCaseInsensitiveContains("iPad") else {
            return nil
        }

        return DeviceRecord(
            identifier: String(line[identifierRange]),
            state: String(line[stateRange]).lowercased(),
            model: model,
            source: "devicectl",
            rawLine: line.trimmingCharacters(in: .whitespaces)
        )
    }
}

func parseXctraceDevices(_ output: String) -> [DeviceRecord] {
    var section = ""
    var records: [DeviceRecord] = []
    let pattern = #"^(.+?)\s+\(([^()]+)\)\s+\(([0-9A-Fa-f-]+)\)$"#
    let regex = try? NSRegularExpression(pattern: pattern)

    for lineSubsequence in output.split(separator: "\n") {
        let line = String(lineSubsequence).trimmingCharacters(in: .whitespaces)
        if line.hasPrefix("== ") {
            section = line
            continue
        }

        guard section == "== Devices ==" || section == "== Devices Offline ==" else {
            continue
        }

        guard line.localizedCaseInsensitiveContains("iPhone")
            || line.localizedCaseInsensitiveContains("iPad") else {
            continue
        }

        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        if let regex, let match = regex.firstMatch(in: line, range: range),
           let identifierRange = Range(match.range(at: 3), in: line) {
            records.append(
                DeviceRecord(
                    identifier: String(line[identifierRange]),
                    state: section == "== Devices ==" ? "available" : "offline",
                    model: line,
                    source: "xctrace",
                    rawLine: line
                )
            )
        }
    }

    return records
}

func isXcodeHardwareUDID(_ identifier: String) -> Bool {
    identifier.range(
        of: #"^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}$"#,
        options: .regularExpression
    ) != nil
}

func preferredXcodebuildPhysicalDevice(from records: [DeviceRecord]) -> DeviceRecord? {
    records.first {
        $0.source == "xctrace" &&
            $0.state == "available" &&
            isXcodeHardwareUDID($0.identifier)
    } ??
        records.first {
            $0.source == "xctrace" &&
                isXcodeHardwareUDID($0.identifier)
        } ??
        records.first { $0.source == "devicectl" && $0.state == "available" } ??
        records.first { $0.source == "devicectl" } ??
        records.first
}

func nestedDictionary(_ dictionary: [String: Any], _ key: String) -> [String: Any] {
    dictionary[key] as? [String: Any] ?? [:]
}

func stringValue(_ dictionary: [String: Any], _ key: String) -> String? {
    dictionary[key] as? String
}

func boolValue(_ dictionary: [String: Any], _ key: String) -> Bool? {
    dictionary[key] as? Bool
}

func parseDevicectlDiagnostics(from url: URL) -> [DeviceDiagnostic] {
    guard let data = try? Data(contentsOf: url),
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let result = json["result"] as? [String: Any],
          let devices = result["devices"] as? [[String: Any]] else {
        return []
    }

    return devices.compactMap { device in
        let hardware = nestedDictionary(device, "hardwareProperties")
        let properties = nestedDictionary(device, "deviceProperties")
        let connection = nestedDictionary(device, "connectionProperties")
        let deviceType = stringValue(hardware, "deviceType") ?? ""

        guard deviceType.localizedCaseInsensitiveContains("iPhone")
            || deviceType.localizedCaseInsensitiveContains("iPad") else {
            return nil
        }

        return DeviceDiagnostic(
            identifier: stringValue(device, "identifier") ?? stringValue(hardware, "udid") ?? "<unknown>",
            name: stringValue(properties, "name") ?? "<unnamed>",
            model: stringValue(hardware, "marketingName") ?? stringValue(hardware, "productType") ?? deviceType,
            osVersion: stringValue(properties, "osVersionNumber"),
            pairingState: stringValue(connection, "pairingState"),
            tunnelState: stringValue(connection, "tunnelState"),
            developerModeStatus: stringValue(properties, "developerModeStatus"),
            ddiServicesAvailable: boolValue(properties, "ddiServicesAvailable")
        )
    }
}

func buildSetting(_ key: String, in output: String) -> String? {
    output.split(separator: "\n").compactMap { line -> String? in
        let parts = line.split(separator: "=", maxSplits: 1).map {
            String($0).trimmingCharacters(in: .whitespaces)
        }
        guard parts.count == 2, parts[0] == key else { return nil }
        return parts[1]
    }.first
}

func localProvisioningProfileURLs() -> [URL] {
    let home = FileManager.default.homeDirectoryForCurrentUser
    let directories = [
        home.appendingPathComponent("Library/MobileDevice/Provisioning Profiles", isDirectory: true),
        home.appendingPathComponent("Library/Developer/Xcode/UserData/Provisioning Profiles", isDirectory: true)
    ]

    return directories.flatMap { directory -> [URL] in
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return contents.filter { url in
            url.pathExtension == "mobileprovision" || url.pathExtension == "provisionprofile"
        }
    }
}

func parseXcodeProvisioningTeams(_ output: String) -> [XcodeProvisioningTeam] {
    let pattern = #"isFreeProvisioningTeam = ([01]);\s*teamID = ([A-Z0-9]{10});\s*teamName = "?([^";]+)"?;\s*teamType = "?([^";]+)"?;"#
    guard let regex = try? NSRegularExpression(
        pattern: pattern,
        options: [.dotMatchesLineSeparators]
    ) else {
        return []
    }

    let range = NSRange(output.startIndex..<output.endIndex, in: output)
    return regex.matches(in: output, range: range).compactMap { match in
        guard let freeRange = Range(match.range(at: 1), in: output),
              let idRange = Range(match.range(at: 2), in: output),
              let nameRange = Range(match.range(at: 3), in: output),
              let typeRange = Range(match.range(at: 4), in: output) else {
            return nil
        }

        return XcodeProvisioningTeam(
            id: String(output[idRange]),
            name: String(output[nameRange]),
            type: String(output[typeRange]),
            isFreeProvisioningTeam: String(output[freeRange]) == "1"
        )
    }
}

var checks: [ReadinessCheck] = []
var developerAccountIsReady = false
var developmentTeamIsReady = false
var signingIdentityIsReady = false

readinessStep("Checking Xcode SDK support")
let xcodeVersion = run("/usr/bin/xcodebuild", ["-version"])
let sdks = run("/usr/bin/xcodebuild", ["-showsdks"])
let hasIOSSdk = sdks.output.contains("iOS SDKs:") && sdks.output.contains("-sdk iphoneos")
let hasIOSSimulatorSdk = sdks.output.contains("iOS Simulator SDKs:") && sdks.output.contains("-sdk iphonesimulator")

checks.append(ReadinessCheck(
    name: "Xcode iOS platform support",
    passed: xcodeVersion.status == 0 && sdks.status == 0 && hasIOSSdk && hasIOSSimulatorSdk,
    detail: xcodeVersion.status == 0 && sdks.status == 0
        ? "\(xcodeVersion.output.replacingOccurrences(of: "\n", with: ", ")); iOS SDK \(hasIOSSdk ? "present" : "missing"), iOS Simulator SDK \(hasIOSSimulatorSdk ? "present" : "missing")."
        : "Could not inspect Xcode platform support. xcodebuild -version status \(xcodeVersion.status), -showsdks status \(sdks.status)."
))

readinessStep("Checking Xcode development team settings")
do {
    let teams = try projectDevelopmentTeams()
    let emptyTeamCount = teams.filter(\.isEmpty).count
    let configuredTeams = Set(teams.filter { !$0.isEmpty })

    if teams.isEmpty {
        checks.append(ReadinessCheck(
            name: "Xcode development team",
            passed: false,
            detail: "No DEVELOPMENT_TEAM settings found in ReFocus.xcodeproj/project.pbxproj."
        ))
    } else if emptyTeamCount > 0 {
        checks.append(ReadinessCheck(
            name: "Xcode development team",
            passed: false,
            detail: "\(emptyTeamCount) DEVELOPMENT_TEAM setting(s) are empty. Set the Apple team for ReFocus, ReFocusContentBlocker, ReFocusDeviceMonitor, and ReFocusNetworkFilter. Try: swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto"
        ))
    } else {
        developmentTeamIsReady = true
        checks.append(ReadinessCheck(
            name: "Xcode development team",
            passed: true,
            detail: "Configured team(s): \(configuredTeams.sorted().joined(separator: ", "))."
        ))
    }
} catch {
    checks.append(ReadinessCheck(
        name: "Xcode development team",
        passed: false,
        detail: "Could not read \(projectFile.path): \(error.localizedDescription)"
    ))
}

readinessStep("Checking Apple Developer account access")
let xcodeProvisioningTeams = run(
    "/usr/bin/defaults",
    ["read", "com.apple.dt.Xcode", "IDEProvisioningTeamByIdentifier"]
)
let cachedProvisioningTeams = xcodeProvisioningTeams.status == 0
    ? parseXcodeProvisioningTeams(xcodeProvisioningTeams.output)
    : []
let protectedEntitlementTeams = cachedProvisioningTeams.filter(\.canSignProtectedEntitlements)
developerAccountIsReady = !protectedEntitlementTeams.isEmpty
let xcodeTeamDetail: String
if xcodeProvisioningTeams.status != 0 {
    xcodeTeamDetail = "No Xcode provisioning team cache is available. Open Xcode Settings -> Accounts and sign into the Apple Developer account."
} else if cachedProvisioningTeams.isEmpty {
    xcodeTeamDetail = "Xcode account cache exists, but no usable provisioning teams were parsed. Output: \(xcodeProvisioningTeams.output.isEmpty ? "<empty>" : xcodeProvisioningTeams.output)"
} else if developerAccountIsReady {
    xcodeTeamDetail = "Protected-entitlement team(s): \(protectedEntitlementTeams.map(\.summary).joined(separator: ", "))."
} else {
    xcodeTeamDetail = "Only free/personal team(s) found: \(cachedProvisioningTeams.map(\.summary).joined(separator: ", ")). Network Filter signing needs a paid Apple Developer account with the Network Extension capability enabled."
}

checks.append(ReadinessCheck(
    name: "Apple Developer account",
    passed: developerAccountIsReady,
    detail: xcodeTeamDetail
))

readinessStep("Checking local Apple Development signing identity")
let signing = run("/usr/bin/security", ["find-identity", "-v", "-p", "codesigning"])
let hasAppleDevelopmentIdentity = signing.output.localizedCaseInsensitiveContains("Apple Development")
    || signing.output.localizedCaseInsensitiveContains("iPhone Developer")
signingIdentityIsReady = signing.status == 0 && hasAppleDevelopmentIdentity

checks.append(ReadinessCheck(
    name: "Apple Development signing identity",
    passed: signingIdentityIsReady,
    detail: hasAppleDevelopmentIdentity
        ? "A valid Apple Development signing identity is installed."
        : "No valid Apple Development signing identity was found. Output: \(signing.output.isEmpty ? "<empty>" : signing.output)"
))

readinessStep("Checking local provisioning profiles")
let provisioningProfiles = localProvisioningProfileURLs()
let provisioningProfilesAreRequiredNow = developmentTeamIsReady && signingIdentityIsReady
checks.append(ReadinessCheck(
    name: "Apple provisioning profiles",
    passed: !provisioningProfilesAreRequiredNow || !provisioningProfiles.isEmpty,
    detail: provisioningProfiles.isEmpty
        ? "No local provisioning profiles were found. After Xcode has an Apple account, a development team, and an Apple Development certificate, Automatic Signing should create profiles for ReFocus, ReFocusContentBlocker, ReFocusDeviceMonitor, and ReFocusNetworkFilter."
        : "\(provisioningProfiles.count) local provisioning profile(s) found.",
    status: provisioningProfilesAreRequiredNow ? .passFail : .info
))

readinessStep("Checking macOS Network Filter runtime")
let macNetworkFilterRuntime = run(
    "/usr/bin/swift",
    ["Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift", "--require-ready"],
    timeoutSeconds: 120
)
checks.append(ReadinessCheck(
    name: "macOS Network Filter runtime",
    passed: macNetworkFilterRuntime.status == 0,
    detail: macNetworkFilterRuntime.status == 0
        ? macNetworkFilterRuntime.output
        : "Mac browser blocking is not ready. \(macNetworkFilterRuntime.output)"
))

let devicectlJSONURL = URL(fileURLWithPath: NSTemporaryDirectory())
    .appendingPathComponent("refocus-devicectl-\(UUID().uuidString).json")
readinessStep("Checking physical iOS device visibility")
let devicectl = run("/usr/bin/xcrun", ["devicectl", "list", "devices", "--json-output", devicectlJSONURL.path])
let devicectlDiagnostics = parseDevicectlDiagnostics(from: devicectlJSONURL)
try? FileManager.default.removeItem(at: devicectlJSONURL)
let xctrace = run("/usr/bin/xcrun", ["xctrace", "list", "devices"])
let physicalDevices = parseDevicectlDevices(devicectl.output) + parseXctraceDevices(xctrace.output)
let availableDevices = physicalDevices.filter { $0.state == "available" }
let unavailableDevices = physicalDevices.filter { $0.state != "available" }
let developerModeBlockedDevices = devicectl.output
    .split(separator: "\n")
    .map(String.init)
    .filter { line in
        (line.localizedCaseInsensitiveContains("iphone") || line.localizedCaseInsensitiveContains("ipad"))
            && line.localizedCaseInsensitiveContains("no DDI")
    }

if let device = availableDevices.first {
    checks.append(ReadinessCheck(
        name: "Physical iOS device",
        passed: true,
        detail: "Available physical device: \(device.rawLine)"
    ))
} else if !unavailableDevices.isEmpty {
    let diagnosticDetails = devicectlDiagnostics.map(\.summary).joined(separator: " | ")
    let details = unavailableDevices.map { "\($0.source): \($0.rawLine)" }.joined(separator: " | ")
    checks.append(ReadinessCheck(
        name: "Physical iOS device",
        passed: false,
        detail: "Physical device is visible but not available: \(details). \(diagnosticDetails.isEmpty ? "" : "CoreDevice details: \(diagnosticDetails). ")Unlock it, trust this Mac, and keep it online."
    ))
} else if devicectl.status != 0 || xctrace.status != 0 {
    checks.append(ReadinessCheck(
        name: "Physical iOS device",
        passed: false,
        detail: "Device listing failed. devicectl status \(devicectl.status), xctrace status \(xctrace.status)."
    ))
} else {
    checks.append(ReadinessCheck(
        name: "Physical iOS device",
        passed: false,
        detail: "No physical iPhone or iPad is visible. Connect, unlock, and trust a device."
    ))
}

let developerModeDisabledDevices = devicectlDiagnostics.filter {
    $0.developerModeStatus?.localizedCaseInsensitiveContains("disabled") == true
}
let ddiUnavailableDevices = devicectlDiagnostics.filter { $0.ddiServicesAvailable == false }

if !developerModeDisabledDevices.isEmpty {
    checks.append(ReadinessCheck(
        name: "Physical iOS developer mode",
        passed: false,
        detail: "Developer Mode is disabled for: \(developerModeDisabledDevices.map(\.summary).joined(separator: " | ")). Enable it on the device in Settings -> Privacy & Security, then reconnect/unlock it."
    ))
} else if !ddiUnavailableDevices.isEmpty {
    checks.append(ReadinessCheck(
        name: "Physical iOS developer mode",
        passed: false,
        detail: "CoreDevice reports unavailable Developer Disk Image services for: \(ddiUnavailableDevices.map(\.summary).joined(separator: " | ")). Confirm Developer Mode is enabled and the installed Xcode supports this iOS version."
    ))
} else if developerModeBlockedDevices.isEmpty {
    checks.append(ReadinessCheck(
        name: "Physical iOS developer mode",
        passed: !availableDevices.isEmpty,
        detail: availableDevices.isEmpty
            ? "No deployable physical iOS device is currently available to check Developer Mode."
            : "Connected physical device does not report a missing Developer Disk Image."
    ))
} else {
    checks.append(ReadinessCheck(
        name: "Physical iOS developer mode",
        passed: false,
        detail: "CoreDevice reports no DDI for: \(developerModeBlockedDevices.joined(separator: " | ")). Xcode cannot install until Developer Mode is enabled on the device in Settings -> Privacy & Security."
    ))
}

let prerequisiteGateNames = [
    "Apple Developer account",
    "Xcode development team",
    "Apple Development signing identity",
    "macOS Network Filter runtime",
    "Physical iOS device",
    "Physical iOS developer mode"
]
let physicalPrerequisitesFailed = checks.contains { check in
    prerequisiteGateNames.contains(check.name) && !check.passed
}

func checkPassed(_ name: String) -> Bool {
    checks.first { $0.name == name }?.passed == true
}

func plainBlockingNextSentence(
    developerAccountIsReady: Bool,
    developmentTeamIsReady: Bool,
    signingIdentityIsReady: Bool,
    macNetworkFilterIsReady: Bool,
    physicalDeviceIsReady: Bool,
    developerModeIsReady: Bool
) -> String {
    if !developerAccountIsReady {
        return "Next: sign into a paid Apple Developer account, create an Apple Development certificate, then run one blocking check."
    }
    if !developmentTeamIsReady {
        return "Next: set the ReFocus team, create an Apple Development certificate, then run one blocking check."
    }
    if !signingIdentityIsReady && !developerModeIsReady {
        return "Next: create an Apple Development certificate, enable iPhone Developer Mode, then run one blocking check."
    }
    if !signingIdentityIsReady {
        return "Next: create an Apple Development certificate, then run one blocking check."
    }
    if !physicalDeviceIsReady || !developerModeIsReady {
        return "Next: enable iPhone Developer Mode and reconnect, then run one blocking check."
    }
    if !macNetworkFilterIsReady {
        return "Next: finish Mac filter signing, then run one blocking check."
    }
    return "Next: run one blocking check."
}

func plainBlockingSetupActions(
    developerAccountIsReady: Bool,
    developmentTeamIsReady: Bool,
    signingIdentityIsReady: Bool,
    macNetworkFilterIsReady: Bool,
    physicalDeviceIsReady: Bool,
    developerModeIsReady: Bool
) -> [String] {
    var actions: [String] = []
    if !developerAccountIsReady {
        actions.append("Xcode: sign into a paid Apple Developer account with Network Extension enabled.")
    }
    if !developmentTeamIsReady {
        actions.append("ReFocus: run swift Tools/Signing/SetDevelopmentTeam.swift --auto")
    }
    if !signingIdentityIsReady {
        actions.append("Xcode: create an Apple Development certificate.")
    }
    if !physicalDeviceIsReady || !developerModeIsReady {
        actions.append("iPhone: unlock, trust this Mac, turn on Developer Mode, and reconnect.")
    }
    if !macNetworkFilterIsReady {
        actions.append("Mac: run swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready")
    }
    let setupIsReady = developerAccountIsReady &&
        developmentTeamIsReady &&
        signingIdentityIsReady &&
        macNetworkFilterIsReady &&
        physicalDeviceIsReady &&
        developerModeIsReady
    if setupIsReady {
        actions.append("Start Focus, then test a saved site in Chrome and Safari.")
    } else {
        actions.append("After these pass: start Focus and test a saved site in Chrome and Safari.")
    }
    return actions
}

if physicalPrerequisitesFailed {
    checks.append(ReadinessCheck(
        name: "Source/build contract refresh",
        passed: true,
        detail: "Skipped because signing/device/Mac filter prerequisites already block physical proof. Run source contracts separately after Apple team, signing identity, Mac Network Filter readiness, available iPhone, and Developer Mode are fixed.",
        status: .info
    ))
} else {
    readinessStep("Preparing temp source copy for generic iOS build settings")
    let tempBuildSettingsSource = makeTemporaryXcodeSourceCopy()
    let buildSettingsWorkingDirectory = tempBuildSettingsSource.url ?? root
    readinessStep("Checking generic iOS signing build settings")
    let buildSettings = run("/usr/bin/xcodebuild", [
        "-project", "ReFocus.xcodeproj",
        "-scheme", "ReFocus",
        "-destination", "generic/platform=iOS",
        "-showBuildSettings"
    ], timeoutSeconds: 120, currentDirectory: buildSettingsWorkingDirectory)

    let bundleID = buildSetting("PRODUCT_BUNDLE_IDENTIFIER", in: buildSettings.output)
    let codeSignIdentity = buildSetting("CODE_SIGN_IDENTITY", in: buildSettings.output)
    let signingRequired = buildSetting("CODE_SIGNING_REQUIRED", in: buildSettings.output)
    let provisioningRequired = buildSetting("PROVISIONING_PROFILE_REQUIRED", in: buildSettings.output)

    checks.append(ReadinessCheck(
        name: "Generic iOS signing build settings",
        passed: buildSettings.status == 0
            && bundleID != nil
            && codeSignIdentity == "Apple Development"
            && signingRequired == "YES"
            && provisioningRequired == "YES",
        detail: buildSettings.status == 0
            ? "Bundle \(bundleID ?? "<missing>"), identity \(codeSignIdentity ?? "<missing>"), signing required \(signingRequired ?? "<missing>"), provisioning required \(provisioningRequired ?? "<missing>"); \(tempBuildSettingsSource.detail)."
            : "xcodebuild -showBuildSettings failed after the temp-copy 120s timeout/window (\(tempBuildSettingsSource.detail)): \(buildSettings.output)"
    ))

    readinessStep("Checking blocking entitlement mapping")
    let entitlements = run(
        "/usr/bin/swift",
        ["Tools/Entitlements/VerifyEntitlements.swift"],
        timeoutSeconds: 120
    )
    checks.append(ReadinessCheck(
        name: "Blocking entitlements mapping",
        passed: entitlements.status == 0,
        detail: entitlements.status == 0
            ? entitlements.output
            : "Entitlement verifier failed: \(entitlements.output)"
    ))

    readinessStep("Checking iOS app extension embedding")
    let extensionEmbedding = run(
        "/usr/bin/swift",
        ["Tools/Enforcement/VerifyAppExtensionEmbedding.swift"],
        timeoutSeconds: 120
    )
    checks.append(ReadinessCheck(
        name: "iOS app extension embedding",
        passed: extensionEmbedding.status == 0,
        detail: extensionEmbedding.status == 0
            ? extensionEmbedding.output
            : "App extension embedding verifier failed: \(extensionEmbedding.output)"
    ))

    readinessStep("Checking macOS Network Filter provider wiring")
    let macFilterProvider = run(
        "/usr/bin/swift",
        ["Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift"],
        timeoutSeconds: 120
    )
    checks.append(ReadinessCheck(
        name: "macOS Network Filter provider wiring",
        passed: macFilterProvider.status == 0,
        detail: macFilterProvider.status == 0
            ? macFilterProvider.output
            : "macOS Network Filter provider verifier failed: \(macFilterProvider.output)"
    ))
}

if physicalPrerequisitesFailed {
    let macNetworkFilterIsReady = checkPassed("macOS Network Filter runtime")
    let physicalDeviceIsReady = checkPassed("Physical iOS device")
    let developerModeIsReady = checkPassed("Physical iOS developer mode")
    let plainActions = plainBlockingSetupActions(
        developerAccountIsReady: developerAccountIsReady,
        developmentTeamIsReady: developmentTeamIsReady,
        signingIdentityIsReady: signingIdentityIsReady,
        macNetworkFilterIsReady: macNetworkFilterIsReady,
        physicalDeviceIsReady: physicalDeviceIsReady,
        developerModeIsReady: developerModeIsReady
    )

    print("Blocking setup status")
    print("---------------------")
    print("Saved sites are ready. Blocking is not.")
    print(plainBlockingNextSentence(
        developerAccountIsReady: developerAccountIsReady,
        developmentTeamIsReady: developmentTeamIsReady,
        signingIdentityIsReady: signingIdentityIsReady,
        macNetworkFilterIsReady: macNetworkFilterIsReady,
        physicalDeviceIsReady: physicalDeviceIsReady,
        developerModeIsReady: developerModeIsReady
    ))
    for (index, action) in plainActions.enumerated() {
        print("\(index + 1). \(action)")
    }
    print("")
}

print("ReFocus physical device readiness")
print("=================================")

for check in checks {
    let label = check.status == .info ? "INFO" : (check.passed ? "PASS" : "FAIL")
    print("\(label) \(check.name): \(check.detail)")
}

let failedChecks = checks.filter { !$0.passed }

print("")
print("Required physical validation once this passes")
print("---------------------------------------------")
print("0. Finish local signing setup:")
print("   - In Xcode Settings -> Accounts, sign into the Apple Developer account.")
if developmentTeamIsReady {
    print("   - ReFocus project team is configured.")
} else {
    print("   - Preview the detected team change: swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto")
    print("   - Set the detected team on every target: swift Tools/Signing/SetDevelopmentTeam.swift --auto")
    print("   - If auto-detect finds multiple teams, use the exact team: swift Tools/Signing/SetDevelopmentTeam.swift TEAMID")
}
if signingIdentityIsReady {
    print("   - Apple Development certificate is installed.")
} else {
    print("   - Create or download an Apple Development certificate.")
}
print("   - Let Automatic Signing create development provisioning profiles for the app and extensions.")
print("1. Rebuild and verify the signed Mac app:")
print("   swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready")
print("2. Build/install on the physical iPhone:")
if let device = preferredXcodebuildPhysicalDevice(from: physicalDevices) {
    print("   REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=\(device.identifier)' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios")
    if device.source == "xctrace" && isXcodeHardwareUDID(device.identifier) {
        print("   - Uses the iPhone hardware UDID from xctrace; CoreDevice IDs above are diagnostics.")
    } else {
        print("   - Falls back to the CoreDevice ID because xctrace did not report a hardware UDID.")
    }
} else {
    print("   REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=<physical-device-id>' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios")
}
print("3. Enable Developer Mode on the device if Xcode reports Developer Mode disabled, then reconnect/unlock it.")
print("4. In the installed app, sign in with the same paid/test Apple account used on macOS.")
print("5. Authorize Screen Time and select at least one app/category.")
print("6. Select a focus mode with app/category and website targets, start a focus session, and verify the selected app is shielded.")
print("7. Verify the same timer state appears on the Mac and that the synced active_session_id and active_website_domains snapshot match the selected focus session/mode.")
print("8. Create or enable a schedule with app/category picks, wait for its interval, and verify DeviceActivity schedule shields apply without the app foregrounded.")
print("9. Enable the ReFocus Safari Content Blocker in iOS Settings, add a website, refresh rules, and verify Safari blocks the root domain and a subdomain during active protection.")
print("10. On macOS, sign into the same account, add/remove a website, and verify realtime sync appears on iPhone without relaunch.")
print("11. On macOS, install a signed build with the Network Filter extension, activate the filter, and verify a synced blocked domain plus subdomain are dropped during active protection.")
print("12. Stop the session or wait for the schedule to end and verify app shields and website rules relax as expected.")

if failedChecks.isEmpty {
    print("")
    print("Ready for physical iOS install and blocking validation.")
} else {
    print("")
    print("Not ready for physical blocking proof. Fix the failed checks above before claiming Screen Time/Safari blocking works on a real device.")
    exit(1)
}
