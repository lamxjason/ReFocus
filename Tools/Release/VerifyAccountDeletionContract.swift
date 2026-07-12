import Foundation

enum AccountDeletionVerificationError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing account deletion contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AccountDeletionVerificationError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw AccountDeletionVerificationError.missingPattern(message)
    }
}

func require(_ text: String, contains pattern: String, _ message: String) throws {
    try require(text.contains(pattern), message)
}

let edgeFunctionPath = "supabase/functions/delete-account/index.ts"
let edge = try contents(of: edgeFunctionPath)
let supabaseManager = try contents(of: "ReFocus/Core/Managers/SupabaseManager.swift")
let settings = try contents(of: "ReFocus/Features/Settings/SettingsView.swift")

try require(edge, contains: "confirmDeleteAccount", "Edge Function must require explicit deletion confirmation.")
try require(edge, contains: "userClient.auth.getUser()", "Edge Function must verify the caller from the Authorization JWT.")
try require(edge, contains: "SUPABASE_SERVICE_ROLE_KEY", "Edge Function must use service-role privileges only server-side.")
try require(edge, contains: "admin.auth.admin.deleteUser(user.id, false)", "Edge Function must delete the Supabase auth user, not only app rows.")
try require(edge, contains: "removeUserFromChallengeParticipantArrays", "Edge Function must remove the user from challenge participant arrays before auth deletion.")

let requiredTables = [
    "blocked_websites",
    "timer_states",
    "devices",
    "focus_sessions",
    "focus_modes",
    "focus_schedules",
    "user_settings",
    "user_stats",
    "achievements_earned",
    "bonus_rewards",
    "friends",
    "challenge_participants",
    "challenges",
    "family_groups",
    "family_members",
    "family_activities",
    "accountability_locks",
    "accountability_partnerships",
    "accountability_config",
    "unlock_requests",
    "unlock_approvals",
    "device_push_tokens"
]

for table in requiredTables {
    try require(edge, contains: "\"\(table)\"", "Edge Function must clean \(table) during account deletion.")
}

try require(supabaseManager, contains: "func deleteAccount() async throws", "SupabaseManager must expose a throwing account deletion method.")
try require(supabaseManager, contains: "\"delete-account\"", "SupabaseManager must invoke the delete-account Edge Function.")
try require(supabaseManager, contains: "FunctionInvokeOptions(body:", "SupabaseManager must send an explicit confirmation body to the Edge Function.")
try require(supabaseManager, contains: "setSyncEnabled(false)", "SupabaseManager must disable sync after deletion.")

try require(settings, contains: "showingDeleteAccountConfirmation", "Settings must present a confirmation before deleting the account.")
try require(settings, contains: "deleteAccountPanel", "Settings must expose a visible account deletion panel.")
try require(settings, contains: "Button(\"Delete Account\", role: .destructive)", "Settings confirmation must use a destructive delete action.")
try require(settings, contains: "Your App Store subscription is managed separately by Apple", "Settings copy must explain subscription management is separate from account deletion.")
try require(settings, contains: "try await supabaseManager.deleteAccount()", "Settings destructive action must call the real SupabaseManager deletion path.")

print("Account deletion contract verified: Settings exposes confirmed destructive deletion, the app invokes delete-account, and the Edge Function verifies the user, cleans synced data, and deletes the Supabase auth user.")
