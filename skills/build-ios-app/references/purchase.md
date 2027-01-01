# The purchase

`new_project.py … --purchase 2.99` puts three files into the project: `App/Shop.swift`, `Tests/Purchase.storekit` (the test shop) and `Tests/PurchaseTests.swift`. It can be run later, too. They cover buying, cancelling, no answer, waiting for a parent, restoring and refunds.

Connect it in the app:

```swift
@State private var shop = Shop(defaults: Testing.defaults, alwaysOwned: Testing.owned)
// on the first page
.environment(shop)
.task { if !Testing.hostsUnitTests { await shop.start() } }
```

## The window that asks for an Apple Account

The test run stands still and the simulator shows "Sign in to Apple Account". A purchase or `AppStore.sync()` has gone to Apple's own servers instead of the test shop, and it never comes back. It has two causes. We met both.

**1. The first run after an install.** Even with `SKTestSession` open and the product loaded from it, the first process of a newly installed app sends `purchase()` to Apple. From the second process on it works. Measured several times on Xcode 27.2: installed new, it hangs; started again, all pass in under a second. So one empty test, `PurchaseTests/testTheShopOpens`, goes first in a process of its own. `ios.sh test PurchaseTests` does that when the app is not installed yet. In screen tests this did not happen, because there the test opens the shop before the app starts.

**2. The app asked first.** Unit tests run **inside** the app. If the app loads its products at the start, before the test has opened its shop, `Product.products` returns nothing in the test and restoring opens the window. So the app stays silent while it hosts unit tests: that is what `Testing.hostsUnitTests` is for. `setUp` asks for the product and stops with a clear message if there is none.

Also:

- Only the button "Restore purchase" calls `AppStore.sync()`. At the start `Transaction.currentEntitlements` is enough, and it asks nobody.
- Never type an account into that window. Stop the test you started, the window goes with it.

`simctl launch` does not use the scheme, so an app started that way has no test shop and shows no price. That is no bug. In a screen test, open the shop before the app:

```swift
let session = try SKTestSession(contentsOf: project.appending(path: "Tests/Purchase.storekit"))
session.resetToDefaultState(); session.disableDialogs = true; session.clearTransactions()
open("shop", wipe: true)
```

## The page that sells

- The price comes from `product.displayPrice`. A price in the code is wrong in every other country.
- It says what the purchase opens, what stays free, and "once, no subscription".
- `shop.problem`, `isPending` and "no answer from the App Store" each need a sentence and a way on. The free part works all the time.
- "Restore purchase" is always visible. Apple turns down an app without it.
- After a refund nothing somebody entered is lost or hidden.
- Let people finish something useful before they see it. The page never covers what they are in the middle of.

Before you sell: Apple's agreement for paid apps with bank and tax details (without it no product loads), the product in App Store Connect with exactly the same identifier, sent in together with the first version. A purchase on a real phone with a sandbox account has to be tried by the person.

For subscriptions use a StoreKit skill. This one has only been proven with a purchase that is paid once.
