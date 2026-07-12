import Foundation

struct SafariContentBlockerRule: Codable, Equatable {
    let trigger: Trigger
    let action: Action

    struct Trigger: Codable, Equatable {
        let urlFilter: String
        let urlFilterIsCaseSensitive: Bool
        let loadType: [String]

        enum CodingKeys: String, CodingKey {
            case urlFilter = "url-filter"
            case urlFilterIsCaseSensitive = "url-filter-is-case-sensitive"
            case loadType = "load-type"
        }
    }

    struct Action: Codable, Equatable {
        let type: String
    }
}

enum SafariContentBlockerRuleBuilder {
    static func rules(for domains: Set<String>) -> [SafariContentBlockerRule] {
        let normalizedDomains = domains
            .map(WebsiteDomainMatcher.normalize)
            .filter { !$0.isEmpty }
            .sorted()

        guard !normalizedDomains.isEmpty else {
            return [emptyRule]
        }

        return normalizedDomains.map { domain in
            SafariContentBlockerRule(
                trigger: .init(
                    urlFilter: urlFilter(for: domain),
                    urlFilterIsCaseSensitive: false,
                    loadType: ["first-party", "third-party"]
                ),
                action: .init(type: "block")
            )
        }
    }

    static func urlFilter(for normalizedDomain: String) -> String {
        let escapedDomain = NSRegularExpression.escapedPattern(for: normalizedDomain)
        return #"^https?://([^/?#]+\.)?\#(escapedDomain)(:[0-9]+)?([/?#]|$).*"#
    }

    private static var emptyRule: SafariContentBlockerRule {
        SafariContentBlockerRule(
            trigger: .init(
                urlFilter: "^$",
                urlFilterIsCaseSensitive: false,
                loadType: ["first-party", "third-party"]
            ),
            action: .init(type: "block")
        )
    }
}
