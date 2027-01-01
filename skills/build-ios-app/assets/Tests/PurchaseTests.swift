import StoreKit
import StoreKitTest
import XCTest
@testable import __NAME__

/// Buying, restoring and refunds against Purchase.storekit. No money moves and no server of Apple is asked.
@MainActor
final class PurchaseTests: XCTestCase {
    private var session: SKTestSession!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Purchase", withExtension: "storekit"))
        session = try SKTestSession(contentsOf: file)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defaults = UserDefaults(suiteName: UUID().uuidString)
        // Stop here if this process talks to the real App Store. Restoring would open a sign-in window and never come back.
        let products = try await Product.products(for: [Shop.productID])
        _ = try XCTUnwrap(products.first, "The test shop has no product. Do Shop.productID and Purchase.storekit name the same one, and does the app stay silent while it hosts tests?")
    }
    override func tearDown() async throws { session.clearTransactions() }

    /// Refunds and approvals arrive a moment later.
    private func wait(for what: String, _ isTrue: () -> Bool) async throws {
        let end = Date().addingTimeInterval(15)
        while !isTrue(), Date() < end { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertTrue(isTrue(), what)
    }
    private func buy(_ shop: Shop) async { await shop.buy { try await $0.purchase() } }

    /// Has to run alone and first after every new install, which `ios.sh test` does by itself. In Xcode: run this one, then the rest.
    /// Otherwise the first purchase goes to Apple's own servers and a sign-in window stops everything.
    func testTheShopOpens() {}

    func testBuying() async throws {
        let shop = Shop(defaults: defaults)
        await shop.start()
        XCTAssertFalse(shop.owned)
        await buy(shop)
        XCTAssertTrue(shop.owned)
        XCTAssertNil(shop.problem)
        XCTAssertTrue(Shop(defaults: defaults).owned, "the next start knows it before the App Store has answered")
    }
    func testRestoringOnANewPhone() async throws {
        try await session.buyProduct(identifier: Shop.productID)
        let shop = Shop(defaults: defaults)
        XCTAssertFalse(shop.owned)
        await shop.restore()
        XCTAssertTrue(shop.owned)
    }
    func testRestoringWithoutAPurchase() async {
        let shop = Shop(defaults: defaults)
        await shop.restore()
        XCTAssertFalse(shop.owned)
        XCTAssertEqual(shop.problem, .nothingToRestore)
    }
    /// Add what has to stay after a refund: everything somebody entered can still be seen and taken out.
    func testARefund() async throws {
        let shop = Shop(defaults: defaults)
        await shop.start()
        await buy(shop)
        try session.refundTransaction(identifier: UInt(XCTUnwrap(shop.transactionID)))
        try await wait(for: "the refund arrives") { !shop.owned }
        XCTAssertFalse(Shop(defaults: defaults).owned)
        await buy(shop)
        XCTAssertTrue(shop.owned, "it can be bought once more")
    }
    func testWaitingForAParent() async throws {
        session.askToBuyEnabled = true
        let shop = Shop(defaults: defaults)
        await shop.start()
        await buy(shop)
        XCTAssertTrue(shop.isPending)
        XCTAssertFalse(shop.owned)
        try session.approveAskToBuyTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        try await wait(for: "the approval arrives") { shop.owned }
        XCTAssertFalse(shop.isPending)
    }
    func testStoppingAndFailing() async throws {
        let shop = Shop(defaults: defaults)
        await shop.start()
        await shop.buy { _ in .userCancelled }
        XCTAssertNil(shop.problem, "changing one's mind is not a problem")
        await shop.buy { _ in throw StoreKitError.networkError(URLError(.notConnectedToInternet)) }
        XCTAssertEqual(shop.problem, .noAnswer)
        XCTAssertFalse(shop.isBusy)
    }
}
