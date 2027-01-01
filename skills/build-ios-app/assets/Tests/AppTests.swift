import XCTest
@testable import __NAME__

/// Tests that need the app around them. Everything else belongs into CoreTests, where it takes seconds.
final class AppTests: XCTestCase {
    func testThePrivacyFileIsInTheApp() {
        XCTAssertNotNil(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    }
}
