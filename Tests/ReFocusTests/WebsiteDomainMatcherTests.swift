import XCTest
@testable import ReFocus

final class WebsiteDomainMatcherTests: XCTestCase {
    func testNormalizeDomainCollapsesPastedBrowserUrlsToOneDomain() {
        XCTAssertEqual(
            WebsiteDomainMatcher.normalize(" https://www.Tinder.com:443/explore?source=feed#top "),
            "tinder.com"
        )
        XCTAssertEqual(WebsiteDomainMatcher.normalize("*.tinder.com."), "tinder.com")
        XCTAssertEqual(WebsiteDomainMatcher.normalize(".www.tinder.com."), "tinder.com")
        XCTAssertEqual(WebsiteDomainMatcher.normalize("http://user:pass@www.tinder.com/path"), "tinder.com")
        XCTAssertEqual(WebsiteDomainMatcher.normalize("tinder.com?ref=share"), "tinder.com")
    }

    func testMatchesRootDomainAndSubdomainsButNotLookalikes() {
        let blocked = Set(["https://www.tinder.com/login"].map(WebsiteDomainMatcher.normalize))

        XCTAssertTrue(WebsiteDomainMatcher.matches(host: "tinder.com", blockedDomains: blocked))
        XCTAssertTrue(WebsiteDomainMatcher.matches(host: "www.tinder.com.", blockedDomains: blocked))
        XCTAssertTrue(WebsiteDomainMatcher.matches(host: "api.tinder.com:443", blockedDomains: blocked))
        XCTAssertTrue(WebsiteDomainMatcher.matches(host: "photos.api.tinder.com", blockedDomains: blocked))
        XCTAssertFalse(WebsiteDomainMatcher.matches(host: "not-tinder.com", blockedDomains: blocked))
        XCTAssertFalse(WebsiteDomainMatcher.matches(host: "tinder.com.evil.example", blockedDomains: blocked))
    }
}
