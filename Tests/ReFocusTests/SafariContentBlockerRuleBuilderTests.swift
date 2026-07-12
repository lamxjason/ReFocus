import XCTest
@testable import ReFocus

final class SafariContentBlockerRuleBuilderTests: XCTestCase {
    func testRulesMatchRootDomainSubdomainsPortsAndPaths() throws {
        let filter = try XCTUnwrap(
            SafariContentBlockerRuleBuilder.rules(for: ["youtube.com"]).first?.trigger.urlFilter
        )
        let regex = try NSRegularExpression(pattern: filter)

        XCTAssertTrue(regex.matches("https://youtube.com"))
        XCTAssertTrue(regex.matches("https://youtube.com/watch?v=abc"))
        XCTAssertTrue(regex.matches("https://www.youtube.com/shorts"))
        XCTAssertTrue(regex.matches("http://m.youtube.com:8080/feed"))
    }

    func testRulesDoNotMatchLookalikeDomains() throws {
        let filter = try XCTUnwrap(
            SafariContentBlockerRuleBuilder.rules(for: ["youtube.com"]).first?.trigger.urlFilter
        )
        let regex = try NSRegularExpression(pattern: filter)

        XCTAssertFalse(regex.matches("https://notyoutube.com/watch"))
        XCTAssertFalse(regex.matches("https://youtube.com.evil.example/watch"))
        XCTAssertFalse(regex.matches("https://evil-youtube.com/watch"))
    }

    func testRulesNormalizeAndSortDomainsForStableOutput() {
        let rules = SafariContentBlockerRuleBuilder.rules(
            for: ["https://www.youtube.com/watch", "reddit.com"]
        )

        XCTAssertEqual(rules.count, 2)
        XCTAssertTrue(rules[0].trigger.urlFilter.contains("reddit\\.com"))
        XCTAssertTrue(rules[1].trigger.urlFilter.contains("youtube\\.com"))
    }

    func testEmptyRulesUseNeverMatchingFilter() {
        let rules = SafariContentBlockerRuleBuilder.rules(for: [])

        XCTAssertEqual(rules.count, 1)
        XCTAssertEqual(rules.first?.trigger.urlFilter, "^$")
    }
}

private extension NSRegularExpression {
    func matches(_ value: String) -> Bool {
        let range = NSRange(value.startIndex..<value.endIndex, in: value)
        return firstMatch(in: value, range: range) != nil
    }
}
