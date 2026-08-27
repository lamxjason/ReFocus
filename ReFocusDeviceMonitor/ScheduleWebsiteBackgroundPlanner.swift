import Foundation

/// Schedule Device Activity cannot carry Safari hosts as Screen Time tokens.
/// Persist string domains on the weekday payload and compile the same union
/// the in-process Safari writer uses.
public enum ScheduleWebsiteBackgroundPlanner {
    public static let globalDomainsKey = "website.union.globalDomains"
    public static let sessionDomainsKey = "website.union.sessionDomains"
    public static let sessionActiveKey = "website.union.sessionActive"
    public static let nonTimerActiveKey = "website.union.nonTimerActive"
    public static let writeFailedKey = "website.union.backgroundWriteFailed"
    public static let blockerEnabledKey = "website.union.blockerEnabled"
    public static let blockerListFilename = "blockerList.json"

    public static func payloadWebsiteDomains(_ raw: [String]) -> [String] {
        Array(
            Set(
                raw.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty }
            )
        ).sorted()
    }

    public static func compiled(
        global: [String],
        session: [String],
        matchingScheduleDomains: [String]
    ) -> Set<String> {
        WebsiteEnforcementUnionPlanner.compiled(
            global: Set(global),
            session: Set(session),
            schedule: Set(matchingScheduleDomains)
        )
    }

    public static func domainsToWrite(
        compiled: Set<String>,
        sessionActive: Bool,
        scheduleWindowsActive: Bool,
        nonTimerContextActive: Bool = false
    ) -> Set<String> {
        WebsiteEnforcementUnionPlanner.shouldBlock(
            compiled: compiled,
            sessionActive: sessionActive,
            nonTimerContextActive: scheduleWindowsActive || nonTimerContextActive
        ) ? compiled : []
    }

    public static func shouldPublishScheduleReasons(
        needsSafari: Bool,
        writeSucceeded: Bool,
        blockerEnabled: Bool
    ) -> Bool {
        if needsSafari {
            return writeSucceeded && blockerEnabled
        }
        return true
    }

    public static func monitorMayPublishContextName(
        hasStoreTokens: Bool,
        needsSafari: Bool,
        writeSucceeded: Bool,
        blockerEnabled: Bool
    ) -> Bool {
        if needsSafari {
            return writeSucceeded && blockerEnabled
        }
        return hasStoreTokens
    }

    public static func persistBlockerEnabled(defaults: UserDefaults, enabled: Bool) {
        defaults.set(enabled, forKey: blockerEnabledKey)
    }

    public static func loadBlockerEnabled(defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: blockerEnabledKey)
    }

    public static func blockerListJSON(domains: Set<String>) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(SafariContentBlockerRuleBuilder.rules(for: domains))
    }

    public static func persistUnionInputs(
        defaults: UserDefaults,
        global: Set<String>,
        session: Set<String>,
        sessionActive: Bool,
        nonTimerActive: Bool
    ) {
        defaults.set(payloadWebsiteDomains(Array(global)), forKey: globalDomainsKey)
        defaults.set(payloadWebsiteDomains(Array(session)), forKey: sessionDomainsKey)
        defaults.set(sessionActive, forKey: sessionActiveKey)
        defaults.set(nonTimerActive, forKey: nonTimerActiveKey)
    }

    public static func loadUnionInputs(
        defaults: UserDefaults
    ) -> (global: [String], session: [String], sessionActive: Bool, nonTimerActive: Bool) {
        (
            defaults.stringArray(forKey: globalDomainsKey) ?? [],
            defaults.stringArray(forKey: sessionDomainsKey) ?? [],
            defaults.bool(forKey: sessionActiveKey),
            defaults.bool(forKey: nonTimerActiveKey)
        )
    }
}
