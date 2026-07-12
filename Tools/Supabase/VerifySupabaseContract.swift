import Foundation

enum SupabaseContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case invalidConfiguration(String)
    case missingTables([String])
    case missingColumns([String: [String]])
    case missingFunctions([String])
    case missingRealtimeTables([String])
    case missingHardModeRewardContract(String)
    case liveOpenAPIFailed(String)
    case liveOpenAPIMissingTables([String])
    case liveOpenAPIMissingColumns([String: [String]])
    case liveRESTFailed(String)
    case liveRESTMissingTables([String])
    case liveRESTMissingColumns([String: [String]])

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .invalidConfiguration(let message):
            return "Invalid Supabase configuration: \(message)"
        case .missingTables(let tables):
            return "Swift references Supabase tables missing from migrations: \(tables.joined(separator: ", "))"
        case .missingColumns(let columnsByTable):
            return "App-critical Supabase columns missing from migrations: \(formatColumnsByTable(columnsByTable))"
        case .missingFunctions(let functions):
            return "Swift/Edge functions reference RPCs missing from migrations: \(functions.joined(separator: ", "))"
        case .missingRealtimeTables(let tables):
            return "Realtime subscriptions are missing ALTER PUBLICATION coverage: \(tables.joined(separator: ", "))"
        case .missingHardModeRewardContract(let message):
            return "Hard-mode reward contract is incomplete: \(message)"
        case .liveOpenAPIFailed(let message):
            return "Live Supabase OpenAPI probe failed: \(message)"
        case .liveOpenAPIMissingTables(let tables):
            return "Live Supabase OpenAPI is missing required tables: \(tables.joined(separator: ", "))"
        case .liveOpenAPIMissingColumns(let columnsByTable):
            return "Live Supabase OpenAPI is missing required columns: \(formatColumnsByTable(columnsByTable))"
        case .liveRESTFailed(let message):
            return "Live Supabase REST table probe failed: \(message)"
        case .liveRESTMissingTables(let tables):
            return "Live Supabase REST schema is missing required tables: \(tables.joined(separator: ", "))"
        case .liveRESTMissingColumns(let columnsByTable):
            return "Live Supabase REST schema is missing required columns: \(formatColumnsByTable(columnsByTable))"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let shouldProbeLive = CommandLine.arguments.contains("--live")

let requiredTableColumns: [String: Set<String>] = [
    "timer_states": [
        "id", "user_id", "is_active", "start_time", "end_time", "planned_duration_seconds",
        "active_session_id", "mode_id", "mode_name", "mode_icon", "active_website_domains",
        "last_modified_by", "last_modified_at", "created_at"
    ],
    "blocked_websites": [
        "id", "user_id", "domain", "created_at"
    ],
    "focus_sessions": [
        "id", "user_id", "device_id", "start_time", "end_time", "planned_duration_seconds",
        "actual_duration_seconds", "was_completed", "blocked_website_count", "blocked_app_count",
        "blocked_websites", "mode_name", "is_hard_mode", "created_at"
    ],
    "devices": [
        "id", "user_id", "device_id", "device_name", "platform", "os_version", "last_seen_at",
        "website_policy_domain_count", "website_policy_fingerprint", "website_policy_updated_at",
        "created_at"
    ],
    "focus_modes": [
        "id", "user_id", "name", "icon", "color", "duration_seconds", "is_strict_mode",
        "website_domains", "theme_gradient_primary", "theme_gradient_secondary", "created_at",
        "last_used_at", "updated_at", "device_id"
    ],
    "focus_schedules": [
        "id", "user_id", "name", "start_hour", "start_minute", "end_hour", "end_minute",
        "days", "is_enabled", "is_strict_mode", "focus_mode_id", "website_domains",
        "theme_gradient_primary", "theme_gradient_secondary", "created_at", "updated_at",
        "device_id"
    ],
    "user_settings": [
        "id", "user_id", "is_strict_mode_enabled", "minimum_commitment_minutes",
        "exits_used_this_month", "month_start_date", "weekly_goal_hours", "created_at",
        "updated_at"
    ],
    "user_stats": [
        "id", "user_id", "total_xp", "current_level", "current_streak", "longest_streak",
        "last_session_date", "total_focus_seconds", "total_sessions", "completed_sessions",
        "updated_at", "streak_freezes_available", "streak_freeze_used_today",
        "streak_freeze_last_used", "username", "avatar_url", "total_focus_minutes"
    ],
    "achievements_earned": [
        "id", "user_id", "achievement_type", "achievement_name", "achievement_description",
        "xp_reward", "earned_at", "metadata"
    ],
    "bonus_rewards": [
        "id", "user_id", "reward_type", "reward_value", "reward_metadata", "session_id",
        "earned_at"
    ],
    "accountability_partnerships": [
        "id", "user_id", "partner_user_id", "status", "invite_code", "invite_expires_at",
        "created_at", "accepted_at", "revoked_at"
    ],
    "accountability_config": [
        "id", "user_id", "is_enabled", "required_approvals", "request_timeout_minutes",
        "cooldown_minutes", "allow_proximity_unlock", "created_at", "updated_at"
    ],
    "unlock_requests": [
        "id", "user_id", "status", "required_approvals", "received_approvals", "request_reason",
        "created_at", "expires_at", "resolved_at", "requesting_device_id"
    ],
    "unlock_approvals": [
        "id", "request_id", "partner_user_id", "approval_method", "approved_at",
        "approving_device_id"
    ],
    "family_groups": [
        "id", "name", "owner_id", "owner_name", "invite_code", "subscription_id", "created_at",
        "updated_at"
    ],
    "family_members": [
        "id", "family_group_id", "user_id", "role", "joined_at"
    ],
    "accountability_locks": [
        "id", "family_group_id", "requester_id", "requester_name", "target_user_id",
        "target_user_name", "status", "duration_minutes", "reason", "created_at", "expires_at"
    ],
    "family_activities": [
        "id", "family_group_id", "user_id", "username", "activity_type", "description",
        "created_at"
    ],
    "challenges": [
        "id", "name", "description", "type", "target_minutes", "start_date", "end_date",
        "creator_id", "creator_name", "is_public", "invite_code", "xp_reward",
        "participant_ids", "created_at", "updated_at"
    ],
    "challenge_participants": [
        "id", "challenge_id", "user_id", "username", "avatar_url", "minutes_completed",
        "has_completed", "joined_at"
    ],
    "friends": [
        "id", "user_id", "friend_user_id", "status", "created_at"
    ]
]

