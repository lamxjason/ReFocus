import Foundation

enum PrivacyManifestVerificationError: Error, CustomStringConvertible {
    case missingFile(String)
    case invalidPlist(String)
    case missingManifest(target: String, path: String)
    case missingUserDefaultsDeclaration(target: String)
    case missingReason(target: String, reason: String)
    case overDeclaredReason(target: String, reason: String)
    case privacyManifestExcluded(target: String, path: String)
    case trackingEnabled(target: String)
    case trackingDomainsDeclared(target: String)
    case missingCollectedDataTypes(target: String, types: [String])
    case unexpectedCollectedDataTypes(target: String, types: [String])
    case invalidCollectedDataDeclaration(target: String, type: String, field: String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .invalidPlist(let path):
            return "Invalid plist: \(path)"
        case let .missingManifest(target, path):
            return "\(target) uses UserDefaults but is missing privacy manifest \(path)."
        case .missingUserDefaultsDeclaration(let target):
            return "\(target) privacy manifest must declare NSPrivacyAccessedAPICategoryUserDefaults."
        case let .missingReason(target, reason):
            return "\(target) privacy manifest must include UserDefaults reason \(reason)."
        case let .overDeclaredReason(target, reason):
            return "\(target) privacy manifest declares UserDefaults reason \(reason), but the target does not use that access pattern."
        case let .privacyManifestExcluded(target, path):
            return "\(target) privacy manifest \(path) is excluded from the synchronized Xcode target."
        case .trackingEnabled(let target):
            return "\(target) privacy manifest must keep NSPrivacyTracking false because ReFocus does not use data for tracking."
        case .trackingDomainsDeclared(let target):
            return "\(target) privacy manifest must not declare tracking domains when NSPrivacyTracking is false."
        case let .missingCollectedDataTypes(target, types):
            return "\(target) privacy manifest is missing collected data declarations: \(types.sorted().joined(separator: ", "))."
        case let .unexpectedCollectedDataTypes(target, types):
            return "\(target) privacy manifest declares collected data even though this extension only reads local app-group state: \(types.sorted().joined(separator: ", "))."
        case let .invalidCollectedDataDeclaration(target, type, field):
            return "\(target) collected data declaration \(type) has an invalid \(field) value."
        }
    }
}

struct TargetPrivacyContract {
    let name: String
    let sourceFolder: String
    let manifestPath: String
    let requiredReasons: Set<String>
    let requiredCollectedDataTypes: Set<String>
    let allowsCollectedDataTypes: Bool
}

