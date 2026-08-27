import Foundation

enum TrustedAccountabilitySimplicityError: Error, CustomStringConvertible {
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
        throw TrustedAccountabilitySimplicityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TrustedAccountabilitySimplicityError.contractFailed(message)
    }
}

func requireContains(_ source: String, _ needle: String, _ message: String) throws {
    try require(source.contains(needle), message)
}

func requireNotContains(_ source: String, _ needle: String, _ message: String) throws {
    try require(!source.contains(needle), message)
}

let friends = try source("ReFocus/Features/Social/FriendsView.swift")
let family = try source("ReFocus/Features/Social/FamilyPlanView.swift")
let macSocial = try source("ReFocus/Platform/macOS/MacSocialView.swift")
let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try requireContains(friends, ".navigationTitle(\"Trusted people\")", "iOS Friends route must be titled around trusted people, not a social network.")
try requireContains(friends, "eyebrow: \"Private accountability\"", "iOS trusted-people hero must frame accountability as private.")
try requireContains(friends, "No rankings, streak races, or public feed.", "iOS trusted-people hero must explicitly reject gamified social loops.")
try requireContains(friends, "SocialSectionHeader(title: \"Your username\", detail: \"Share with someone you trust.\")", "iOS invite card must be a plain trusted invite.")
try requireContains(friends, "Text(\"Only for trusted invites\")", "iOS username row must explain the privacy boundary.")
try requireContains(friends, "Label(\"Add person\", systemImage: \"person.badge.plus\")", "iOS primary invite action must say Add person.")
try requireContains(friends, "Text(\"No trusted people yet\")", "iOS empty state must avoid old Friends copy.")
try requireContains(friends, "return \"Can see shared focus progress.\"", "iOS accepted friend row must explain the concrete shared state.")
try requireNotContains(friends, "Loading Friends", "iOS loading copy must not use old Friends wording.")
try requireNotContains(friends, "No Friends Yet", "iOS empty state must not use old Friends wording.")
try requireNotContains(friends, "Used for friend requests", "iOS username row must not use mechanical friend-request copy.")
try requireNotContains(friends, "SocialMetricPill(icon: \"flame.fill\"", "iOS trusted-person rows must not show streak pills.")

try requireContains(family, ".navigationTitle(\"Family locks\")", "iOS Family route must be titled around locks, not generic family protection.")
try requireContains(family, "Private help when someone asks to stay blocked. No rankings, challenges, or public feed.", "iOS Family hero must keep private protection ahead of social features.")
try requireContains(family, "title: \"Lock with consent\"", "iOS Family value rows must lead with consent.")
try requireContains(family, "title: \"Private group\"", "iOS Family value rows must make privacy explicit.")
try requireContains(family, "description: \"Activity stays about sessions and locks, not achievements or points.\"", "iOS Family value rows must reject gamified activity.")
try requireContains(family, "TextField(\"Invite code\", text: $joinCode)", "iOS Family join alert must use sentence-case invite code copy.")
try requireContains(family, "Text(\"Join with code\")", "iOS Family secondary action must be short and plain.")
try requireNotContains(family, "Family Protection", "iOS Family route must not keep old title-case protection copy.")
try requireNotContains(family, "person.3.sequence.fill", "iOS Family first icon must not use a social-group motif.")
try requireNotContains(family, "Label(\"\\(member.currentStreak)d\"", "iOS Family member rows must not show streak metrics.")

try requireContains(macSocial, "case friends = \"People\"", "macOS Social tabs must use People instead of Friends.")
try requireContains(macSocial, "case family = \"Family locks\"", "macOS Social tabs must name family locks directly.")
try requireContains(macSocial, "title: \"Trusted people\"", "macOS Social hero must lead with trusted people.")
try requireContains(macSocial, "No rankings, streak races, or public feed.", "macOS Social hero must reject gamified social loops.")
try requireContains(macSocial, "MacSocialLoadingRow(title: \"Loading people\", detail: \"Checking trusted accountability.\")", "macOS loading copy must avoid old Friends wording.")
try requireContains(macSocial, "TextField(\"Username\", text: $usernameToAdd)", "macOS invite field must use plain username copy.")
try requireContains(macSocial, "Label(isSubmitting ? \"Adding\" : \"Add person\", systemImage: \"person.badge.plus\")", "macOS primary invite action must say Add person.")
try requireContains(macSocial, "Text(friendDetailText(friend))", "macOS friend rows must use plain shared-state details.")
try requireContains(macSocial, ".accessibilityLabel(\"Trusted person actions\")", "macOS row menu accessibility must avoid old Friend copy.")
try requireContains(macSocial, "title: \"No family locks yet\"", "macOS Family empty state must be lock-centered.")
try requireContains(macSocial, "title: \"Sign in first\"", "macOS unauthenticated state must avoid backend jargon.")
try requireNotContains(macSocial, "Desktop Accountability", "macOS Social hero must not sound like an internal product mode.")
try requireNotContains(macSocial, "Friend username", "macOS invite input must not use old Friend copy.")
try requireNotContains(macSocial, "SocialMetricPill(icon: \"flame.fill\"", "macOS Social rows must not show streak pills.")
try requireNotContains(macSocial, "Supabase-backed friends", "macOS unauthenticated state must not expose backend jargon.")

