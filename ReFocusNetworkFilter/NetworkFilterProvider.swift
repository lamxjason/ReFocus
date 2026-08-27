import Foundation
import NetworkExtension

private final class FilterStartupCompletion: @unchecked Sendable {
    private let handler: (Error?) -> Void

    init(_ handler: @escaping (Error?) -> Void) {
        self.handler = handler
    }

    func complete(_ error: Error?) {
        handler(error)
    }
}

final class NetworkFilterProvider: NEFilterDataProvider {
    private static let appGroupId = "group.com.refocus.shared"
    private static let blockedDomainsKey = "blockedDomains"
    private static let blockingIsActiveKey = "networkFilterBlockingIsActive"
    private static let observedFlowCountKey = "networkFilterObservedFlowCount"
    private static let blockedFlowCountKey = "networkFilterBlockedFlowCount"
    private static let lastObservedHostKey = "networkFilterLastObservedHost"
    private static let lastObservedAtKey = "networkFilterLastObservedAt"
    private static let lastBlockedHostKey = "networkFilterLastBlockedHost"
    private static let lastBlockedAtKey = "networkFilterLastBlockedAt"

    private var blockedDomains: Set<String> = []
    private var blockingIsActive = false
    private var lastObservedReceiptAt: Date = .distantPast
    private let cacheLock = NSLock()
    private var darwinObserverPointer: UnsafeMutableRawPointer?

    override init() {
        super.init()
        installDarwinObserver()
        if shouldReloadCache(trigger: .start) {
            reloadBlockedDomains()
        }
    }

    deinit {
        removeDarwinObserver()
    }

    override func startFilter(completionHandler: @escaping (Error?) -> Void) {
        if shouldReloadCache(trigger: .start) {
            reloadBlockedDomains()
        }

        let outboundTCPRule = NEFilterRule(
            networkRule: NENetworkRule(
                __remoteNetwork: nil,
                remotePrefix: 0,
                localNetwork: nil,
                localPrefix: 0,
                protocol: .TCP,
                direction: .outbound
            ),
            action: .filterData
        )
        let outboundUDPRule = NEFilterRule(
            networkRule: NENetworkRule(
                __remoteNetwork: nil,
                remotePrefix: 0,
                localNetwork: nil,
                localPrefix: 0,
                protocol: .UDP,
                direction: .outbound
            ),
            action: .filterData
        )
        let filterSettings = NEFilterSettings(
            rules: [outboundTCPRule, outboundUDPRule],
            defaultAction: .allow
        )
        let startupCompletion = FilterStartupCompletion(completionHandler)

        apply(filterSettings) { error in
            startupCompletion.complete(error)
        }
    }

    override func handleNewFlow(_ flow: NEFilterFlow) -> NEFilterNewFlowVerdict {
        if shouldReloadCache(trigger: .newFlow) {
            reloadBlockedDomains()
        }

        let isActive: Bool
        cacheLock.lock()
        isActive = blockingIsActive
        cacheLock.unlock()
        guard isActive else {
            return NEFilterNewFlowVerdict.allow()
        }

        guard let host = normalizedHost(for: flow), !host.isEmpty else {
            return NEFilterNewFlowVerdict.allow()
        }

        let shouldBlock: Bool
        cacheLock.lock()
        shouldBlock = matchesBlockedDomain(host)
        cacheLock.unlock()
        recordRuntimeDecision(host: host, blocked: shouldBlock)

        return shouldBlock
            ? NEFilterNewFlowVerdict.drop()
            : NEFilterNewFlowVerdict.allow()
    }

    private enum CacheReloadTrigger {
        case start
        case darwin
        case newFlow
    }

    private func shouldReloadCache(trigger: CacheReloadTrigger) -> Bool {
        switch trigger {
        case .start, .darwin:
            return true
        case .newFlow:
            return false
        }
    }

