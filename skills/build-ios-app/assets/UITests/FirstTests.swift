import XCTest

final class FirstTests: Person {
    func testItOpens() {
        open("first", wipe: true)
        see("first", 30); shot("01-first")
    }
}
