import Foundation

enum SyncSignInDeviceEchoReductionContractError: Error, CustomStringConvertible {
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
        throw SyncSignInDeviceEchoReductionContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInDeviceEchoReductionContractError.violation(message)
    }
}

func occurrences(of needle: String, in haystack: String) -> Int {
    guard !needle.isEmpty else { return 0 }

    var count = 0
    var searchRange = haystack.startIndex..<haystack.endIndex
    while let range = haystack.range(of: needle, range: searchRange) {
        count += 1
        searchRange = range.upperBound..<haystack.endIndex
    }
    return count
}

let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try require(
    occurrences(of: "Mac and iPhone", in: syncSignIn) == 1,
    "Sync Sign-In must say Mac and iPhone once in the yearly-plan value, not repeat it through headers, rows, and errors."
)

try require(
    syncSignIn.contains(#"return "Saved sites""#) &&
        !syncSignIn.contains(#"return "Saved sites on Mac and iPhone""#),
    "The unpaid Sync Sign-In header must lead with the object, not the device promise."
)

try require(
    syncSignIn.contains(#"return "Use one account.""#) &&
        !syncSignIn.contains(#"Sign in once. Saved sites on Mac and iPhone."#),
    "Signed-in setup copy must use one-account language instead of repeating the device promise."
)

try require(
    syncSignIn.contains(#"return "Add sites once.""#) &&
        !syncSignIn.contains(#"Add sites for Mac and iPhone."#),
    "Empty and setup states must say Add sites once instead of repeating the paid device promise."
)

try require(
    syncSignIn.contains(#""Saved.""#) &&
        !syncSignIn.contains(#""Saved on Mac and iPhone.""#),
    "Completed saved-site rows must stay sparse after the plan value has already named the devices."
)

try require(
    syncSignIn.contains(#"errorMessage = "Saved sites require the yearly plan.""#) &&
        syncSignIn.contains(#"errorMessage = "See yearly plan for saved sites.""#) &&
        !syncSignIn.contains(#"Saved sites on Mac and iPhone require the yearly plan."#) &&
        !syncSignIn.contains(#"See yearly plan for saved sites on Mac and iPhone."#),
    "Sync Sign-In errors must point to the yearly plan without restating the device promise."
)

let ledgerNeedles = [
    "Sync Sign-In Device Echo Reduction",
    "VerifySyncSignInDeviceEchoReductionContract.swift",
    "Saved sites",
    "Use one account.",
    "Add sites once.",
    "Saved.",
    "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
    "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
    "https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99",
    "This pass does **not** prove"
]

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    for needle in ledgerNeedles {
        try require(
            ledger.contains(needle),
            "Ledgers must record the Sync Sign-In device echo reduction pass. Missing: \(needle)"
        )
    }
}

print("Sync Sign-In device echo reduction verified: Mac/iPhone value is stated once, setup copy is sparse, and yearly-plan errors stay direct.")