func formatColumnsByTable(_ columnsByTable: [String: [String]]) -> String {
    columnsByTable.keys.sorted().map { table in
        "\(table)(\(columnsByTable[table, default: []].sorted().joined(separator: ", ")))"
    }.joined(separator: "; ")
}

func requireFile(_ relativePath: String) throws -> URL {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SupabaseContractError.missingFile(relativePath)
    }
    return url
}

func contents(of relativePath: String) throws -> String {
    try String(contentsOf: requireFile(relativePath), encoding: .utf8)
}

func matches(_ pattern: String, in text: String) -> Set<String> {
    guard let regex = try? NSRegularExpression(
        pattern: pattern,
        options: [.caseInsensitive]
    ) else {
        return []
    }

    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    return Set(regex.matches(in: text, range: range).compactMap { match in
        guard match.numberOfRanges > 1,
              let matchRange = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[matchRange])
    })
}

func capturedMatches(_ pattern: String, in text: String) -> [[String]] {
    guard let regex = try? NSRegularExpression(
        pattern: pattern,
        options: [.caseInsensitive]
    ) else {
        return []
    }

    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    return regex.matches(in: text, range: range).map { match in
        (1..<match.numberOfRanges).compactMap { index in
            guard let matchRange = Range(match.range(at: index), in: text) else {
                return nil
            }
            return String(text[matchRange])
        }
    }
}

func containsRegex(_ pattern: String, in text: String) -> Bool {
    guard let regex = try? NSRegularExpression(
        pattern: pattern,
        options: [.caseInsensitive]
    ) else {
        return false
    }

    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    return regex.firstMatch(in: text, range: range) != nil
}

func files(under relativePath: String, extensions: Set<String>) -> [URL] {
    let directory = root.appendingPathComponent(relativePath)
    guard let enumerator = FileManager.default.enumerator(
        at: directory,
        includingPropertiesForKeys: nil
    ) else {
        return []
    }

    return enumerator.compactMap { item in
        guard let url = item as? URL,
              extensions.contains(url.pathExtension.lowercased()) else {
            return nil
        }
        return url
    }
}

func relativePath(_ url: URL) -> String {
    let path = url.path
    let prefix = root.path + "/"
    return path.hasPrefix(prefix) ? String(path.dropFirst(prefix.count)) : path
}

func normalizedIdentifier(_ rawIdentifier: String) -> String {
    rawIdentifier
        .split(separator: ".")
        .last
        .map(String.init)?
        .trimmingCharacters(in: CharacterSet(charactersIn: "\" "))
        .lowercased() ?? rawIdentifier.lowercased()
}

