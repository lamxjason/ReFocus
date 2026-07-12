import XCTest
@testable import ReFocus

final class BlockedWebsiteNormalizationTests: XCTestCase {
    func testNormalizeDomainHandlesFullURLsPortsQueriesFragmentsAndWildcards() {
        XCTAssertEqual(
            BlockedWebsite.normalizeDomain(" https://www.Tinder.com:443/explore?source=feed#top "),
            "tinder.com"
        )
        XCTAssertEqual(BlockedWebsite.normalizeDomain("*.tinder.com."), "tinder.com")
        XCTAssertEqual(BlockedWebsite.normalizeDomain(".www.tinder.com."), "tinder.com")
        XCTAssertEqual(BlockedWebsite.normalizeDomain("http://user:pass@www.tinder.com/path"), "tinder.com")
        XCTAssertEqual(BlockedWebsite.normalizeDomain("tinder.com?ref=share"), "tinder.com")
    }

    func testMatchesHostNormalizesSubdomainsPortsAndTrailingDots() {
        let website = BlockedWebsite(userId: UUID(), domain: "https://www.tinder.com/login")

        XCTAssertTrue(website.matches(host: "tinder.com"))
        XCTAssertTrue(website.matches(host: "www.tinder.com."))
        XCTAssertTrue(website.matches(host: "api.tinder.com:443"))
        XCTAssertTrue(website.matches(host: "photos.api.tinder.com"))
        XCTAssertFalse(website.matches(host: "not-tinder.com"))
        XCTAssertFalse(website.matches(host: "tinder.com.evil.example"))
    }
}
