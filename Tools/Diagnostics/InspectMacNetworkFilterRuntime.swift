import Foundation

struct CommandResult {
    let exitCode: Int32
    let standardOutput: String
    let standardError: String

    var combinedOutput: String {
        [standardOutput, standardError]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: "\n")
    }
}

struct RuntimeCheck {
    let title: String
    let passed: Bool
    let detail: String
}

let fileManager = FileManager.default
let homeDirectory = fileManager.homeDirectoryForCurrentUser
let networkFilterIdentifier = "Zero.Re-Focus.NetworkFilter"
let appGroupIdentifier = "group.com.refocus.shared"
let networkExtensionEntitlement = "com.apple.developer.networking.networkextension"
let appGroupEntitlement = "com.apple.security.application-groups"
let contentFilterProviderValue = "content-filter-provider"

let arguments = Array(CommandLine.arguments.dropFirst())
let requireReady = arguments.contains("--require-ready")
let explicitAppPath = arguments.first { !$0.hasPrefix("--") }

func run(_ executable: String, _ arguments: [String]) -> CommandResult {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments

    let outputPipe = Pipe()
    let errorPipe = Pipe()
    process.standardOutput = outputPipe
    process.standardError = errorPipe

    do {
        try process.run()
        process.waitUntilExit()
    } catch {
        return CommandResult(exitCode: 127, standardOutput: "", standardError: error.localizedDescription)
    }

    let output = String(data: outputPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    let error = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    return CommandResult(exitCode: process.terminationStatus, standardOutput: output, standardError: error)
}

func newestReFocusAppInDerivedData() -> URL? {
    let derivedData = homeDirectory.appendingPathComponent("Library/Developer/Xcode/DerivedData")
    guard let enumerator = fileManager.enumerator(
        at: derivedData,
        includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey],
        options: [.skipsHiddenFiles]
    ) else {
        return nil
    }

    var candidates: [(url: URL, modifiedAt: Date)] = []

    for case let url as URL in enumerator {
        guard url.lastPathComponent == "ReFocus.app" else { continue }
        let path = url.path
        guard path.contains("/Build/Products/"),
              !path.contains("iphonesimulator"),
              !path.contains("Index.noindex") else {
            continue
        }

        let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isDirectoryKey])
        guard values?.isDirectory == true else { continue }
        candidates.append((url, values?.contentModificationDate ?? .distantPast))
    }

    return candidates.sorted { $0.modifiedAt > $1.modifiedAt }.first?.url
}