func matchingClosingParenthesis(in text: String, afterOpeningAt openingIndex: String.Index) -> String.Index? {
    var index = text.index(after: openingIndex)
    var depth = 1

    while index < text.endIndex {
        let character = text[index]
        if character == "(" {
            depth += 1
        } else if character == ")" {
            depth -= 1
            if depth == 0 {
                return index
            }
        }
        index = text.index(after: index)
    }

    return nil
}

func topLevelSQLSegments(in text: String) -> [String] {
    var segments: [String] = []
    var start = text.startIndex
    var index = text.startIndex
    var depth = 0

    while index < text.endIndex {
        let character = text[index]
        if character == "(" {
            depth += 1
        } else if character == ")" {
            depth = max(0, depth - 1)
        } else if character == "," && depth == 0 {
            segments.append(String(text[start..<index]))
            start = text.index(after: index)
        }
        index = text.index(after: index)
    }

    if start < text.endIndex {
        segments.append(String(text[start..<text.endIndex]))
    }

    return segments
}

func removingSQLLineComments(from text: String) -> String {
    guard let regex = try? NSRegularExpression(pattern: #"--[^\r\n]*"#) else {
        return text
    }

    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    return regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
}

func firstIdentifier(in sqlSegment: String) -> String? {
    let trimmed = sqlSegment.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, !trimmed.hasPrefix("--") else {
        return nil
    }

    let ignoredPrefixes = [
        "primary key", "foreign key", "unique", "constraint", "check", "exclude"
    ]
    let lowered = trimmed.lowercased()
    guard !ignoredPrefixes.contains(where: { lowered.hasPrefix($0) }) else {
        return nil
    }

    let pattern = #"^"([^"]+)"|^([A-Za-z_][A-Za-z0-9_]*)"#
    guard let regex = try? NSRegularExpression(pattern: pattern) else {
        return nil
    }

    let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
    guard let match = regex.firstMatch(in: trimmed, range: range) else {
        return nil
    }

    for index in 1..<match.numberOfRanges {
        if let matchRange = Range(match.range(at: index), in: trimmed) {
            return normalizedIdentifier(String(trimmed[matchRange]))
        }
    }

    return nil
}

func migrationColumnsByTable(in migrationText: String) -> [String: Set<String>] {
    var columnsByTable: [String: Set<String>] = [:]
    let tableIdentifier = #"(?:\"[^\"]+\"|[A-Za-z_][A-Za-z0-9_]*)(?:\.(?:\"[^\"]+\"|[A-Za-z_][A-Za-z0-9_]*))?"#
    let createPattern = #"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?("# + tableIdentifier + #")\s*\("#

    if let regex = try? NSRegularExpression(pattern: createPattern, options: [.caseInsensitive]) {
        let range = NSRange(migrationText.startIndex..<migrationText.endIndex, in: migrationText)
        for match in regex.matches(in: migrationText, range: range) {
            guard let tableRange = Range(match.range(at: 1), in: migrationText),
                  let openingRange = Range(match.range(at: 0), in: migrationText) else {
                continue
            }

            let openingIndex = migrationText.index(before: openingRange.upperBound)
            guard let closingIndex = matchingClosingParenthesis(in: migrationText, afterOpeningAt: openingIndex) else {
                continue
            }

            let table = normalizedIdentifier(String(migrationText[tableRange]))
            let bodyStart = migrationText.index(after: openingIndex)
            let body = removingSQLLineComments(from: String(migrationText[bodyStart..<closingIndex]))

            for segment in topLevelSQLSegments(in: body) {
                guard let column = firstIdentifier(in: segment) else {
                    continue
                }
                columnsByTable[table, default: []].insert(column)
            }
        }
    }

    let alterPattern = #"ALTER\s+TABLE\s+(?:IF\s+EXISTS\s+)?("# + tableIdentifier + #")\s+([\s\S]*?);"#
    for match in capturedMatches(alterPattern, in: migrationText) where match.count >= 2 {
        let table = normalizedIdentifier(match[0])
        let statementBody = match[1]
        let addColumnPattern = #"ADD\s+COLUMN\s+(?:IF\s+NOT\s+EXISTS\s+)?(\"[^\"]+\"|[A-Za-z_][A-Za-z0-9_]*)"#
        for columnMatch in capturedMatches(addColumnPattern, in: statementBody) {
            guard let column = columnMatch.first else {
                continue
            }
            columnsByTable[table, default: []].insert(normalizedIdentifier(column))
        }
    }

    return columnsByTable
}

