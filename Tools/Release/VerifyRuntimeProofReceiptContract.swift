import Foundation

enum RuntimeProofReceiptContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofReceiptContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofReceiptContractError.missingContract(message)
    }
}

let review = try source("ReFocus/Features/Timer/SessionReviewView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    review.contains("isRuntimeProofTestSession") &&
        review.contains("session?.modeName == \"Runtime Proof Test\"") &&
        review.contains("runtimeProofReceiptSection") &&
        review.contains("if isRuntimeProofTestSession"),
    "SessionReviewView must detect the Runtime Proof Test label and show a dedicated blocking test record only for that diagnostic run."
)

try require(
        review.contains("Blocking check") &&
        review.contains("Blocking check saved") &&
        review.contains("Check ID") &&
        review.contains("Check window") &&
        review.contains("Protected sites and apps"),
    "The blocking check must read like a compact result object with status, check id, timing, and protected target counts."
)

try require(
    review.contains("proofReceiptID") &&
        review.contains("String(session.id.uuidString.prefix(8)).uppercased()") &&
        review.contains("formatReceiptTimestamp") &&
        review.contains("session.startTime") &&
        review.contains("session.endTime"),
    "The check must derive a stable short id and timestamped window from the actual FocusSession."
)

try require(
    review.contains("proofProtectionScopeText") &&
        review.contains("session.blockedAppCount + session.blockedWebsiteCount") &&
        review.contains("proofDeviceScopeText") &&
        review.contains("session.deviceId"),
    "The check must show target counts and whether the test came from this device or another device."
)

try require(
    review.contains("Test on Mac and iPhone") &&
        review.contains("Before ReFocus calls blocking complete, test it on a signed Mac and iPhone."),
    "The blocking check must preserve the external physical-blocking boundary instead of overclaiming live blocking."
)

try require(
    mobbinReferences.contains("Runtime Proof Receipt") &&
        mobbinReferences.contains("Activity Plain Value Record") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Forest") &&
        mobbinReferences.contains("Grab Driver") &&
        mobbinReferences.contains("Better Stack") &&
        mobbinReferences.contains("Tailscale"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed receipt/result/status references for the Runtime Proof Receipt."
)

try require(
    designQA.contains("Runtime Proof Receipt") &&
        designQA.contains("Activity Plain Value Record") &&
        designQA.contains("VerifyRuntimeProofReceiptContract.swift") &&
        designQA.contains("Blocking check"),
    "DESIGN_QA.md must record the Blocking Check QA and verifier."
)

try require(
    developmentStatus.contains("Runtime Proof Receipt") &&
        developmentStatus.contains("Activity Plain Value Record") &&
        developmentStatus.contains("VerifyRuntimeProofReceiptContract.swift") &&
        developmentStatus.contains("physical blocking check"),
    "DEVELOPMENT_STATUS.md must record the Blocking Test Record implementation and physical-blocking caveat."
)

print("Blocking Check verified: the test review now shows a timestamped, scoped summary without claiming unproven physical blocking.")