struct CollectedDataDeclaration {
    let type: String
    let isLinked: Bool?
    let isTracking: Bool?
    let purposes: Set<String>
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let userDefaultsCategory = "NSPrivacyAccessedAPICategoryUserDefaults"
let appOnlyReason = "CA92.1"
let appGroupReason = "1C8F.1"
let appFunctionalityPurpose = "NSPrivacyCollectedDataTypePurposeAppFunctionality"
let requiredAppCollectedDataTypes: Set<String> = [
    "NSPrivacyCollectedDataTypeEmailAddress",
    "NSPrivacyCollectedDataTypeUserID",
    "NSPrivacyCollectedDataTypeDeviceID",
    "NSPrivacyCollectedDataTypeOtherUserContent",
    "NSPrivacyCollectedDataTypeContacts",
    "NSPrivacyCollectedDataTypeProductInteraction"
]

let contracts = [
    TargetPrivacyContract(
        name: "ReFocus",
        sourceFolder: "ReFocus",
        manifestPath: "ReFocus/PrivacyInfo.xcprivacy",
        requiredReasons: [appOnlyReason, appGroupReason],
        requiredCollectedDataTypes: requiredAppCollectedDataTypes,
        allowsCollectedDataTypes: true
    ),
    TargetPrivacyContract(
        name: "ReFocusDeviceMonitor",
        sourceFolder: "ReFocusDeviceMonitor",
        manifestPath: "ReFocusDeviceMonitor/PrivacyInfo.xcprivacy",
        requiredReasons: [appGroupReason],
        requiredCollectedDataTypes: [],
        allowsCollectedDataTypes: false
    ),
    TargetPrivacyContract(
        name: "ReFocusNetworkFilter",
        sourceFolder: "ReFocusNetworkFilter",
        manifestPath: "ReFocusNetworkFilter/PrivacyInfo.xcprivacy",
        requiredReasons: [appGroupReason],
        requiredCollectedDataTypes: [],
        allowsCollectedDataTypes: false
    )
]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PrivacyManifestVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func targetSourceUsesUserDefaults(_ folder: String) throws -> Bool {
    let folderURL = root.appendingPathComponent(folder)
    guard let enumerator = FileManager.default.enumerator(
        at: folderURL,
        includingPropertiesForKeys: [.isRegularFileKey],
        options: [.skipsHiddenFiles]
    ) else {
        throw PrivacyManifestVerificationError.missingFile(folder)
    }

    for case let fileURL as URL in enumerator {
        guard fileURL.pathExtension == "swift" else { continue }
        let text = try String(contentsOf: fileURL, encoding: .utf8)
        if text.contains("UserDefaults.standard") || text.contains("UserDefaults(suiteName:") {
            return true
        }
    }

    return false
}

func manifestPlist(_ manifestPath: String) throws -> [String: Any] {
    let manifestURL = root.appendingPathComponent(manifestPath)
    guard FileManager.default.fileExists(atPath: manifestURL.path) else {
        throw PrivacyManifestVerificationError.missingFile(manifestPath)
    }

    let data = try Data(contentsOf: manifestURL)
    guard let plist = try PropertyListSerialization.propertyList(
        from: data,
        options: [],
        format: nil
    ) as? [String: Any] else {
        throw PrivacyManifestVerificationError.invalidPlist(manifestPath)
    }

    return plist
}

func declaredUserDefaultsReasons(in plist: [String: Any]) throws -> Set<String> {
    let accessedTypes = plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []
    guard let userDefaultsEntry = accessedTypes.first(where: {
        $0["NSPrivacyAccessedAPIType"] as? String == userDefaultsCategory
    }) else {
        return []
    }

    return Set(userDefaultsEntry["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? [])
}

func declaredCollectedData(in plist: [String: Any]) -> [CollectedDataDeclaration] {
    let collectedTypes = plist["NSPrivacyCollectedDataTypes"] as? [[String: Any]] ?? []

    return collectedTypes.compactMap { entry in
        guard let type = entry["NSPrivacyCollectedDataType"] as? String else {
            return nil
        }

        return CollectedDataDeclaration(
            type: type,
            isLinked: entry["NSPrivacyCollectedDataTypeLinked"] as? Bool,
            isTracking: entry["NSPrivacyCollectedDataTypeTracking"] as? Bool,
            purposes: Set(entry["NSPrivacyCollectedDataTypePurposes"] as? [String] ?? [])
        )
    }
}

func assertTrackingDisabled(_ plist: [String: Any], target: String) throws {
    if let tracking = plist["NSPrivacyTracking"] as? Bool, tracking {
        throw PrivacyManifestVerificationError.trackingEnabled(target: target)
    }

    let trackingDomains = plist["NSPrivacyTrackingDomains"] as? [String] ?? []
    if !trackingDomains.isEmpty {
        throw PrivacyManifestVerificationError.trackingDomainsDeclared(target: target)
    }
}

func assertCollectedDataContract(
    _ declarations: [CollectedDataDeclaration],
    contract: TargetPrivacyContract
) throws {
    let declarationsByType = Dictionary(uniqueKeysWithValues: declarations.map { ($0.type, $0) })
    let declaredTypes = Set(declarationsByType.keys)

    if !contract.allowsCollectedDataTypes && !declaredTypes.isEmpty {
        throw PrivacyManifestVerificationError.unexpectedCollectedDataTypes(
            target: contract.name,
            types: Array(declaredTypes)
        )
    }

    let missingTypes = contract.requiredCollectedDataTypes.subtracting(declaredTypes)
    if !missingTypes.isEmpty {
        throw PrivacyManifestVerificationError.missingCollectedDataTypes(
            target: contract.name,
            types: Array(missingTypes)
        )
    }

    for type in contract.requiredCollectedDataTypes {
        guard let declaration = declarationsByType[type] else { continue }

        guard declaration.isLinked == true else {
            throw PrivacyManifestVerificationError.invalidCollectedDataDeclaration(
                target: contract.name,
                type: type,
                field: "NSPrivacyCollectedDataTypeLinked"
            )
        }

        guard declaration.isTracking == false else {
            throw PrivacyManifestVerificationError.invalidCollectedDataDeclaration(
                target: contract.name,
                type: type,
                field: "NSPrivacyCollectedDataTypeTracking"
            )
        }

        guard declaration.purposes.contains(appFunctionalityPurpose) else {
            throw PrivacyManifestVerificationError.invalidCollectedDataDeclaration(
                target: contract.name,
                type: type,
                field: "NSPrivacyCollectedDataTypePurposes"
            )
        }
    }
}

func assertManifestNotExcluded(_ contract: TargetPrivacyContract, project: String) throws {
    let fileName = "PrivacyInfo.xcprivacy"
    let targetMarker = "target = "
    let targetName = "/* \(contract.name) */"

    let exceptionBlocks = project.components(separatedBy: "PBXFileSystemSynchronizedBuildFileExceptionSet")
    let targetBlocks = exceptionBlocks.filter { block in
        block.contains(targetMarker) && block.contains(targetName)
    }

    if targetBlocks.contains(where: { $0.contains(fileName) }) {
        throw PrivacyManifestVerificationError.privacyManifestExcluded(
            target: contract.name,
            path: contract.manifestPath
        )
    }
}

let project = try source("ReFocus.xcodeproj/project.pbxproj")

for contract in contracts {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(contract.manifestPath).path) else {
        throw PrivacyManifestVerificationError.missingManifest(
            target: contract.name,
            path: contract.manifestPath
        )
    }

    try assertManifestNotExcluded(contract, project: project)
    let plist = try manifestPlist(contract.manifestPath)
    try assertTrackingDisabled(plist, target: contract.name)
    try assertCollectedDataContract(
        declaredCollectedData(in: plist),
        contract: contract
    )

    guard try targetSourceUsesUserDefaults(contract.sourceFolder) else { continue }

    let reasons = try declaredUserDefaultsReasons(in: plist)

    guard !reasons.isEmpty else {
        throw PrivacyManifestVerificationError.missingUserDefaultsDeclaration(target: contract.name)
    }

    for reason in contract.requiredReasons where !reasons.contains(reason) {
        throw PrivacyManifestVerificationError.missingReason(target: contract.name, reason: reason)
    }

    if contract.requiredReasons == [appGroupReason], reasons.contains(appOnlyReason) {
        throw PrivacyManifestVerificationError.overDeclaredReason(target: contract.name, reason: appOnlyReason)
    }
}

print("Privacy manifest contract verified: app collected-data declarations, no-tracking posture, and app/extension UserDefaults required-reason declarations are present and target-included.")