func latestFunctionBody(named functionName: String, in migrationText: String) -> String? {
    let pattern = #"CREATE\s+OR\s+REPLACE\s+FUNCTION\s+(?:public\.)?"# + functionName + #"\s*\([\s\S]*?\)\s+[\s\S]*?AS\s+\$\$([\s\S]*?)\$\$\s+LANGUAGE"#
    guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
        return nil
    }

    let range = NSRange(migrationText.startIndex..<migrationText.endIndex, in: migrationText)
    guard let match = regex.matches(in: migrationText, range: range).last,
          let bodyRange = Range(match.range(at: 1), in: migrationText) else {
        return nil
    }

    return String(migrationText[bodyRange])
}

func requireHardModeRewardContract(in migrationText: String) throws {
    guard migrationText.localizedCaseInsensitiveContains("p_is_hard_mode BOOLEAN DEFAULT false"),
          migrationText.localizedCaseInsensitiveContains("IF p_is_hard_mode THEN"),
          migrationText.localizedCaseInsensitiveContains("multiplier := multiplier * 2.0") else {
        throw SupabaseContractError.missingHardModeRewardContract(
            "calculate_session_xp must keep the explicit 2x hard-mode multiplier."
        )
    }

    guard let statsTriggerBody = latestFunctionBody(
        named: "update_user_stats_after_session",
        in: migrationText
    ) else {
        throw SupabaseContractError.missingHardModeRewardContract(
            "update_user_stats_after_session was not found in migrations."
        )
    }

    guard statsTriggerBody.localizedCaseInsensitiveContains("v_is_hard_mode BOOLEAN := COALESCE(NEW.is_hard_mode, false)") else {
        throw SupabaseContractError.missingHardModeRewardContract(
            "the effective stats trigger must read NEW.is_hard_mode."
        )
    }

    guard containsRegex(#"calculate_session_xp\s*\([\s\S]*v_is_hard_mode[\s\S]*\)"#, in: statsTriggerBody) else {
        throw SupabaseContractError.missingHardModeRewardContract(
            "the effective stats trigger must pass v_is_hard_mode into calculate_session_xp."
        )
    }
}

func missingColumns(
    required: [String: Set<String>],
    actual: [String: Set<String>]
) -> [String: [String]] {
    var missing: [String: [String]] = [:]

    for table in required.keys.sorted() {
        let missingColumns = required[table, default: []]
            .subtracting(actual[table, default: []])
            .sorted()

        if !missingColumns.isEmpty {
            missing[table] = missingColumns
        }
    }

    return missing
}

