import Foundation

enum SetDevelopmentTeamError: Error, CustomStringConvertible {
    case invalidArguments
    case invalidTeamId(String)
    case noDetectedTeamID(String)
    case multipleDetectedTeamIDs([String])
    case projectMissing(String)
    case noDevelopmentTeamSettings

    var description: String {
        switch self {
        case .invalidArguments:
            return "Usage: swift Tools/Signing/SetDevelopmentTeam.swift [--dry-run] TEAMID|--auto"
        case .invalidTeamId(let value):
            return "Invalid Apple team ID: \(value). Expected 10 letters/numbers, for example ABCD123456."
        case .noDetectedTeamID(let output):
            return "Could not auto-detect an Apple team ID from installed Apple Development signing identities or Xcode's local team cache. Open Xcode Settings -> Accounts, sign in, create or download an Apple Development certificate, then rerun with --auto. detection output: \(output.isEmpty ? "<empty>" : output)"
        case .multipleDetectedTeamIDs(let teamIDs):
            return "Multiple Apple team IDs were detected: \(teamIDs.joined(separator: ", ")). Rerun with the exact team ID instead of --auto."
        case .projectMissing(let path):
            return "Missing Xcode project file: \(path)"
        case .noDevelopmentTeamSettings:
            return "No DEVELOPMENT_TEAM settings found in ReFocus.xcodeproj/project.pbxproj."
        }
    }
}

struct DetectedTeam {
    let id: String
    let source: String
}

let arguments = Array(CommandLine.arguments.dropFirst())
let dryRun = arguments.contains("--dry-run")
let autoDetectTeam = arguments.contains("--auto")
let nonFlagArguments = arguments.filter { !$0.hasPrefix("--") }

func fail(_ error: SetDevelopmentTeamError) -> Never {
    FileHandle.standardError.write(Data("Set development team failed: \(error)\n".utf8))
    exit(1)
}

struct CommandResult {
    let status: Int32
    let output: String
}

func run(_ executable: String, _ arguments: [String]) -> CommandResult {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe

    do {
        try process.run()
    } catch {
        return CommandResult(status: 127, output: "Failed to run \(executable): \(error.localizedDescription)")
    }

    process.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    return CommandResult(
        status: process.terminationStatus,
        output: String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    )
}

