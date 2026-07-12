import Foundation

enum WebsiteDomainMatcher {
    /// Normalizes a pasted URL, host, wildcard, or domain into the canonical saved-site domain.
    static func normalize(_ input: String) -> String {
        var domain = input
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        if let schemeRange = domain.range(of: "://") {
            domain = String(domain[schemeRange.upperBound...])
        }

        if let delimiterIndex = domain.firstIndex(where: { "/?#".contains($0) }) {
            domain = String(domain[..<delimiterIndex])
        }

        if let atIndex = domain.lastIndex(of: "@") {
            domain = String(domain[domain.index(after: atIndex)...])
        }

        if let colonIndex = domain.lastIndex(of: ":") {
            let port = domain[domain.index(after: colonIndex)...]
            if !port.isEmpty && port.allSatisfy(\.isNumber) {
                domain = String(domain[..<colonIndex])
            }
        }

        while domain.hasPrefix("*.") {
            domain.removeFirst(2)
        }

        while domain.hasPrefix(".") {
            domain.removeFirst()
        }

        if domain.hasPrefix("www.") {
            domain.removeFirst("www.".count)
        }

        while domain.hasSuffix(".") {
            domain.removeLast()
        }

        return domain.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func matches(host: String, blockedDomain: String) -> Bool {
        let normalizedHost = normalize(host)
        let normalizedBlockedDomain = normalize(blockedDomain)
        guard !normalizedHost.isEmpty, !normalizedBlockedDomain.isEmpty else { return false }

        return normalizedHost == normalizedBlockedDomain ||
            normalizedHost.hasSuffix(".\(normalizedBlockedDomain)")
    }

    static func matches(host: String, blockedDomains: Set<String>) -> Bool {
        blockedDomains.contains { blockedDomain in
            matches(host: host, blockedDomain: blockedDomain)
        }
    }
}
