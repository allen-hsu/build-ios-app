import Foundation
import Observation
import StoreKit

/// The one-time purchase. Apple keeps the receipt on the phone, so this needs no server and works without a connection.
@MainActor @Observable
final class Shop {
    /// The same as in Tests/Purchase.storekit and in App Store Connect. A test fails when the first two differ.
    nonisolated static let productID = "__ID__.full"

    enum Problem: Equatable { case noAnswer, notConfirmed, nothingToRestore }

    private(set) var owned: Bool
    /// Show `product.displayPrice`. Never write a price into the code: every country has its own.
    private(set) var product: Product?
    private(set) var isLoading = false
    private(set) var isBusy = false
    /// Somebody else has to agree first, for example a parent
    private(set) var isPending = false
    /// For `refundRequestSheet`
    private(set) var transactionID: Transaction.ID?
    var problem: Problem?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let alwaysOwned: Bool
    @ObservationIgnored private var updates: Task<Void, Never>?

    init(defaults: UserDefaults, alwaysOwned: Bool = false) {
        self.defaults = defaults
        self.alwaysOwned = alwaysOwned
        // The last answer holds until Apple gives a new one, so the first page after the start is right.
        owned = alwaysOwned || defaults.bool(forKey: "owned")
    }
    deinit { updates?.cancel() }

    /// Once, when the app starts, and not when it hosts the unit tests: `if !Testing.hostsUnitTests { await shop.start() }`
    /// Approvals, refunds and purchases from other devices arrive here.
    func start() async {
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let t) = result { await t.finish() }
                    await self?.refresh()
                }
            }
        }
        await refresh()
        await loadProduct()
    }

    func loadProduct() async {
        guard product == nil, !isLoading else { return }
        isLoading = true
        product = try? await Product.products(for: [Self.productID]).first
        isLoading = false
    }

    func refresh() async {
        var id: Transaction.ID?
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID, t.revocationDate == nil { id = t.id }
        }
        transactionID = id
        owned = alwaysOwned || id != nil
        defaults.set(id != nil, forKey: "owned")
        if owned { isPending = false; problem = nil }
    }

    /// From a view: `@Environment(\.purchase) var purchase`, then `await shop.buy { try await purchase($0) }`.
    func buy(with purchase: (Product) async throws -> Product.PurchaseResult) async {
        guard let product, !isBusy else { return }
        isBusy = true
        problem = nil
        defer { isBusy = false }
        do {
            switch try await purchase(product) {
            case .success(.verified(let t)): await t.finish(); await refresh()
            case .success(.unverified): problem = .notConfirmed
            case .pending: isPending = true
            case .userCancelled: break
            @unknown default: break
            }
        } catch StoreKitError.userCancelled {
            return
        } catch { problem = .noAnswer }
    }

    /// Only behind the button "Restore purchase". Outside a test shop, `sync` asks for the password of the Apple Account.
    func restore() async {
        guard !isBusy else { return }
        isBusy = true
        problem = nil
        defer { isBusy = false }
        do { try await AppStore.sync() } catch StoreKitError.userCancelled { return } catch { problem = .noAnswer; return }
        await refresh()
        if !owned { problem = .nothingToRestore }
    }
}
