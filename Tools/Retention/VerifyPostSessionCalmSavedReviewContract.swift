import Foundation

enum PostSessionCalmSavedReviewContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case failed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .failed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PostSessionCalmSavedReviewContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() {
        throw PostSessionCalmSavedReviewContractError.failed(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nForbidden: \(token)")
}

let review = try source("ReFocus/Features/Timer/SessionReviewView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let references = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(review, #"Text("Session saved")"#, "Post-session header should feel like a saved record, not a report.")
try requireContains(review, #"Text("Review your focus.")"#, "Post-session subtitle should be calm and literal.")
try requireContains(review, #"title: "Protected""#, "Value proof section should use a plain object title.")
try requireContains(review, #"detail: "Sites and apps stayed out of the way.""#, "Value proof detail should say the user outcome, not internal proof language.")
try requireContains(review, #"title: "Activity""#, "Activity row should name the user-visible destination.")
try requireContains(review, #"detail: "Saved in Activity.""#, "Activity row should avoid all-device/proof-pattern copy.")
try requireContains(review, #"title: "Accomplishment""#, "Review input section should use sentence case.")
try requireContains(review, #"title: "Worth it""#, "Rating section should use sentence case.")
try requireContains(review, #"title: "Work type""#, "Tag section should use sentence case.")
try requireContains(review, #"title: "Notes""#, "Notes section should use sentence case.")
try requireContains(review, #"case 4: return "Productive""#, "Rating copy should avoid cheerleading punctuation.")
try requireContains(review, #"case 5: return "Deep work""#, "Rating copy should stay calm.")
try requireContains(review, #"Text(isRuntimeProofTestSession ? "Save summary" : "Save")"#, "Normal review action should be one plain verb.")

for forbidden in [
    #"Text("SESSION SUMMARY")"#,
    #"title: "PROTECTION VALUE""#,
    #"title: "ACCOMPLISHMENT""#,
    #"title: "WORTH IT""#,
    #"title: "WORK TYPE""#,
    #"title: "NOTES""#,
    "Capture the win while it is still fresh.",
    "Saved with blocker counts so Activity can show all-device progress and worth-it patterns.",
    "Productive session!",
    "Deep work achieved!",
    "Optional note for this test...",
    "One clear outcome...",
    "Any additional thoughts..."
] {
    try requireNotContains(review, forbidden, "Post-session review must not keep loud, technical, or placeholder-heavy copy.")
}

for ledger in [developmentStatus, designQA, references, physicalQA] {
    try requireContains(ledger, "Post-Session Calm Saved Review", "Ledgers must record the post-session calm review pass.")
    try requireContains(ledger, "VerifyPostSessionCalmSavedReviewContract.swift", "Ledgers must name the focused verifier.")
    try requireContains(ledger, "https://mobbin.com/screens/ecea96fb-1e50-46ef-abee-c6fbf2d8d601", "Ledgers must cite the Opal session reference.")
    try requireContains(ledger, "https://mobbin.com/screens/56e1a984-3812-4790-988c-76c793ab1b67", "Ledgers must cite the Calm progress reference.")
}

print("Post-session calm saved review verified: the normal review sheet reads as a sparse saved record with plain protected-time value, not a proof console.")
