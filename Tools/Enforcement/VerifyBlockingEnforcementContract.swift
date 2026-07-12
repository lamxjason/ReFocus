import Foundation

enum BlockingEnforcementContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)
    case forbiddenPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected blocking enforcement contract: \(message)"
        case .forbiddenPattern(let message):
            return "Forbidden blocking enforcement pattern found: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlockingEnforcementContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw BlockingEnforcementContractError.missingPattern(message)
    }
}

func reject(_ condition: Bool, _ message: String) throws {
    if condition {
        throw BlockingEnforcementContractError.forbiddenPattern(message)
    }
}

func body(of marker: String, in source: String) -> String {
    guard let markerRange = source.range(of: marker),
          let openingBrace = source[markerRange.upperBound...].firstIndex(of: "{") else {
        return ""
    }

    var depth = 0
    var bodyStart: String.Index?

    var index = openingBrace
    while index < source.endIndex {
        let character = source[index]
        if character == "{" {
            depth += 1
            if depth == 1 {
                bodyStart = source.index(after: index)
            }
        } else if character == "}" {
            depth -= 1
            if depth == 0, let bodyStart {
                return String(source[bodyStart..<index])
            }
        }

        index = source.index(after: index)
    }

    return ""
}

func run() throws {
    let source = try contents(of: "ReFocus/Core/Managers/BlockEnforcementManager.swift")

    try require(
        source.contains("private func stopEnforcementIfNoActiveBlockingContext()"),
        "BlockEnforcementManager must centralize stop decisions so timer, regret, accountability, and family locks share the same guard."
    )

    let contextBody = body(of: "var hasActiveBlockingContext", in: source)
    try require(!contextBody.isEmpty, "Could not inspect hasActiveBlockingContext.")
    try require(
        contextBody.contains("isFamilyLockActive"),
        "Family locks must be part of the active blocking context."
    )

    let timerBody = body(of: "private func handleTimerDeactivated()", in: source)
    try require(!timerBody.isEmpty, "Could not inspect handleTimerDeactivated.")
    try require(
        timerBody.contains("stopEnforcementIfNoActiveBlockingContext()"),
        "Timer deactivation must respect every active blocking context, including family locks."
    )
    try reject(
        timerBody.contains("!isRegretPreventionActive && !isAccountabilityActive"),
        "Timer deactivation must not hand-roll a stop condition that ignores family locks."
    )

    let regretBody = body(of: "func deactivateRegretPrevention()", in: source)
    try require(!regretBody.isEmpty, "Could not inspect deactivateRegretPrevention.")
    try require(
        regretBody.contains("stopEnforcementIfNoActiveBlockingContext()"),
        "Regret-prevention deactivation must respect every active blocking context, including family locks."
    )
    try reject(
        regretBody.contains("&& !isAccountabilityActive"),
        "Regret-prevention deactivation must not hand-roll a partial stop condition."
    )

    let accountabilityBody = body(of: "func deactivateAccountability()", in: source)
    try require(!accountabilityBody.isEmpty, "Could not inspect deactivateAccountability.")
    try require(
        accountabilityBody.contains("stopEnforcementIfNoActiveBlockingContext()"),
        "Accountability deactivation must respect every active blocking context, including family locks."
    )
    try reject(
        accountabilityBody.contains("&& !isRegretPreventionActive"),
        "Accountability deactivation must not hand-roll a partial stop condition."
    )

    let familyBody = body(of: "private func handleFamilyLockDeactivated()", in: source)
    try require(!familyBody.isEmpty, "Could not inspect handleFamilyLockDeactivated.")
    try require(
        familyBody.contains("stopEnforcementIfNoActiveBlockingContext()"),
        "Family lock deactivation should use the same centralized context guard."
    )

    print("Blocking enforcement contract verified: all stop paths respect the full active blocking context.")
}

do {
    try run()
} catch {
    let message = "Blocking enforcement contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
