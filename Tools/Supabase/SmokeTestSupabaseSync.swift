import Foundation

enum SmokeTestError: Error, CustomStringConvertible {
    case missingConfiguration(String)
    case invalidURL(String)
    case httpFailure(String)
    case invalidResponse(String)
    case assertionFailed(String)

    var description: String {
        switch self {
        case .missingConfiguration(let message):
            return "Missing configuration: \(message)"
        case .invalidURL(let value):
            return "Invalid URL: \(value)"
        case .httpFailure(let message):
            return "HTTP failure: \(message)"
        case .invalidResponse(let message):
            return "Invalid response: \(message)"
        case .assertionFailed(let message):
            return "Assertion failed: \(message)"
        }
    }
}

struct SupabaseConfig {
    let projectURL: String
    let publishableKey: String
    let serviceRoleKey: String
}

struct SmokeUser {
    let id: String
    let email: String
    let password: String
    let accessToken: String
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let isoFormatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
}()

func contents(of relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SmokeTestError.missingConfiguration("Missing \(relativePath)")
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func firstMatch(_ pattern: String, in text: String) -> String? {
    guard let regex = try? NSRegularExpression(pattern: pattern) else {
        return nil
    }

    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    guard let match = regex.firstMatch(in: text, range: range),
          let valueRange = Range(match.range(at: 1), in: text) else {
        return nil
    }

    return String(text[valueRange])
}

func loadConfig() throws -> SupabaseConfig {
    let manager = try contents(of: "ReFocus/Core/Managers/SupabaseManager.swift")
    let projectURL = ProcessInfo.processInfo.environment["REFOCUS_SUPABASE_URL"]
        ?? firstMatch(#"supabaseURL\s*=\s*"([^"]+)""#, in: manager)
    let publishableKey = ProcessInfo.processInfo.environment["REFOCUS_SUPABASE_PUBLISHABLE_KEY"]
        ?? firstMatch(#"supabaseAnonKey\s*=\s*"([^"]+)""#, in: manager)
    let serviceRoleKey = ProcessInfo.processInfo.environment["REFOCUS_SUPABASE_SERVICE_ROLE_KEY"]
        ?? ProcessInfo.processInfo.environment["SUPABASE_SERVICE_ROLE_KEY"]

    guard let projectURL, projectURL.hasPrefix("https://") else {
        throw SmokeTestError.missingConfiguration("Set REFOCUS_SUPABASE_URL or configure SupabaseManager.swift.")
    }

    guard let publishableKey, publishableKey.hasPrefix("sb_publishable_") || publishableKey.hasPrefix("eyJ") else {
        throw SmokeTestError.missingConfiguration("Set REFOCUS_SUPABASE_PUBLISHABLE_KEY or configure SupabaseManager.swift.")
    }

    guard let serviceRoleKey, serviceRoleKey.hasPrefix("eyJ") || serviceRoleKey.hasPrefix("sb_secret_") else {
        throw SmokeTestError.missingConfiguration(
            "Set REFOCUS_SUPABASE_SERVICE_ROLE_KEY. This smoke test creates and deletes temporary auth users; the app must never ship this key."
        )
    }

    return SupabaseConfig(
        projectURL: projectURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")),
        publishableKey: publishableKey,
        serviceRoleKey: serviceRoleKey
    )
}

func makeURL(base: String, path: String, queryItems: [URLQueryItem] = []) throws -> URL {
    guard var components = URLComponents(string: "\(base)\(path)") else {
        throw SmokeTestError.invalidURL("\(base)\(path)")
    }

    if !queryItems.isEmpty {
        components.queryItems = queryItems
    }

    guard let url = components.url else {
        throw SmokeTestError.invalidURL("\(base)\(path)")
    }

    return url
}

func request(
    _ method: String,
    url: URL,
    apiKey: String,
    bearerToken: String,
    body: Any? = nil,
    prefer: String? = nil,
    expectedStatuses: Range<Int> = 200..<300
) throws -> (Data, HTTPURLResponse) {
    var request = URLRequest(url: url)
    request.httpMethod = method
    request.timeoutInterval = 20
    request.setValue(apiKey, forHTTPHeaderField: "apikey")
    request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    if let prefer {
        request.setValue(prefer, forHTTPHeaderField: "Prefer")
    }

    if let body {
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }

    let semaphore = DispatchSemaphore(value: 0)
    var result: Result<(Data, HTTPURLResponse), Error>?

    URLSession.shared.dataTask(with: request) { data, response, error in
        defer { semaphore.signal() }

        if let error {
            result = .failure(error)
            return
        }

        guard let data, let httpResponse = response as? HTTPURLResponse else {
            result = .failure(SmokeTestError.invalidResponse("No HTTP response."))
            return
        }

        result = .success((data, httpResponse))
    }.resume()

    _ = semaphore.wait(timeout: .now() + 25)

    guard let result else {
        throw SmokeTestError.httpFailure("Request timed out for \(url.path).")
    }

    let (data, response) = try result.get()
    guard expectedStatuses.contains(response.statusCode) else {
        let body = String(data: data, encoding: .utf8) ?? ""
        throw SmokeTestError.httpFailure("\(method) \(url.path) returned HTTP \(response.statusCode): \(body.prefix(240))")
    }

    return (data, response)
}

func jsonObject(from data: Data) throws -> Any {
    guard !data.isEmpty else {
        return NSNull()
    }

    return try JSONSerialization.jsonObject(with: data)
}

func jsonDictionary(from data: Data) throws -> [String: Any] {
    guard let dictionary = try jsonObject(from: data) as? [String: Any] else {
        throw SmokeTestError.invalidResponse("Expected JSON object.")
    }

    return dictionary
}

func jsonArray(from data: Data) throws -> [[String: Any]] {
    guard let array = try jsonObject(from: data) as? [[String: Any]] else {
        throw SmokeTestError.invalidResponse("Expected JSON array.")
    }

    return array
}

func createUser(config: SupabaseConfig, runID: String, suffix: String) throws -> SmokeUser {
    let email = "refocus-smoke-\(runID)-\(suffix)@example.com"
    let password = "Rf-\(runID)-\(suffix)-\(UUID().uuidString)"
    let createURL = try makeURL(base: config.projectURL, path: "/auth/v1/admin/users")
    let createBody: [String: Any] = [
        "email": email,
        "password": password,
        "email_confirm": true,
        "user_metadata": [
            "purpose": "refocus-live-smoke-test",
            "run_id": runID
        ]
    ]

    let (createData, _) = try request(
        "POST",
        url: createURL,
        apiKey: config.serviceRoleKey,
        bearerToken: config.serviceRoleKey,
        body: createBody
    )
    let created = try jsonDictionary(from: createData)

    guard let userID = created["id"] as? String else {
        throw SmokeTestError.invalidResponse("Created auth user did not include id.")
    }

    let signInURL = try makeURL(
        base: config.projectURL,
        path: "/auth/v1/token",
        queryItems: [URLQueryItem(name: "grant_type", value: "password")]
    )
    let signInBody: [String: Any] = [
        "email": email,
        "password": password
    ]
    let (signInData, _) = try request(
        "POST",
        url: signInURL,
        apiKey: config.publishableKey,
        bearerToken: config.publishableKey,
        body: signInBody
    )
    let session = try jsonDictionary(from: signInData)

    guard let accessToken = session["access_token"] as? String else {
        throw SmokeTestError.invalidResponse("Password sign-in did not return access_token.")
    }

    return SmokeUser(id: userID, email: email, password: password, accessToken: accessToken)
}

func deleteRows(config: SupabaseConfig, table: String, userID: String) {
    guard let url = try? makeURL(
        base: config.projectURL,
        path: "/rest/v1/\(table)",
        queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)")]
    ) else {
        return
    }

    _ = try? request(
        "DELETE",
        url: url,
        apiKey: config.serviceRoleKey,
        bearerToken: config.serviceRoleKey,
        expectedStatuses: 200..<300
    )
}

func deleteUser(config: SupabaseConfig, user: SmokeUser) {
    let tables = [
        "friends",
        "focus_schedules",
        "focus_modes",
        "blocked_websites",
        "timer_states",
        "devices",
        "focus_sessions",
        "user_settings",
        "user_stats"
    ]

    for table in tables {
        deleteRows(config: config, table: table, userID: user.id)
    }

    guard let url = try? makeURL(
        base: config.projectURL,
        path: "/auth/v1/admin/users/\(user.id)",
        queryItems: [URLQueryItem(name: "should_soft_delete", value: "false")]
    ) else {
        return
    }

    _ = try? request(
        "DELETE",
        url: url,
        apiKey: config.serviceRoleKey,
        bearerToken: config.serviceRoleKey,
        expectedStatuses: 200..<300
    )
}

func restURL(config: SupabaseConfig, table: String, queryItems: [URLQueryItem] = []) throws -> URL {
    try makeURL(base: config.projectURL, path: "/rest/v1/\(table)", queryItems: queryItems)
}

func selectRows(config: SupabaseConfig, user: SmokeUser, table: String, queryItems: [URLQueryItem]) throws -> [[String: Any]] {
    let url = try restURL(config: config, table: table, queryItems: queryItems)
    let (data, _) = try request(
        "GET",
        url: url,
        apiKey: config.publishableKey,
        bearerToken: user.accessToken
    )

    return try jsonArray(from: data)
}

func selectRowsWithService(config: SupabaseConfig, table: String, queryItems: [URLQueryItem]) throws -> [[String: Any]] {
    let url = try restURL(config: config, table: table, queryItems: queryItems)
    let (data, _) = try request(
        "GET",
        url: url,
        apiKey: config.serviceRoleKey,
        bearerToken: config.serviceRoleKey
    )

    return try jsonArray(from: data)
}

func assert(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() {
        throw SmokeTestError.assertionFailed(message)
    }
}

func verifyCleanup(config: SupabaseConfig, runID: String, primaryUserID: String, smokeDomain: String) throws {
    let remainingWebsites = try selectRowsWithService(
        config: config,
        table: "blocked_websites",
        queryItems: [
            URLQueryItem(name: "select", value: "id"),
            URLQueryItem(name: "domain", value: "eq.\(smokeDomain)")
        ]
    )
    try assert(remainingWebsites.isEmpty, "Cleanup left blocked website smoke rows behind.")

    let remainingTimerStates = try selectRowsWithService(
        config: config,
        table: "timer_states",
        queryItems: [
            URLQueryItem(name: "select", value: "id"),
            URLQueryItem(name: "user_id", value: "eq.\(primaryUserID)")
        ]
    )
    try assert(remainingTimerStates.isEmpty, "Cleanup left timer state smoke rows behind.")

    let remainingDevices = try selectRowsWithService(
        config: config,
        table: "devices",
        queryItems: [
            URLQueryItem(name: "select", value: "id"),
            URLQueryItem(name: "device_id", value: "in.(smoke-ios-\(runID),smoke-macos-\(runID))")
        ]
    )
    try assert(remainingDevices.isEmpty, "Cleanup left device smoke rows behind.")

    let remainingSessions = try selectRowsWithService(
        config: config,
        table: "focus_sessions",
        queryItems: [
            URLQueryItem(name: "select", value: "id"),
            URLQueryItem(name: "device_id", value: "eq.smoke-session-\(runID)")
        ]
    )
    try assert(remainingSessions.isEmpty, "Cleanup left focus session smoke rows behind.")

    let remainingModes = try selectRowsWithService(
        config: config,
        table: "focus_modes",
        queryItems: [
            URLQueryItem(name: "select", value: "id"),
            URLQueryItem(name: "device_id", value: "eq.smoke-mode-\(runID)")
        ]
    )
    try assert(remainingModes.isEmpty, "Cleanup left focus mode smoke rows behind.")

    let remainingSchedules = try selectRowsWithService(
        config: config,
        table: "focus_schedules",
        queryItems: [
            URLQueryItem(name: "select", value: "id"),
            URLQueryItem(name: "device_id", value: "eq.smoke-schedule-\(runID)")
        ]
    )
    try assert(remainingSchedules.isEmpty, "Cleanup left focus schedule smoke rows behind.")
}

func runSmokeTest() throws {
    let config = try loadConfig()
    let runID = String(UUID().uuidString.prefix(8)).lowercased()
    var createdUsers: [SmokeUser] = []

    do {
        let primaryUser = try createUser(config: config, runID: runID, suffix: "primary")
        createdUsers.append(primaryUser)
        let otherUser = try createUser(config: config, runID: runID, suffix: "other")
        createdUsers.append(otherUser)

        let now = Date()
        let nowString = isoFormatter.string(from: now)
        let endString = isoFormatter.string(from: now.addingTimeInterval(25 * 60))
        let smokeDomain = "refocus-smoke-\(runID).example"

        let websiteInsert: [String: Any] = [
            "id": UUID().uuidString,
            "user_id": primaryUser.id,
            "domain": smokeDomain,
            "created_at": nowString
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "blocked_websites"),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: websiteInsert,
            prefer: "return=representation"
        )

        let websites = try selectRows(
            config: config,
            user: primaryUser,
            table: "blocked_websites",
            queryItems: [
                URLQueryItem(name: "select", value: "domain"),
                URLQueryItem(name: "domain", value: "eq.\(smokeDomain)")
            ]
        )
        try assert(websites.count == 1, "Primary user could not read inserted blocked website.")

        let timerModeID = UUID().uuidString
        let activeSessionID = UUID().uuidString
        let timerPolicyDomains = [smokeDomain, "timer-policy-\(runID).example.com"]
        let timerState: [String: Any] = [
            "id": UUID().uuidString,
            "user_id": primaryUser.id,
            "is_active": true,
            "start_time": nowString,
            "end_time": endString,
            "planned_duration_seconds": 1500,
            "active_session_id": activeSessionID,
            "mode_id": timerModeID,
            "mode_name": "Smoke Deep Work",
            "mode_icon": "scope",
            "active_website_domains": timerPolicyDomains,
            "last_modified_by": "smoke-ios",
            "last_modified_at": nowString
        ]
        _ = try request(
            "POST",
            url: restURL(
                config: config,
                table: "timer_states",
                queryItems: [URLQueryItem(name: "on_conflict", value: "user_id")]
            ),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: timerState,
            prefer: "resolution=merge-duplicates,return=representation"
        )

        let timerRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "timer_states",
            queryItems: [
                URLQueryItem(name: "select", value: "is_active,last_modified_by,planned_duration_seconds,active_session_id,mode_id,mode_name,mode_icon,active_website_domains"),
                URLQueryItem(name: "user_id", value: "eq.\(primaryUser.id)")
            ]
        )
        try assert(timerRows.count == 1, "Primary user could not read upserted timer state.")
        let timerRow = timerRows[0]
        try assert(timerRow["is_active"] as? Bool == true, "Timer state was not active after upsert.")
        try assert(timerRow["last_modified_by"] as? String == "smoke-ios", "Timer modifier did not round-trip.")
        try assert((timerRow["active_session_id"] as? String)?.lowercased() == activeSessionID.lowercased(), "Timer active session id did not round-trip.")
        try assert((timerRow["mode_id"] as? String)?.lowercased() == timerModeID.lowercased(), "Timer mode id did not round-trip.")
        try assert(timerRow["mode_name"] as? String == "Smoke Deep Work", "Timer mode name did not round-trip.")
        try assert(timerRow["mode_icon"] as? String == "scope", "Timer mode icon did not round-trip.")
        let roundTrippedTimerPolicy = timerRow["active_website_domains"] as? [String] ?? []
        try assert(
            Set(roundTrippedTimerPolicy) == Set(timerPolicyDomains),
            "Timer active website policy snapshot did not round-trip."
        )

        _ = try request(
            "PATCH",
            url: restURL(
                config: config,
                table: "timer_states",
                queryItems: [URLQueryItem(name: "user_id", value: "eq.\(primaryUser.id)")]
            ),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: [
                "is_active": false,
                "active_session_id": NSNull(),
                "mode_id": NSNull(),
                "mode_name": NSNull(),
                "mode_icon": NSNull(),
                "active_website_domains": [],
                "last_modified_by": "smoke-macos",
                "last_modified_at": isoFormatter.string(from: Date())
            ],
            prefer: "return=representation"
        )

        let updatedTimerRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "timer_states",
            queryItems: [
                URLQueryItem(name: "select", value: "is_active,last_modified_by,active_session_id,mode_name,active_website_domains"),
                URLQueryItem(name: "user_id", value: "eq.\(primaryUser.id)")
            ]
        )
        let updatedTimerRow = updatedTimerRows[0]
        try assert(updatedTimerRow["is_active"] as? Bool == false, "Timer state did not update inactive.")
        try assert(updatedTimerRow["last_modified_by"] as? String == "smoke-macos", "Timer update did not preserve macOS modifier.")
        try assert(updatedTimerRow["active_session_id"] is NSNull || updatedTimerRow["active_session_id"] == nil, "Timer active session id did not clear on stop.")
        try assert(updatedTimerRow["mode_name"] is NSNull || updatedTimerRow["mode_name"] == nil, "Timer mode name did not clear on stop.")
        try assert((updatedTimerRow["active_website_domains"] as? [String] ?? []).isEmpty, "Timer active website policy snapshot did not clear on stop.")

        let devicePolicyFingerprint = String(repeating: "a", count: 64)
        let devices: [[String: Any]] = [
            [
                "device_id": "smoke-ios-\(runID)",
                "user_id": primaryUser.id,
                "device_name": "Smoke iPhone",
                "platform": "ios",
                "os_version": "26.5",
                "last_seen_at": nowString,
                "website_policy_domain_count": 2,
                "website_policy_fingerprint": devicePolicyFingerprint,
                "website_policy_updated_at": nowString
            ],
            [
                "device_id": "smoke-macos-\(runID)",
                "user_id": primaryUser.id,
                "device_name": "Smoke Mac",
                "platform": "macos",
                "os_version": "15.6",
                "last_seen_at": nowString,
                "website_policy_domain_count": 2,
                "website_policy_fingerprint": devicePolicyFingerprint,
                "website_policy_updated_at": nowString
            ]
        ]
        _ = try request(
            "POST",
            url: restURL(
                config: config,
                table: "devices",
                queryItems: [URLQueryItem(name: "on_conflict", value: "user_id,device_id")]
            ),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: devices,
            prefer: "resolution=merge-duplicates,return=representation"
        )

        let deviceRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "devices",
            queryItems: [
                URLQueryItem(name: "select", value: "device_id,platform,website_policy_domain_count,website_policy_fingerprint,website_policy_updated_at"),
                URLQueryItem(name: "device_id", value: "in.(smoke-ios-\(runID),smoke-macos-\(runID))")
            ]
        )
        try assert(deviceRows.count == 2, "Connected-device registry did not return both simulated devices.")
        for row in deviceRows {
            try assert(row["website_policy_domain_count"] as? Int == 2, "Device website policy count did not round-trip.")
            try assert(row["website_policy_fingerprint"] as? String == devicePolicyFingerprint, "Device website policy fingerprint did not round-trip.")
            try assert(!(row["website_policy_updated_at"] is NSNull) && row["website_policy_updated_at"] != nil, "Device website policy timestamp did not round-trip.")
        }

        let modeID = UUID().uuidString
        let focusMode: [String: Any] = [
            "id": modeID,
            "user_id": primaryUser.id,
            "name": "Smoke Deep Work \(runID)",
            "icon": "scope",
            "color": "2F6BFF",
            "duration_seconds": 2700,
            "is_strict_mode": true,
            "website_domains": [smokeDomain],
            "theme_gradient_primary": "2F6BFF",
            "theme_gradient_secondary": "0F172A",
            "created_at": nowString,
            "last_used_at": nowString,
            "updated_at": nowString,
            "device_id": "smoke-mode-\(runID)"
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "focus_modes"),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: focusMode,
            prefer: "return=representation"
        )

        let modeRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "focus_modes",
            queryItems: [
                URLQueryItem(name: "select", value: "id,name,duration_seconds,is_strict_mode,website_domains,device_id"),
                URLQueryItem(name: "id", value: "eq.\(modeID)")
            ]
        )
        try assert(modeRows.count == 1, "Focus mode did not insert for the primary user.")
        try assert(modeRows.first?["duration_seconds"] as? Int == 2700, "Focus mode duration did not round-trip.")
        try assert(modeRows.first?["is_strict_mode"] as? Bool == true, "Focus mode strict flag did not round-trip.")
        try assert(modeRows.first?["device_id"] as? String == "smoke-mode-\(runID)", "Focus mode device id did not round-trip.")

        let scheduleID = UUID().uuidString
        let focusSchedule: [String: Any] = [
            "id": scheduleID,
            "user_id": primaryUser.id,
            "name": "Smoke Morning Block \(runID)",
            "start_hour": 9,
            "start_minute": 15,
            "end_hour": 10,
            "end_minute": 45,
            "days": [2, 3, 4, 5, 6],
            "is_enabled": true,
            "is_strict_mode": true,
            "focus_mode_id": modeID,
            "website_domains": [smokeDomain],
            "theme_gradient_primary": "2F6BFF",
            "theme_gradient_secondary": "0F172A",
            "created_at": nowString,
            "updated_at": nowString,
            "device_id": "smoke-schedule-\(runID)"
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "focus_schedules"),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: focusSchedule,
            prefer: "return=representation"
        )

        let scheduleRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "focus_schedules",
            queryItems: [
                URLQueryItem(name: "select", value: "id,name,start_hour,start_minute,end_hour,end_minute,is_enabled,is_strict_mode,focus_mode_id,website_domains,device_id"),
                URLQueryItem(name: "id", value: "eq.\(scheduleID)")
            ]
        )
        try assert(scheduleRows.count == 1, "Focus schedule did not insert for the primary user.")
        try assert(scheduleRows.first?["is_enabled"] as? Bool == true, "Focus schedule enabled flag did not round-trip.")
        try assert(scheduleRows.first?["is_strict_mode"] as? Bool == true, "Focus schedule strict flag did not round-trip.")
        try assert(
            (scheduleRows.first?["focus_mode_id"] as? String)?.lowercased() == modeID.lowercased(),
            "Focus schedule mode id did not round-trip."
        )

        let settingsID = UUID().uuidString
        let monthStart = String(nowString.prefix(8)) + "01"
        let userSettings: [String: Any] = [
            "id": settingsID,
            "user_id": primaryUser.id,
            "is_strict_mode_enabled": true,
            "minimum_commitment_minutes": 15,
            "exits_used_this_month": 1,
            "month_start_date": monthStart,
            "weekly_goal_hours": 12.5,
            "created_at": nowString,
            "updated_at": nowString
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "user_settings"),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: userSettings,
            prefer: "return=representation"
        )

        _ = try request(
            "PATCH",
            url: restURL(
                config: config,
                table: "user_settings",
                queryItems: [URLQueryItem(name: "user_id", value: "eq.\(primaryUser.id)")]
            ),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: [
                "weekly_goal_hours": 15.5,
                "updated_at": isoFormatter.string(from: Date())
            ],
            prefer: "return=representation"
        )

        let settingsRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "user_settings",
            queryItems: [
                URLQueryItem(name: "select", value: "is_strict_mode_enabled,minimum_commitment_minutes,exits_used_this_month,month_start_date,weekly_goal_hours"),
                URLQueryItem(name: "user_id", value: "eq.\(primaryUser.id)")
            ]
        )
        try assert(settingsRows.count == 1, "User settings did not insert for the primary user.")
        try assert(settingsRows.first?["is_strict_mode_enabled"] as? Bool == true, "Strict setting did not round-trip.")
        try assert(settingsRows.first?["minimum_commitment_minutes"] as? Int == 15, "Minimum commitment did not round-trip.")
        if let weeklyGoal = settingsRows.first?["weekly_goal_hours"] as? Double {
            try assert(weeklyGoal == 15.5, "Weekly goal update did not round-trip.")
        } else if let weeklyGoal = settingsRows.first?["weekly_goal_hours"] as? Int {
            try assert(Double(weeklyGoal) == 15.5, "Weekly goal update did not round-trip.")
        } else {
            throw SmokeTestError.assertionFailed("Weekly goal returned an unexpected type.")
        }

        let focusSession: [String: Any] = [
            "id": UUID().uuidString,
            "user_id": primaryUser.id,
            "device_id": "smoke-session-\(runID)",
            "start_time": isoFormatter.string(from: now.addingTimeInterval(-30 * 60)),
            "end_time": nowString,
            "planned_duration_seconds": 1800,
            "actual_duration_seconds": 1800,
            "was_completed": true,
            "blocked_website_count": 1,
            "blocked_app_count": 2,
            "blocked_websites": [smokeDomain],
            "mode_name": "Deep Work",
            "is_hard_mode": true,
            "created_at": nowString
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "focus_sessions"),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: focusSession,
            prefer: "return=representation"
        )

        let sessionRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "focus_sessions",
            queryItems: [
                URLQueryItem(name: "select", value: "device_id,blocked_website_count,blocked_app_count,blocked_websites,mode_name,is_hard_mode"),
                URLQueryItem(name: "device_id", value: "eq.smoke-session-\(runID)")
            ]
        )
        try assert(sessionRows.count == 1, "Focus session metadata did not insert for the primary user.")
        let sessionRow = sessionRows[0]
        try assert(sessionRow["blocked_website_count"] as? Int == 1, "Focus session website count did not round-trip.")
        try assert(sessionRow["blocked_app_count"] as? Int == 2, "Focus session app count did not round-trip.")
        try assert(sessionRow["mode_name"] as? String == "Deep Work", "Focus session mode name did not round-trip.")
        try assert(sessionRow["is_hard_mode"] as? Bool == true, "Focus session hard-mode flag did not round-trip.")

        let statsRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "user_stats",
            queryItems: [
                URLQueryItem(name: "select", value: "total_xp,total_sessions,completed_sessions,total_focus_seconds"),
                URLQueryItem(name: "user_id", value: "eq.\(primaryUser.id)")
            ]
        )
        try assert(statsRows.count == 1, "Focus session trigger did not create user stats.")
        let statsRow = statsRows[0]
        try assert(statsRow["total_xp"] as? Int == 900, "Hard-mode session XP should be 900 for a completed 30-minute session.")
        try assert(statsRow["total_sessions"] as? Int == 1, "Focus session trigger did not count total sessions.")
        try assert(statsRow["completed_sessions"] as? Int == 1, "Focus session trigger did not count completed sessions.")
        try assert(statsRow["total_focus_seconds"] as? Int == 1800, "Focus session trigger did not count focus seconds.")

        let otherStats: [String: Any] = [
            "id": UUID().uuidString,
            "user_id": otherUser.id,
            "total_xp": 1200,
            "current_level": 2,
            "current_streak": 4,
            "longest_streak": 4,
            "total_focus_seconds": 7200,
            "total_focus_minutes": 120,
            "total_sessions": 6,
            "completed_sessions": 5,
            "username": "smoke_friend_\(runID)",
            "avatar_url": NSNull(),
            "updated_at": nowString
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "user_stats"),
            apiKey: config.publishableKey,
            bearerToken: otherUser.accessToken,
            body: otherStats,
            prefer: "return=representation"
        )

        let socialProfileRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "user_stats",
            queryItems: [
                URLQueryItem(name: "select", value: "user_id,username,avatar_url,current_level,current_streak"),
                URLQueryItem(name: "user_id", value: "eq.\(otherUser.id)")
            ]
        )
        try assert(socialProfileRows.count == 1, "Authenticated social profile read policy did not expose friend stats.")
        try assert(socialProfileRows.first?["username"] as? String == "smoke_friend_\(runID)", "Social profile username did not round-trip.")
        try assert(socialProfileRows.first?["current_level"] as? Int == 2, "Social profile current_level did not round-trip.")

        let friendRow: [String: Any] = [
            "id": UUID().uuidString,
            "user_id": primaryUser.id,
            "friend_user_id": otherUser.id,
            "status": "accepted",
            "created_at": nowString
        ]
        _ = try request(
            "POST",
            url: restURL(config: config, table: "friends"),
            apiKey: config.publishableKey,
            bearerToken: primaryUser.accessToken,
            body: friendRow,
            prefer: "return=representation"
        )

        let acceptedFriendRows = try selectRows(
            config: config,
            user: primaryUser,
            table: "friends",
            queryItems: [
                URLQueryItem(name: "select", value: "id,user_id,friend_user_id,status,created_at"),
                URLQueryItem(name: "or", value: "(user_id.eq.\(primaryUser.id),friend_user_id.eq.\(primaryUser.id))"),
                URLQueryItem(name: "status", value: "eq.accepted")
            ]
        )
        try assert(acceptedFriendRows.count == 1, "Accepted friend rows did not load with the explicit OR filter.")
        try assert(acceptedFriendRows.first?["friend_user_id"] as? String == otherUser.id, "Friend row did not preserve the other user's id.")

        let isolatedWebsites = try selectRows(
            config: config,
            user: otherUser,
            table: "blocked_websites",
            queryItems: [
                URLQueryItem(name: "select", value: "domain"),
                URLQueryItem(name: "domain", value: "eq.\(smokeDomain)")
            ]
        )
        try assert(isolatedWebsites.isEmpty, "Second user could see primary user's blocked website.")

        do {
            _ = try request(
                "POST",
                url: restURL(config: config, table: "blocked_websites"),
                apiKey: config.publishableKey,
                bearerToken: otherUser.accessToken,
                body: [
                    "id": UUID().uuidString,
                    "user_id": primaryUser.id,
                    "domain": "refocus-smoke-rls-\(runID).example",
                    "created_at": nowString
                ],
                prefer: "return=representation"
            )
            throw SmokeTestError.assertionFailed("Second user inserted a row for primary user's user_id.")
        } catch SmokeTestError.httpFailure(let message) {
            guard message.contains("HTTP 401") || message.contains("HTTP 403") else {
                throw SmokeTestError.httpFailure(message)
            }
        }

        for user in createdUsers.reversed() {
            deleteUser(config: config, user: user)
        }
        try verifyCleanup(
            config: config,
            runID: runID,
            primaryUserID: primaryUser.id,
            smokeDomain: smokeDomain
        )

        print(
            """
            Live Supabase sync smoke passed: created temporary confirmed users, verified authenticated RLS writes/reads for blocked_websites, timer_states including selected mode metadata and active website policy snapshots, devices with website policy fingerprints, focus_modes, focus_schedules, user_settings, app-shaped hard-mode focus_sessions, social profile reads, and accepted friend lookups; proved timer policy snapshot clearing, hard-mode XP stats, user isolation, and cleanup of test rows/users.
            """
        )
    } catch {
        for user in createdUsers.reversed() {
            deleteUser(config: config, user: user)
        }

        throw error
    }
}

do {
    try runSmokeTest()
} catch {
    let message = "Live Supabase sync smoke failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
