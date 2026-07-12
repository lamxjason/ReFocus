import Foundation

enum TempXcodeBuildWorkflowError: Error, CustomStringConvertible {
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
        throw TempXcodeBuildWorkflowError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TempXcodeBuildWorkflowError.missingContract(message)
    }
}

do {
    let scriptPath = "Tools/Release/build-xcode-from-temp-copy.sh"
    let script = try source(scriptPath)
    let agents = try source("AGENTS.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        script.contains("mktemp -d") &&
            script.contains("refocus-xcode-unblocked") &&
            script.contains("Documents/File Provider NSFileCoordinator") &&
            script.contains("copy_paths=(") &&
            script.contains("Copy tool: $COPY_TOOL"),
        "Temp build script must create an isolated temp source copy, print its copy tool, and explain the File Provider/Xcode hang it avoids."
    )

    for sourceRoot in [
        "\"Package.swift\"",
        "\"ReFocus.xcodeproj\"",
        "\"ReFocus\"",
        "\"ReFocusActivityReport\"",
        "\"ReFocusContentBlocker\"",
        "\"ReFocusDeviceMonitor\"",
        "\"ReFocusNetworkFilter\"",
        "\"ReFocusShield\"",
        "\"ReFocusWidget\""
    ] {
        try require(
            script.contains(sourceRoot),
            "Temp build script must copy build source root \(sourceRoot)."
        )
    }

    try require(
        script.contains("copy_source_path()") &&
            script.contains("run_copy_with_timeout()") &&
            script.contains("/usr/bin/ditto --norsrc") &&
            script.contains("REFOCUS_XCODE_COPY_TOOL") &&
            script.contains("REFOCUS_XCODE_COPY_TIMEOUT_SECONDS") &&
            script.contains("Copy timed out after") &&
            script.contains("rsync") &&
            script.contains(#"cd "$COPY_ROOT""#),
        "Temp build script must prefer ditto, keep rsync as fallback, bound each copy step, and run xcodebuild from the temp source root."
    )

    try require(
        script.contains("XCODEBUILD_BIN") &&
            script.contains(#"run "$XCODEBUILD_BIN" -list -project "$PROJECT""#) &&
            script.contains(#"-scheme "$SCHEME""#) &&
            script.contains(#"-destination "$IOS_DESTINATION""#) &&
            script.contains(#"-destination "$MACOS_DESTINATION""#) &&
            script.contains("CODE_SIGNING_ALLOWED=NO"),
        "Temp build script must support project listing, iOS simulator builds, and unsigned macOS builds."
    )

    try require(
        agents.contains(scriptPath) &&
            agents.contains("Documents/File Provider coordination hangs"),
        "AGENTS.md must point future agents at the temp-copy Xcode workflow."
    )

    try require(
        developmentStatus.contains("Temp Xcode Build Workflow") &&
            developmentStatus.contains(scriptPath) &&
            developmentStatus.contains("VerifyTempXcodeBuildWorkflowContract.swift") &&
            developmentStatus.contains("/tmp/refocus-xcode-unblocked"),
        "DEVELOPMENT_STATUS.md must record the temp-copy Xcode build workflow and verifier."
    )

    try require(
        designQA.contains("Temp Xcode Build Workflow") &&
            designQA.contains(scriptPath) &&
            designQA.contains("File Provider coordination metadata"),
        "DESIGN_QA.md must record why simulator/macOS visual proof uses the temp-copy workflow when the Documents path hangs."
    )

    try require(
        physicalQA.contains("Temp Xcode Build Workflow") &&
            physicalQA.contains(scriptPath) &&
            physicalQA.contains("not physical runtime proof"),
        "PHYSICAL_DEVICE_QA.md must keep temp-copy builds separate from physical runtime proof."
    )

    print("Temp Xcode build workflow verified: temp source copy, iOS/macOS/list commands, ledgers, and physical-proof boundary are recorded.")
} catch {
    let message = "Temp Xcode build workflow verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
