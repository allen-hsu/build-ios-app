import SwiftUI

@main
struct __NAME__App: App {
    var body: some Scene {
        WindowGroup {
            // The first page comes here. Read Testing.folder and Testing.defaults instead of the usual places.
            Text(verbatim: "__NAME__").accessibilityIdentifier("first")
                .preferredColorScheme(Testing.colorScheme)
        }
    }
}
