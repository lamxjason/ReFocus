import Foundation
import CryptoKit

/// Represents a blocked website domain synced across all devices
struct BlockedWebsite: Codable, Identifiable, Equatable, Hashable, Sendable {
    let id: UUID
    let userId: UUID
    let domain: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case domain
        case createdAt = "created_at"
    }

    init(id: UUID = UUID(), userId: UUID, domain: String, createdAt: Date = Date()) {
        self.id = id
        self.userId = userId
        // Normalize domain: remove protocol, www, and trailing slashes
        self.domain = Self.normalizeDomain(domain)
        self.createdAt = createdAt
    }

    /// Normalizes a domain string by removing protocol, common prefixes, ports, and trailing URL content.
    static func normalizeDomain(_ input: String) -> String {
        WebsiteDomainMatcher.normalize(input)
    }

    /// Checks if a given URL host matches this blocked domain
    func matches(host: String) -> Bool {
        WebsiteDomainMatcher.matches(host: host, blockedDomain: domain)
    }
}

// MARK: - Collection Extensions

extension Collection where Element == BlockedWebsite {
    /// Returns the set of all domain strings
    var domains: Set<String> {
        Set(map { $0.domain })
    }

    /// Checks if any blocked website matches the given host
    func containsMatch(for host: String) -> Bool {
        contains { $0.matches(host: host) }
    }
}

/// Privacy-preserving proof that a device has seen a specific website policy.
struct WebsitePolicySnapshot: Equatable, Sendable {
    let domainCount: Int
    let fingerprint: String
    let updatedAt: Date

    init(domains: Set<String>, updatedAt: Date = Date()) {
        let normalizedDomains = domains
            .map(BlockedWebsite.normalizeDomain)
            .filter { !$0.isEmpty }
            .sorted()
        let policyInput = normalizedDomains.joined(separator: "\n")
        let digest = SHA256.hash(data: Data(policyInput.utf8))

        self.domainCount = normalizedDomains.count
        self.fingerprint = digest.map { String(format: "%02x", $0) }.joined()
        self.updatedAt = updatedAt
    }
}
