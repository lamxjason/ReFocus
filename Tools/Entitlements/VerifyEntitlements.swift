import Foundation

enum EntitlementVerificationError: Error, CustomStringConvertible {
    case missingFile(String)
    case invalidPlist(String)
    case missingKey(file: String, key: String)
    case missingValue(file: String, key: String, value: String)
    case projectSettingMissing(String)
    case disallowedProjectSetting(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .invalidPlist(let path):
            return "Invalid plist: \(path)"
        case .missingKey(let file, let key):
            return "\(file) is missing entitlement key \(key)"
        case .missingValue(let file, let key, let value):
            return "\(file) entitlement \(key) is missing value \(value)"
        case .projectSettingMissing(let setting):
            return "Project file missing setting: \(setting)"
        case .disallowedProjectSetting(let setting):
            return "Project file must not contain setting: \(setting)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iOSEntitlementsPath = "ReFocus/ReFocus.entitlements"
let contentBlockerEntitlementsPath = "ReFocusContentBlocker/ReFocusContentBlocker.entitlements"
let deviceMonitorEntitlementsPath = "ReFocusDeviceMonitor/ReFocusDeviceMonitor.entitlements"
let networkFilterEntitlementsPath = "ReFocusNetworkFilter/ReFocusNetworkFilter.entitlements"
let macDebugEntitlementsPath = "ReFocus/ReFocus-macOS.entitlements"
let macProductionEntitlementsPath = "ReFocus/ReFocus-macOS-production.entitlements"
let projectPath = "ReFocus.xcodeproj/project.pbxproj"

func plist(_ path: String) throws -> [String: Any] {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw EntitlementVerificationError.missingFile(path)
    }

    let data = try Data(contentsOf: url)
    guard let object = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
        throw EntitlementVerificationError.invalidPlist(path)
    }

    return object
}

func requireKey(_ key: String, in entitlements: [String: Any], file: String) throws {
    guard entitlements[key] != nil else {
        throw EntitlementVerificationError.missingKey(file: file, key: key)
    }
}

func requireArrayValue(_ value: String, key: String, in entitlements: [String: Any], file: String) throws {
    guard let values = entitlements[key] as? [String], values.contains(value) else {
        throw EntitlementVerificationError.missingValue(file: file, key: key, value: value)
    }
}

func occurrenceCount(of needle: String, in haystack: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

let iOS = try plist(iOSEntitlementsPath)
try requireKey("com.apple.developer.family-controls", in: iOS, file: iOSEntitlementsPath)
try requireArrayValue("group.com.refocus.shared", key: "com.apple.security.application-groups", in: iOS, file: iOSEntitlementsPath)
try requireArrayValue("Default", key: "com.apple.developer.applesignin", in: iOS, file: iOSEntitlementsPath)

let contentBlocker = try plist(contentBlockerEntitlementsPath)
try requireArrayValue("group.com.refocus.shared", key: "com.apple.security.application-groups", in: contentBlocker, file: contentBlockerEntitlementsPath)

let deviceMonitor = try plist(deviceMonitorEntitlementsPath)
try requireKey("com.apple.developer.family-controls", in: deviceMonitor, file: deviceMonitorEntitlementsPath)
try requireArrayValue("group.com.refocus.shared", key: "com.apple.security.application-groups", in: deviceMonitor, file: deviceMonitorEntitlementsPath)

let networkFilter = try plist(networkFilterEntitlementsPath)
try requireArrayValue("content-filter-provider", key: "com.apple.developer.networking.networkextension", in: networkFilter, file: networkFilterEntitlementsPath)
try requireArrayValue("group.com.refocus.shared", key: "com.apple.security.application-groups", in: networkFilter, file: networkFilterEntitlementsPath)

let macDebug = try plist(macDebugEntitlementsPath)
try requireArrayValue("Default", key: "com.apple.developer.applesignin", in: macDebug, file: macDebugEntitlementsPath)
try requireArrayValue("group.com.refocus.shared", key: "com.apple.security.application-groups", in: macDebug, file: macDebugEntitlementsPath)
try requireArrayValue("content-filter-provider", key: "com.apple.developer.networking.networkextension", in: macDebug, file: macDebugEntitlementsPath)
try requireKey("com.apple.security.app-sandbox", in: macDebug, file: macDebugEntitlementsPath)
try requireKey("com.apple.security.network.client", in: macDebug, file: macDebugEntitlementsPath)

let macProduction = try plist(macProductionEntitlementsPath)
try requireArrayValue("Default", key: "com.apple.developer.applesignin", in: macProduction, file: macProductionEntitlementsPath)
try requireArrayValue("group.com.refocus.shared", key: "com.apple.security.application-groups", in: macProduction, file: macProductionEntitlementsPath)
try requireArrayValue("content-filter-provider", key: "com.apple.developer.networking.networkextension", in: macProduction, file: macProductionEntitlementsPath)

let project = try String(contentsOf: root.appendingPathComponent(projectPath), encoding: .utf8)
let requiredSettings = [
    "CODE_SIGN_ENTITLEMENTS = \(contentBlockerEntitlementsPath);",
    "CODE_SIGN_ENTITLEMENTS = \(deviceMonitorEntitlementsPath);",
    "CODE_SIGN_ENTITLEMENTS = \(networkFilterEntitlementsPath);",
    "\"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]\" = \"\(macDebugEntitlementsPath)\";",
    "\"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]\" = \"\(macProductionEntitlementsPath)\";"
]

for setting in requiredSettings where !project.contains(setting) {
    throw EntitlementVerificationError.projectSettingMissing(setting)
}

let networkFilterEntitlementSetting = "CODE_SIGN_ENTITLEMENTS = \(networkFilterEntitlementsPath);"
if occurrenceCount(of: networkFilterEntitlementSetting, in: project) < 2 {
    throw EntitlementVerificationError.projectSettingMissing("ReFocusNetworkFilter Debug and Release must both use \(networkFilterEntitlementsPath)")
}

let requiredMacDebugSettings = [
    "\"ENABLE_APP_SANDBOX[sdk=macosx*]\" = YES;"
]

for setting in requiredMacDebugSettings where !project.contains(setting) {
    throw EntitlementVerificationError.projectSettingMissing(setting)
}

let disallowedProjectSettings = [
    "CODE_SIGN_IDENTITY = \"-\";",
    "\"CODE_SIGN_IDENTITY[sdk=macosx*]\" = \"-\";",
    "\"ENABLE_APP_SANDBOX[sdk=macosx*]\" = NO;"
]

for setting in disallowedProjectSettings where project.contains(setting) {
    throw EntitlementVerificationError.disallowedProjectSetting(setting)
}

print("Entitlements verified: iOS app/extension App Groups and Screen Time, macOS Debug and Release blocking-capable entitlements, macOS network filter provider entitlements, and project signing settings do not force an unprivileged Mac blocker build.")