func run() throws {
    let supabaseManager = try contents(of: "ReFocus/Core/Managers/SupabaseManager.swift")
    let configuredURL = matches(#"supabaseURL\s*=\s*"([^"]+)""#, in: supabaseManager).first
    let configuredKey = matches(#"supabaseAnonKey\s*=\s*"([^"]+)""#, in: supabaseManager).first

    guard let configuredURL,
          configuredURL.hasPrefix("https://"),
          !configuredURL.contains("placeholder.supabase.co") else {
        throw SupabaseContractError.invalidConfiguration("Supabase URL must be a non-placeholder HTTPS project URL.")
    }

    guard let configuredKey,
          configuredKey.hasPrefix("sb_publishable_") || configuredKey.hasPrefix("eyJ") else {
        throw SupabaseContractError.invalidConfiguration("Supabase anon/publishable key is missing or not in a recognized public-key format.")
    }

    let swiftSources = files(under: "ReFocus", extensions: ["swift"])
    let swiftText = try swiftSources.map { try String(contentsOf: $0, encoding: .utf8) }.joined(separator: "\n")
    let functionText = try files(under: "supabase/functions", extensions: ["ts"])
        .map { try String(contentsOf: $0, encoding: .utf8) }
        .joined(separator: "\n")

    let swiftTables = matches(#"\.from\("([A-Za-z0-9_]+)"\)"#, in: swiftText)
    let realtimeTables = matches(#"table:\s*"([A-Za-z0-9_]+)""#, in: swiftText)
    let rpcFunctions = matches(#"\.rpc\("([A-Za-z0-9_]+)""#, in: swiftText + "\n" + functionText)

    let migrationFiles = files(under: "supabase/migrations", extensions: ["sql"]).sorted { $0.path < $1.path }
    guard !migrationFiles.isEmpty else {
        throw SupabaseContractError.missingFile("supabase/migrations/*.sql")
    }

    let migrationText = try migrationFiles.map { try String(contentsOf: $0, encoding: .utf8) }.joined(separator: "\n")
    let migratedTables = matches(#"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?([A-Za-z0-9_]+)"#, in: migrationText)
    let migratedColumns = migrationColumnsByTable(in: migrationText)
    let migratedFunctions = matches(#"CREATE\s+(?:OR\s+REPLACE\s+)?FUNCTION\s+(?:public\.)?([A-Za-z0-9_]+)\s*\("#, in: migrationText)
    let realtimePublicationTables = matches(#"ALTER\s+PUBLICATION\s+supabase_realtime\s+ADD\s+TABLE\s+([A-Za-z0-9_]+)"#, in: migrationText)

    let missingTables = swiftTables.subtracting(migratedTables).sorted()
    if !missingTables.isEmpty {
        throw SupabaseContractError.missingTables(missingTables)
    }

    let missingRequiredColumns = missingColumns(required: requiredTableColumns, actual: migratedColumns)
    if !missingRequiredColumns.isEmpty {
        throw SupabaseContractError.missingColumns(missingRequiredColumns)
    }

    let missingFunctions = rpcFunctions.subtracting(migratedFunctions).sorted()
    if !missingFunctions.isEmpty {
        throw SupabaseContractError.missingFunctions(missingFunctions)
    }

    let missingRealtimeTables = realtimeTables.subtracting(realtimePublicationTables).sorted()
    if !missingRealtimeTables.isEmpty {
        throw SupabaseContractError.missingRealtimeTables(missingRealtimeTables)
    }

    try requireHardModeRewardContract(in: migrationText)

    if shouldProbeLive {
        try probeLiveOpenAPI(
            projectURL: configuredURL,
            publishableKey: configuredKey,
            requiredTables: swiftTables,
            requiredTableColumns: requiredTableColumns
        )
    }

    let requiredColumnCount = requiredTableColumns.values.reduce(0) { $0 + $1.count }
    print(
        """
        Supabase contract verified: \(swiftTables.count) Swift table references, \(rpcFunctions.count) RPC references, \(realtimeTables.count) realtime subscriptions, \(migratedTables.count) migrated tables, \(requiredColumnCount) required app-critical columns, \(migratedFunctions.count) migrated functions, \(realtimePublicationTables.count) realtime publication tables, and hard-mode reward math.\(shouldProbeLive ? " Live REST schema probe passed." : "")
        """
    )
}

func performRequest(_ request: URLRequest, timeout: DispatchTimeInterval = .seconds(20)) throws -> (Data, HTTPURLResponse) {
    let semaphore = DispatchSemaphore(value: 0)
    var result: Result<(Data, HTTPURLResponse), Error>?

    URLSession.shared.dataTask(with: request) { data, response, error in
        defer { semaphore.signal() }

        if let error {
            result = .failure(error)
            return
        }

        guard let data,
              let httpResponse = response as? HTTPURLResponse else {
            result = .failure(SupabaseContractError.liveRESTFailed("No HTTP response."))
            return
        }

        result = .success((data, httpResponse))
    }.resume()

    _ = semaphore.wait(timeout: .now() + timeout)

    guard let result else {
        throw SupabaseContractError.liveRESTFailed("Request timed out.")
    }

    return try result.get()
}

func probeLiveOpenAPI(
    projectURL: String,
    publishableKey: String,
    requiredTables: Set<String>,
    requiredTableColumns: [String: Set<String>]
) throws {
    guard let url = URL(string: "\(projectURL)/rest/v1/") else {
        throw SupabaseContractError.liveOpenAPIFailed("Could not build REST URL.")
    }

    var request = URLRequest(url: url)
    request.timeoutInterval = 15
    request.setValue(publishableKey, forHTTPHeaderField: "apikey")
    request.setValue("Bearer \(publishableKey)", forHTTPHeaderField: "Authorization")
    request.setValue("application/openapi+json", forHTTPHeaderField: "Accept")

    let (data, response) = try performRequest(request)
    guard (200..<300).contains(response.statusCode) else {
        let body = String(data: data, encoding: .utf8) ?? ""
        if response.statusCode == 401 && body.localizedCaseInsensitiveContains("Secret API key required") {
            try probeLiveTables(
                projectURL: projectURL,
                publishableKey: publishableKey,
                requiredTables: requiredTables,
                requiredTableColumns: requiredTableColumns
            )
            return
        }

        throw SupabaseContractError.liveOpenAPIFailed("HTTP \(response.statusCode): \(body.prefix(240))")
    }

    guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        throw SupabaseContractError.liveOpenAPIFailed("Response was not JSON.")
    }

    let definitions = object["definitions"] as? [String: Any]
    let schemas = (object["components"] as? [String: Any])?["schemas"] as? [String: Any]
    let schemaSource = definitions ?? schemas ?? [:]
    let liveTables = Set(schemaSource.keys)
    let requiredLiveTables = requiredTables.union(Set(requiredTableColumns.keys))
    let missing = requiredLiveTables.subtracting(liveTables).sorted()

    if !missing.isEmpty {
        throw SupabaseContractError.liveOpenAPIMissingTables(missing)
    }

    let liveColumns = openAPIColumnsByTable(from: schemaSource)
    let hasColumnMetadata = requiredTableColumns.keys.allSatisfy { liveColumns[$0] != nil }
    guard hasColumnMetadata else {
        try probeLiveTables(
            projectURL: projectURL,
            publishableKey: publishableKey,
            requiredTables: requiredTables,
            requiredTableColumns: requiredTableColumns
        )
        return
    }

    let missingLiveColumns = missingColumns(required: requiredTableColumns, actual: liveColumns)
    if !missingLiveColumns.isEmpty {
        throw SupabaseContractError.liveOpenAPIMissingColumns(missingLiveColumns)
    }
}

func openAPIColumnsByTable(from schemaSource: [String: Any]) -> [String: Set<String>] {
    var columnsByTable: [String: Set<String>] = [:]

    for (table, value) in schemaSource {
        guard let schema = value as? [String: Any],
              let properties = schema["properties"] as? [String: Any] else {
            continue
        }

        columnsByTable[normalizedIdentifier(table)] = Set(properties.keys.map(normalizedIdentifier))
    }

    return columnsByTable
}

func restProbeURL(projectURL: String, table: String, selectedColumns: String) -> URL? {
    var components = URLComponents(string: "\(projectURL)/rest/v1/\(table)")
    components?.queryItems = [
        URLQueryItem(name: "select", value: selectedColumns),
        URLQueryItem(name: "limit", value: "0")
    ]
    return components?.url
}

func missingColumnName(from body: String) -> String? {
    matches(#"Could not find the '([^']+)' column"#, in: body).first
        ?? matches(#"'([^']+)'\s+column"#, in: body).first
}

func probeLiveTables(
    projectURL: String,
    publishableKey: String,
    requiredTables: Set<String>,
    requiredTableColumns: [String: Set<String>]
) throws {
    var missingTables: [String] = []
    var missingColumnsByTable: [String: [String]] = [:]
    var failedProbes: [String] = []
    let tablesToProbe = requiredTables.union(Set(requiredTableColumns.keys))

    for table in tablesToProbe.sorted() {
        let selectedColumns = requiredTableColumns[table]?.sorted().joined(separator: ",") ?? "*"
        guard let url = restProbeURL(projectURL: projectURL, table: table, selectedColumns: selectedColumns) else {
            failedProbes.append("\(table): could not build REST URL")
            continue
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(publishableKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try performRequest(request)
        let body = String(data: data, encoding: .utf8) ?? ""

        if (200..<300).contains(response.statusCode) {
            continue
        }

        if response.statusCode == 404 &&
            (body.contains("PGRST205") || body.localizedCaseInsensitiveContains("could not find the table")) {
            missingTables.append(table)
            continue
        }

        if response.statusCode == 400 &&
            (body.contains("PGRST204") ||
             (body.localizedCaseInsensitiveContains("could not find") &&
              body.localizedCaseInsensitiveContains("column"))) {
            if let column = missingColumnName(from: body) {
                missingColumnsByTable[table] = [column]
            } else {
                missingColumnsByTable[table] = requiredTableColumns[table]?.sorted() ?? []
            }
            continue
        }

        failedProbes.append("\(table): HTTP \(response.statusCode): \(body.prefix(160))")
    }

    if !missingTables.isEmpty {
        throw SupabaseContractError.liveRESTMissingTables(missingTables)
    }

    if !missingColumnsByTable.isEmpty {
        throw SupabaseContractError.liveRESTMissingColumns(missingColumnsByTable)
    }

    if !failedProbes.isEmpty {
        throw SupabaseContractError.liveRESTFailed(failedProbes.joined(separator: " | "))
    }
}

do {
    try run()
} catch {
    let message = "Supabase contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