func detectedDevelopmentTeamIDs(from output: String) -> [String] {
    guard let regex = try? NSRegularExpression(pattern: #"\(([A-Z0-9]{10})\)"#) else { return [] }
    var teamIDs = Set<String>()

    for line in output.split(separator: "\n").map(String.init) {
        guard line.localizedCaseInsensitiveContains("Apple Development")
            || line.localizedCaseInsensitiveContains("iPhone Developer") else {
            continue
        }

        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        for match in regex.matches(in: line, range: range) {
            guard let teamRange = Range(match.range(at: 1), in: line) else { continue }
            teamIDs.insert(String(line[teamRange]).uppercased())
        }
    }

    return teamIDs.sorted()
}

func detectedXcodeProvisioningTeamIDs(from output: String) -> [String] {
    guard let regex = try? NSRegularExpression(pattern: #"teamID = ([A-Z0-9]{10});"#) else { return [] }
    var teamIDs = Set<String>()
    let range = NSRange(output.startIndex..<output.endIndex, in: output)

    for match in regex.matches(in: output, range: range) {
        guard let teamRange = Range(match.range(at: 1), in: output) else { continue }
        teamIDs.insert(String(output[teamRange]).uppercased())
    }

    return teamIDs.sorted()
}

func autoDetectedTeam() throws -> DetectedTeam {
    let signing = run("/usr/bin/security", ["find-identity", "-v", "-p", "codesigning"])
    let teamIDs = detectedDevelopmentTeamIDs(from: signing.output)

    if teamIDs.count == 1, let teamID = teamIDs.first {
        return DetectedTeam(
            id: teamID,
            source: "auto-detected from installed Apple Development signing identity"
        )
    }

    if teamIDs.count > 1 {
        throw SetDevelopmentTeamError.multipleDetectedTeamIDs(teamIDs)
    }

    let xcodeTeams = run(
        "/usr/bin/defaults",
        ["read", "com.apple.dt.Xcode", "IDEProvisioningTeamByIdentifier"]
    )
    let cachedTeamIDs = detectedXcodeProvisioningTeamIDs(from: xcodeTeams.output)

    if cachedTeamIDs.count == 1, let teamID = cachedTeamIDs.first {
        return DetectedTeam(
            id: teamID,
            source: "auto-detected from Xcode's local provisioning team cache"
        )
    }

    if cachedTeamIDs.count > 1 {
        throw SetDevelopmentTeamError.multipleDetectedTeamIDs(cachedTeamIDs)
    }

    let detectionOutput = [
        "Apple Development signing identities: \(signing.output.isEmpty ? "<empty>" : signing.output)",
        "Xcode provisioning teams: \(xcodeTeams.output.isEmpty ? "<empty>" : xcodeTeams.output)"
    ].joined(separator: "\n")
    throw SetDevelopmentTeamError.noDetectedTeamID(detectionOutput)
}

guard ((autoDetectTeam && nonFlagArguments.isEmpty) || (!autoDetectTeam && nonFlagArguments.count == 1)),
      !arguments.contains("--help"),
      !arguments.contains("-h") else {
    fail(.invalidArguments)
}

let teamId: String
let teamSource: String
do {
    if autoDetectTeam {
        let detectedTeam = try autoDetectedTeam()
        teamId = detectedTeam.id
        teamSource = detectedTeam.source
    } else {
        teamId = nonFlagArguments[0].trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        teamSource = "provided argument"
    }
} catch let error as SetDevelopmentTeamError {
    fail(error)
} catch {
    FileHandle.standardError.write(Data("Set development team failed: \(error.localizedDescription)\n".utf8))
    exit(1)
}

let teamPattern = try NSRegularExpression(pattern: #"^[A-Z0-9]{10}$"#)
let teamRange = NSRange(teamId.startIndex..<teamId.endIndex, in: teamId)
guard teamPattern.firstMatch(in: teamId, range: teamRange) != nil else {
    fail(.invalidTeamId(teamId))
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let projectURL = root.appendingPathComponent("ReFocus.xcodeproj/project.pbxproj")
guard FileManager.default.fileExists(atPath: projectURL.path) else {
    fail(.projectMissing(projectURL.path))
}

do {
    let project = try String(contentsOf: projectURL, encoding: .utf8)
    let regex = try NSRegularExpression(pattern: #"DEVELOPMENT_TEAM = ([^;]*);"#)
    let fullRange = NSRange(project.startIndex..<project.endIndex, in: project)
    let matches = regex.matches(in: project, range: fullRange)

    guard !matches.isEmpty else {
        fail(.noDevelopmentTeamSettings)
    }

    let currentValues = matches.compactMap { match -> String? in
        guard let valueRange = Range(match.range(at: 1), in: project) else { return nil }
        return String(project[valueRange])
            .trimmingCharacters(in: CharacterSet(charactersIn: "\" "))
    }
    let emptyCount = currentValues.filter(\.isEmpty).count
    let configuredValues = Set(currentValues.filter { !$0.isEmpty })
    let updated = regex.stringByReplacingMatches(
        in: project,
        range: fullRange,
        withTemplate: "DEVELOPMENT_TEAM = \(teamId);"
    )

    print("ReFocus development team setup")
    print("==============================")
    print("Team: \(teamId)")
    print("Source: \(teamSource)")
    print("Settings found: \(matches.count)")
    print("Empty settings: \(emptyCount)")
    print("Existing configured teams: \(configuredValues.isEmpty ? "none" : configuredValues.sorted().joined(separator: ", "))")

    if updated == project {
        print("Already configured. No changes needed.")
        exit(0)
    }

    if dryRun {
        print("Dry run only. Would update all DEVELOPMENT_TEAM settings in ReFocus.xcodeproj/project.pbxproj.")
    } else {
        try updated.write(to: projectURL, atomically: true, encoding: .utf8)
        print("Updated all DEVELOPMENT_TEAM settings in ReFocus.xcodeproj/project.pbxproj.")
        print("Next: open Xcode once so Automatic Signing can create profiles, then rerun:")
        print("swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
    }
} catch {
    FileHandle.standardError.write(Data("Set development team failed: \(error.localizedDescription)\n".utf8))
    exit(1)
}
