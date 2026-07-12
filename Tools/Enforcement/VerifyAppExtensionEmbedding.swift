import Foundation

enum AppExtensionEmbeddingError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected app-extension embedding contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let projectPath = "ReFocus.xcodeproj/project.pbxproj"

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AppExtensionEmbeddingError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw AppExtensionEmbeddingError.missingPattern(message)
    }
}

let project = try contents(of: projectPath)
let iOSExtensionTargets = ["ReFocusContentBlocker", "ReFocusDeviceMonitor"]
let projectLines = project.split(separator: "\n").map(String.init)

func embeddedAppExtensionBuildFileIsIOSFiltered(_ target: String) -> Bool {
    projectLines.contains { line in
        line.contains("\(target).appex in Embed App Extensions") &&
        (
            line.contains("platformFilter = ios;") ||
            line.contains("platformFilters = (ios") ||
            line.contains("platformFilters = ( ios")
        )
    }
}

for target in iOSExtensionTargets {
    try require(
        project.contains("/* \(target) */ = {\n\t\t\tisa = PBXNativeTarget;") ||
        project.contains("/* \(target) */ = {\r\n\t\t\tisa = PBXNativeTarget;"),
        "\(target) must be declared as a native extension target."
    )
    try require(
        project.contains("\(target).appex in Embed App Extensions"),
        "\(target).appex must be included in the main app's Embed App Extensions build phase."
    )
    try require(
        project.contains("target = ") && project.contains("/* \(target) */;\n\t\t\ttargetProxy"),
        "The main ReFocus target must depend on \(target) so clean app builds produce the embedded extension."
    )
}

try require(
    project.contains("dstSubfolderSpec = 13;") &&
    project.contains("name = \"Embed App Extensions\";"),
    "The app must embed iOS extensions into PlugIns with an iOS platform filter so macOS builds stay clean."
)

for target in iOSExtensionTargets {
    try require(
        embeddedAppExtensionBuildFileIsIOSFiltered(target),
        "\(target).appex embed build file must be iOS platform-filtered so macOS builds stay clean."
    )
}

try require(
    FileManager.default.fileExists(atPath: root.appendingPathComponent("ReFocusDeviceMonitor/ReFocusDeviceMonitor.entitlements").path),
    "DeviceActivity monitor extension must have its own entitlements file."
)

print("App extension embedding verified: Safari content blocker and DeviceActivity monitor are iOS-filtered, target-dependent, and embedded in the app.")
