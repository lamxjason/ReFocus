import Foundation

enum CompetitiveSocialBackendRetirementError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractFailed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractFailed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw CompetitiveSocialBackendRetirementError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CompetitiveSocialBackendRetirementError.contractFailed(message)
    }
}

func requireMissing(_ path: String, _ message: String) throws {
    let url = root.appendingPathComponent(path)
    try require(!FileManager.default.fileExists(atPath: url.path), message)
}

let socialManager = try source("ReFocus/Core/Managers/SocialManager.swift")
let socialModels = try source("ReFocus/Core/Models/SocialModels.swift")
let friendsView = try source("ReFocus/Features/Social/FriendsView.swift")
let familyPlanView = try source("ReFocus/Features/Social/FamilyPlanView.swift")
let macSocialView = try source("ReFocus/Platform/macOS/MacSocialView.swift")
let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

let forbiddenManagerTokens = [
    "leaderboard: [LeaderboardEntry]",
    "activeChallenges",
    "availableChallenges",
    "currentUserRank",
    "selectedTimeFrame",
    "selectedLeaderboardType",
    "func fetchLeaderboard",
    "func fetchChallenges",
    "func createChallenge",
    "func joinChallenge",
    "func joinChallengeByCode",
    "func leaveChallenge",
    "func updateChallengeProgress",
    "ChallengeInsert",
    "ChallengeRow",
    "ParticipantRow",
    "LeaderboardRow",
    "SessionAggregateRow",
    "calculateChallengeXP",
    ".from(\"challenges\")",
    ".from(\"challenge_participants\")",
    "increment_challenge_progress",
]

let managerHits = forbiddenManagerTokens.filter { socialManager.contains($0) }
try require(
    managerHits.isEmpty,
    "SocialManager must retire active leaderboard/challenge backend paths; found: \(managerHits.joined(separator: ", "))"
)

let forbiddenModelTokens = [
    "struct LeaderboardEntry",
    "struct FocusChallenge",
    "struct ChallengeParticipant",
    "enum LeaderboardTimeFrame",
    "enum LeaderboardType",
    "xpReward",
    "rank:",
]

let modelHits = forbiddenModelTokens.filter { socialModels.contains($0) }
try require(
    modelHits.isEmpty,
    "SocialModels must keep trusted friends only, not leaderboard/challenge models; found: \(modelHits.joined(separator: ", "))"
)

try requireMissing(
    "ReFocus/Features/Social/LeaderboardView.swift",
    "LeaderboardView.swift must be removed so the deprecated ranking UI cannot compile back into reachable builds."
)

try requireMissing(
    "ReFocus/Features/Social/ChallengesView.swift",
    "ChallengesView.swift must be removed so challenge create/join UI cannot compile back into reachable builds."
)

let visibleSocialSources = [
    ("FriendsView.swift", friendsView),
    ("FamilyPlanView.swift", familyPlanView),
    ("MacSocialView.swift", macSocialView),
]

let forbiddenVisibleTokens = [
    "Lv.",
    "level\", compact",
    "Label(\"Lv.",
    "star.fill\", value:",
    "+\\(",
    " XP",
]

for (name, body) in visibleSocialSources {
    let hits = forbiddenVisibleTokens.filter { body.contains($0) }
    try require(
        hits.isEmpty,
        "\(name) must not expose game-like level/XP labels inside accountability UI; found: \(hits.joined(separator: ", "))"
    )
}

try requireMissing(
    "ReFocus/Core/Utilities/AccessibilityHelpers.swift",
    "Leftover unused AccessibilityHelpers stays deleted."
)

try require(
    !socialModels.contains("let level: Int") &&
        !socialManager.contains("current_level") &&
        !friendsView.contains("viewChallenges") &&
        !friendsView.contains("viewLeaderboard") &&
        !familyPlanView.contains("experience points") &&
        !macSocialView.contains("Level \\("),
    "Social/accountability support code must not keep level, XP, leaderboard, or challenge accessibility affordances."
)

try require(
    productPrinciples.contains("Competitive social backend retired") &&
        productPrinciples.contains("friends and family accountability remain"),
    "PRODUCT_PRINCIPLES.md must record that backend/source competition paths are retired while trusted accountability remains."
)

try require(
    developmentStatus.contains("Competitive Social Backend Retirement") &&
        developmentStatus.contains("VerifyCompetitiveSocialBackendRetirementContract.swift"),
    "DEVELOPMENT_STATUS.md must record this stronger competitive-social retirement pass."
)

try require(
    designQA.contains("Competitive Social Backend Retirement") &&
        designQA.contains("Atoms") &&
        designQA.contains("Forest"),
    "DESIGN_QA.md must record the Mobbin-backed trusted-accountability source cleanup."
)

try require(
    mobbinReferences.contains("Competitive Social Backend Retirement") &&
        mobbinReferences.contains("https://mobbin.com/flows/65f1c24d-d431-4589-921a-b1d19dfad99f") &&
        mobbinReferences.contains("https://mobbin.com/flows/e33ed41c-c8c8-4799-a4a1-e98b691214fc"),
    "MOBBIN_REFERENCES.md must cite fresh accountability references for this backend retirement pass."
)

print("Competitive social backend retirement contract passed")
