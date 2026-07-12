import Foundation

enum CompetitiveSocialDeprecationError: Error, CustomStringConvertible {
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
        throw CompetitiveSocialDeprecationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CompetitiveSocialDeprecationError.contractFailed(message)
    }
}

let contentView = try source("ReFocus/App/ContentView.swift")
let reFocusApp = try source("ReFocus/App/ReFocusApp.swift")
let settingsView = try source("ReFocus/Features/Settings/SettingsView.swift")
let macSocialView = try source("ReFocus/Platform/macOS/MacSocialView.swift")
let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    settingsView.contains("Text(\"Accountability\")") &&
        settingsView.contains("FriendsView()") &&
        settingsView.contains("FamilyPlanView()") &&
        !settingsView.contains("Rankings and public challenges are deprecated") &&
        !settingsView.contains("deprecated so protection"),
    "Settings must keep trusted Friends/Family accountability reachable without customer-visible deprecation copy."
)

try require(
    !settingsView.contains("NavigationLink {\n                    LeaderboardView()") &&
        !settingsView.contains("NavigationLink {\n                    ChallengesView()") &&
        !settingsView.contains("title: \"Leaderboard\"") &&
        !settingsView.contains("title: \"Challenges\""),
    "Settings must not expose Leaderboard or Challenges entry points."
)

try require(
    !contentView.contains("LeaderboardView()") &&
        !contentView.contains("ChallengesView()") &&
        !contentView.contains("openSettingsRoute(.leaderboard)") &&
        !contentView.contains("openSettingsRoute(.challenges)") &&
        !contentView.contains("openSettingsRoute(.newChallenge)") &&
        !contentView.contains("openSettingsRoute(.joinChallenge)"),
    "iOS routing must not deep-link into deprecated competitive social screens."
)

try require(
    !reFocusApp.contains("\"leaderboard\", \"challenges\"") &&
        !reFocusApp.contains("\"new-challenge\", \"create-challenge\", \"join-challenge\""),
    "App launch routing must not preserve deprecated competitive social deep-link aliases."
)

try require(
    macSocialView.contains("@State private var selectedTab: SocialTab = .friends") &&
        macSocialView.contains("title: \"Trusted people\"") &&
        macSocialView.contains("No rankings, streak races, or public feed."),
    "macOS Social must open on trusted accountability, not rankings or challenges."
)

try require(
    !macSocialView.contains("case leaderboard = \"Leaderboard\"") &&
        !macSocialView.contains("case challenges = \"Challenges\"") &&
        !macSocialView.contains("case .leaderboard:") &&
        !macSocialView.contains("case .challenges:") &&
        !macSocialView.contains(".sheet(isPresented: $showingCreateChallenge)") &&
        !macSocialView.contains(".alert(\"Join Challenge\""),
    "macOS Social tabs and modals must not expose Leaderboard or Challenge creation/join flows."
)

try require(
    !macSocialView.contains("fetchLeaderboard()") &&
        !macSocialView.contains("fetchChallenges()") &&
        !macSocialView.contains("leaderboards, and family groups"),
    "macOS Social must not fetch or describe deprecated competitive data in the reachable shell."
)

try require(
    productPrinciples.contains("trusted accountability") &&
        productPrinciples.contains("not leaderboards, public challenges, or competition loops"),
    "PRODUCT_PRINCIPLES.md must record the trusted-accountability product stance."
)

try require(
    developmentStatus.contains("Competitive Social Deprecation") &&
        developmentStatus.contains("VerifyCompetitiveSocialDeprecationContract.swift"),
    "DEVELOPMENT_STATUS.md must record the competitive social deprecation pass."
)

try require(
    designQA.contains("Competitive Social Deprecation") &&
        designQA.contains("Atoms") &&
        designQA.contains("Forest"),
    "DESIGN_QA.md must record the Mobbin-backed accountability direction."
)

try require(
    mobbinReferences.contains("Inviting an accountability partner") &&
        mobbinReferences.contains("Forest") &&
        mobbinReferences.contains("trusted accountability"),
    "MOBBIN_REFERENCES.md must include the accountability references used for this deprecation."
)

print("Competitive social deprecation contract passed")