try requireContains(settings, "title: \"Trusted people\"", "Settings accountability entry must use Trusted people.")
try requireContains(settings, "subtitle: \"Private shared progress\"", "Settings trusted-people entry must explain the value plainly.")
try requireContains(settings, "title: \"Family locks\"", "Settings family entry must use Family locks.")
try requireContains(settings, "subtitle: \"Consent-based help\"", "Settings family entry must lead with consent.")
try requireNotContains(settings, "title: \"Friends\"", "Settings must not expose old Friends entry copy.")
try requireNotContains(settings, "title: \"Family Protection\"", "Settings must not expose old Family Protection entry copy.")

let accountability = try source("ReFocus/Core/Managers/AccountabilityManager.swift")
let design = try source("DESIGN.md")
try requireNotContains(accountability, "func setRequiredApprovals", "Leftover unused setRequiredApprovals stays deleted.")
try requireNotContains(accountability, "func revokePartnership", "Leftover unused revokePartnership stays deleted.")
try requireNotContains(accountability, "func createUnlockRequest", "Leftover unused createUnlockRequest stays deleted.")
try requireNotContains(accountability, "func cancelRequest", "Leftover unused cancelRequest stays deleted.")
try requireNotContains(accountability, "func approveRequest", "Leftover unused approveRequest stays deleted.")
try requireContains(accountability, "func setEnabled(_ enabled: Bool) async throws", "Live Accountability setEnabled stays.")
try requireContains(accountability, "func subscribe() async throws", "Live Accountability realtime subscribe stays.")
try requireContains(accountability, "private func fetchConfig(userId: UUID) async", "Live Accountability fetch stays.")
try requireContains(accountability, "private func fetchPartnerships(userId: UUID) async", "Live Accountability partnership fetch stays.")
try requireContains(accountability, "@Published private(set) var config: AccountabilityConfig?", "Live Accountability config stays.")
try requireContains(accountability, "@Published private(set) var partnerships: [AccountabilityPartnership] = []", "Live Accountability partnerships stay.")
try requireContains(design, "Leftover unused `setRequiredApprovals` / `revokePartnership` / `createUnlockRequest` / `cancelRequest` / `approveRequest` stay deleted. Live Accountability `setEnabled` / fetch stay.", "DESIGN.md must lock leftover unused Accountability unlock write APIs stay deleted. Live Accountability setEnabled / fetch stay.")

let unlock = try source("ReFocus/Core/Models/UnlockRequest.swift")
try requireNotContains(unlock, "struct UnlockApproval", "Leftover unused UnlockApproval stays deleted.")
try requireNotContains(unlock, "enum ApprovalMethod", "Leftover unused UnlockApproval.ApprovalMethod stays deleted.")
try requireNotContains(unlock, "static func create", "Leftover unused UnlockRequest.create stays deleted.")
try requireContains(unlock, "struct UnlockRequest: Identifiable, Codable, Equatable, Sendable {", "Live UnlockRequest stays.")
try requireContains(design, "Leftover unused `UnlockApproval` stays deleted. Live `UnlockRequest` stays.", "DESIGN.md must lock leftover unused UnlockApproval stays deleted. Live UnlockRequest stays.")
try requireContains(design, "Leftover unused `UnlockRequest.create` stays deleted. Live `UnlockRequest` stays. Live Accountability `setEnabled` / fetch stay.", "DESIGN.md must lock leftover unused UnlockRequest.create stays deleted. Live UnlockRequest and Accountability fetch stay.")
try requireNotContains(accountability, "lastRequestTime", "Leftover unused lastRequestTime stays deleted.")
try requireNotContains(accountability, "lastRequestKey", "Leftover unused lastRequestKey stays deleted.")
try requireContains(design, "Leftover unused Accountability `lastRequestTime` / `lastRequestKey` stay deleted. Live Accountability `setEnabled` / fetch stay.", "DESIGN.md must lock leftover unused lastRequestTime / lastRequestKey stay deleted. Live Accountability setEnabled / fetch stay.")

for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
    try requireContains(ledger, "Trusted Accountability Simplicity", "All QA ledgers must record the trusted-accountability simplification.")
}

try requireContains(mobbinReferences, "https://mobbin.com/screens/e877fb24-f544-4099-bd89-a9292f1b12ff", "Mobbin references must include the WhatsApp simple contact-row reference.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/5d41d0f7-548b-4f12-9325-d7274783ae3f", "Mobbin references must include the Opal accountability/focus reference.")

print("Trusted accountability simplicity verified: iOS and macOS Social now lead with private trusted people, remove first-scan streak/social clutter, and keep family locks protection-centered.")