    private func installDarwinObserver() {
        let pointer = Unmanaged.passUnretained(self).toOpaque()
        darwinObserverPointer = pointer
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            pointer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let provider = Unmanaged<NetworkFilterProvider>.fromOpaque(observer).takeUnretainedValue()
                if provider.shouldReloadCache(trigger: .darwin) {
                    provider.reloadBlockedDomains()
                }
            },
            "com.refocus.domainsUpdated" as CFString,
            nil,
            .deliverImmediately
        )
    }

    private func removeDarwinObserver() {
        guard let pointer = darwinObserverPointer else { return }
        CFNotificationCenterRemoveEveryObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            pointer
        )
        darwinObserverPointer = nil
    }

    private func reloadBlockedDomains() {
        let defaults = UserDefaults(suiteName: Self.appGroupId)
        let domains = defaults?.stringArray(forKey: Self.blockedDomainsKey) ?? []
        let normalized = Set(domains.map(WebsiteDomainMatcher.normalize).filter { !$0.isEmpty })
        let isActive = defaults?.bool(forKey: Self.blockingIsActiveKey) ?? false
        cacheLock.lock()
        blockedDomains = normalized
        blockingIsActive = isActive
        cacheLock.unlock()
    }

    private func normalizedHost(for flow: NEFilterFlow) -> String? {
        if let host = flow.url?.host {
            return WebsiteDomainMatcher.normalize(host)
        }

        if let socketFlow = flow as? NEFilterSocketFlow,
           let hostname = socketFlow.remoteHostname {
            return WebsiteDomainMatcher.normalize(hostname)
        }

        return nil
    }

    private func matchesBlockedDomain(_ host: String) -> Bool {
        WebsiteDomainMatcher.matches(host: host, blockedDomains: blockedDomains)
    }

    private func recordRuntimeDecision(host: String, blocked: Bool) {
        cacheLock.lock()
        let hasCachedDomains = !blockedDomains.isEmpty
        cacheLock.unlock()
        guard hasCachedDomains,
              blocked || Date().timeIntervalSince(lastObservedReceiptAt) >= 5,
              let defaults = UserDefaults(suiteName: Self.appGroupId) else {
            return
        }

        let now = Date()
        defaults.set(defaults.integer(forKey: Self.observedFlowCountKey) + 1, forKey: Self.observedFlowCountKey)
        defaults.set(host, forKey: Self.lastObservedHostKey)
        defaults.set(now, forKey: Self.lastObservedAtKey)
        lastObservedReceiptAt = now

        if blocked {
            defaults.set(defaults.integer(forKey: Self.blockedFlowCountKey) + 1, forKey: Self.blockedFlowCountKey)
            defaults.set(host, forKey: Self.lastBlockedHostKey)
            defaults.set(now, forKey: Self.lastBlockedAtKey)
        }
    }

    private enum WebsiteDomainMatcher {
        static func matches(host: String, blockedDomains: Set<String>) -> Bool {
            blockedDomains.contains { blockedDomain in
                matches(host: host, blockedDomain: blockedDomain)
            }
        }

        private static func matches(host: String, blockedDomain: String) -> Bool {
            let normalizedHost = normalize(host)
            let normalizedBlockedDomain = normalize(blockedDomain)
            guard !normalizedHost.isEmpty, !normalizedBlockedDomain.isEmpty else { return false }

            return normalizedHost == normalizedBlockedDomain ||
                normalizedHost.hasSuffix(".\(normalizedBlockedDomain)")
        }

        static func normalize(_ input: String) -> String {
            var normalized = input
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()

            if let schemeRange = normalized.range(of: "://") {
                normalized = String(normalized[schemeRange.upperBound...])
            }

            if let delimiterIndex = normalized.firstIndex(where: { "/?#".contains($0) }) {
                normalized = String(normalized[..<delimiterIndex])
            }

            if let atIndex = normalized.lastIndex(of: "@") {
                normalized = String(normalized[normalized.index(after: atIndex)...])
            }

            if let colonIndex = normalized.lastIndex(of: ":") {
                let port = normalized[normalized.index(after: colonIndex)...]
                if !port.isEmpty && port.allSatisfy(\.isNumber) {
                    normalized = String(normalized[..<colonIndex])
                }
            }

            while normalized.hasPrefix("*.") {
                normalized.removeFirst(2)
            }

            while normalized.hasPrefix(".") {
                normalized.removeFirst()
            }

            if normalized.hasPrefix("www.") {
                normalized.removeFirst("www.".count)
            }

            while normalized.hasSuffix(".") {
                normalized.removeLast()
            }

            return normalized.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}
