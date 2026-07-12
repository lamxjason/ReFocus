import Foundation

enum PlainSettingsRowIconsContractError: Error, CustomStringConvertible {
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
        throw PlainSettingsRowIconsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PlainSettingsRowIconsContractError.violation(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PlainSettingsRowIconsContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PlainSettingsRowIconsContractError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let designSystem = try source("ReFocus/DesignSystem/RichGradients.swift")
    let settingsRow = try section(
        designSystem,
        from: "struct SettingRow<Content: View>: View",
        to: "// MARK: - Legacy Gradient Support"
    )

    try require(
        settingsRow.contains("Image(systemName: icon)") &&
            settingsRow.contains(".symbolRenderingMode(.monochrome)") &&
            settingsRow.contains(".font(.system(size: 16, weight: .regular))") &&
            settingsRow.contains(".frame(width: 28, height: 28)"),
        "SettingRow icons must render as simple native monochrome symbols with stable sizing."
    )

    try require(
        !settingsRow.contains("RoundedRectangle(cornerRadius: 6)") &&
            !settingsRow.contains("iconColor.opacity(0.15)") &&
            !settingsRow.contains(".background {\n                    RoundedRectangle"),
        "SettingRow icons must not regress to generic tinted square icon tiles."
    )

    print("Plain settings row icons verified: SettingRow uses unboxed monochrome native symbols with stable sizing.")
} catch {
    let message = "Plain settings row icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