func existingAppURL() -> URL? {
    if let explicitAppPath {
        let url = URL(fileURLWithPath: explicitAppPath)
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    return newestReFocusAppInDerivedData()
}

func embeddedNetworkFilterURL(in appURL: URL) -> URL? {
    let pluginURL = appURL.appendingPathComponent("Contents/PlugIns/ReFocusNetworkFilter.appex")
    if fileManager.fileExists(atPath: pluginURL.path) {
        return pluginURL
    }

    let systemExtensionURL = appURL.appendingPathComponent("Contents/Library/SystemExtensions/ReFocusNetworkFilter.appex")
    if fileManager.fileExists(atPath: systemExtensionURL.path) {
        return systemExtensionURL
    }

    return nil
}

func codesignDetails(for bundleURL: URL) -> String {
    run("/usr/bin/codesign", ["-dv", "--verbose=4", bundleURL.path]).combinedOutput
}

func codesignEntitlements(for bundleURL: URL) -> String {
    run("/usr/bin/codesign", ["-d", "--entitlements", ":-", bundleURL.path]).combinedOutput
}

func isDeveloperSigned(_ details: String) -> Bool {
    !details.contains("Signature=adhoc") &&
        !details.contains("TeamIdentifier=not set")
}

func hasBlockingEntitlements(_ entitlements: String) -> Bool {
    entitlements.contains(networkExtensionEntitlement) &&
        entitlements.contains(contentFilterProviderValue) &&
        entitlements.contains(appGroupEntitlement) &&
        entitlements.contains(appGroupIdentifier)
}

func short(_ text: String, fallback: String) -> String {
    let trimmed = text
        .split(separator: "\n")
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .first { !$0.isEmpty }
    return trimmed ?? fallback
}

guard let appURL = existingAppURL() else {
    print("ReFocus Mac Network Filter runtime readiness")
    print("============================================")
    print("NOT READY No built ReFocus.app found. Build the macOS app first, or pass an app path.")
    if requireReady { exit(1) }
    exit(0)
}

let appDetails = codesignDetails(for: appURL)
let appEntitlements = codesignEntitlements(for: appURL)
let filterURL = embeddedNetworkFilterURL(in: appURL)
let filterDetails = filterURL.map(codesignDetails(for:)) ?? ""
let filterEntitlements = filterURL.map(codesignEntitlements(for:)) ?? ""
let pluginkit = run("/usr/bin/pluginkit", ["-m", "-A", "-i", networkFilterIdentifier]).combinedOutput
let systemExtensions = run("/usr/bin/systemextensionsctl", ["list"]).combinedOutput

let checks: [RuntimeCheck] = [
    RuntimeCheck(
        title: "Built Mac app",
        passed: fileManager.fileExists(atPath: appURL.path),
        detail: appURL.path
    ),
    RuntimeCheck(
        title: "App developer signature",
        passed: isDeveloperSigned(appDetails),
        detail: isDeveloperSigned(appDetails) ? "developer-signed" : "ad-hoc or missing TeamIdentifier"
    ),
    RuntimeCheck(
        title: "App blocking entitlements",
        passed: hasBlockingEntitlements(appEntitlements),
        detail: hasBlockingEntitlements(appEntitlements) ? "content filter + App Group present" : "content filter/App Group missing from signed app"
    ),
    RuntimeCheck(
        title: "Embedded Network Filter",
        passed: filterURL != nil,
        detail: filterURL?.path ?? "ReFocusNetworkFilter.appex not embedded"
    ),
    RuntimeCheck(
        title: "Filter developer signature",
        passed: filterURL != nil && isDeveloperSigned(filterDetails),
        detail: filterURL == nil ? "missing extension" : (isDeveloperSigned(filterDetails) ? "developer-signed" : "ad-hoc or missing TeamIdentifier")
    ),
    RuntimeCheck(
        title: "Filter blocking entitlements",
        passed: filterURL != nil && hasBlockingEntitlements(filterEntitlements),
        detail: filterURL == nil ? "missing extension" : (hasBlockingEntitlements(filterEntitlements) ? "content filter + App Group present" : "content filter/App Group missing from signed filter")
    )
]

let isReady = checks.allSatisfy(\.passed)

print("ReFocus Mac Network Filter runtime readiness")
print("============================================")
print("App: \(appURL.path)")
for check in checks {
    print("\(check.passed ? "PASS" : "FAIL") \(check.title): \(check.detail)")
}

let pluginkitHasFilter = pluginkit.contains(networkFilterIdentifier)
let systemExtensionsHasFilter = systemExtensions.contains(networkFilterIdentifier)
print("\(pluginkitHasFilter ? "PASS" : "INFO") macOS PlugIn registration: \(pluginkitHasFilter ? "registered" : short(pluginkit, fallback: "not registered"))")
print("\(systemExtensionsHasFilter ? "PASS" : "INFO") System Extensions list: \(systemExtensionsHasFilter ? "registered" : "not listed")")

if isReady {
    print("\nREADY This build can ask macOS to enable ReFocus website blocking. Start Focus, then test a saved domain.")
} else {
    print("\nNOT READY This build cannot block websites in Chrome/Safari yet.")
    print("Reason: macOS only accepts the Network Filter when both the Mac app and embedded filter are developer-signed with content-filter and App Group entitlements.")
    print("Next: confirm DEVELOPMENT_TEAM, install an Apple Development certificate, rebuild the macOS app, then rerun this diagnostic with --require-ready.")
}

if requireReady && !isReady {
    exit(1)
}
