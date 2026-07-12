import Foundation

enum RuntimeProofReceiptActionsContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofReceiptActionsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofReceiptActionsContractError.missingContract(message)
    }
}

let review = try source("ReFocus/Features/Timer/SessionReviewView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    review.contains("@State private var runtimeProofReceiptCopiedAt: Date?") &&
        review.contains("runtimeProofReceiptActionRow") &&
        review.contains("Copy summary") &&
        review.contains("Share summary") &&
        review.contains("Help"),
    "Blocking Check must expose a compact action row with copy, share, and help actions."
)

try require(
    review.contains("private var runtimeProofReceiptText: String") &&
        review.contains("\"ReFocus Blocking Check\"") &&
        review.contains("\"Check ID: \\(proofReceiptID)\"") &&
        review.contains("\"Mac and iPhone test: still needed\""),
    "Blocking Check must generate a copy/share summary with check id, session scope, target counts, and physical-blocking caveat."
)

try require(
    review.contains("private func copyRuntimeProofReceipt()") &&
        review.contains("copyToPasteboard(runtimeProofReceiptText)") &&
        review.contains("runtimeProofReceiptCopiedAt = Date()") &&
        review.contains("ShareLink(item: runtimeProofReceiptText)"),
    "Blocking Check must support copy confirmation and system share using the same summary text."
)

try require(
    review.contains("private func copyToPasteboard(_ text: String)") &&
        review.contains("UIPasteboard.general.string = text") &&
        review.contains("NSPasteboard.general") &&
        review.contains("pasteboard.setString(text, forType: .string)"),
    "Blocking Check copy must use iOS and macOS pasteboard APIs."
)

try require(
    review.contains("private func openRuntimeProofDiagnostics()") &&
        review.contains("NotificationCenter.default.post(") &&
        review.contains("ReFocusDeepLinkKey.tab: \"settings\"") &&
        review.contains("ReFocusDeepLinkKey.screen: \"protection-diagnostics\"") &&
        review.contains("dismiss()"),
    "Blocking Check must route users back to Protection help from the review sheet."
)

try require(
        review.contains("isRuntimeProofTestSession ||") &&
        review.contains("runtimeProofReviewSummary") &&
        review.contains("Save summary") &&
        review.contains("Blocking check saved"),
    "Runtime Proof Test summaries must be saveable without forcing an accomplishment note, while normal reviews still require one."
)

try require(
    mobbinReferences.contains("Runtime Proof Receipt Actions") &&
        mobbinReferences.contains("Runbuds") &&
        mobbinReferences.contains("Google Fit") &&
        mobbinReferences.contains("Maze") &&
        mobbinReferences.contains("Hootsuite"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed copy/share/result-action references for Runtime Proof Receipt Actions."
)

try require(
    designQA.contains("Runtime Proof Receipt Actions") &&
        designQA.contains("Activity Plain Value Record") &&
        designQA.contains("Copy summary") &&
        designQA.contains("Share summary") &&
        designQA.contains("VerifyRuntimeProofReceiptActionsContract.swift"),
    "DESIGN_QA.md must record the Blocking Check actions QA and verifier."
)

try require(
    developmentStatus.contains("Runtime Proof Receipt Actions") &&
    developmentStatus.contains("Activity Plain Value Record") &&
        developmentStatus.contains("VerifyRuntimeProofReceiptActionsContract.swift") &&
        developmentStatus.contains("copy/share") &&
        developmentStatus.contains("Help"),
    "DEVELOPMENT_STATUS.md must record the Blocking Check actions implementation and verifier."
)

print("Blocking Check Actions verified: summaries can be copied, shared, routed to help, and saved without forced reflection.")
