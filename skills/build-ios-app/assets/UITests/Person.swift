import XCTest

/// Uses the app the way a person does, in a box of its own, and leaves pictures in shots/.
class Person: XCTestCase {
    let app = XCUIApplication()
    var project: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent() }

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    /// Starts the app, or closes and starts it again. Without `wipe` everything entered before has to be there.
    /// `large` is the largest text size there is. `region` decides about decimal commas and dates, not the language.
    func open(_ box: String, wipe: Bool = false, now: String? = nil, language: String = "en", region: String = "en_US",
              dark: Bool = false, large: Bool = false, owned: Bool = false, more: [String: String] = [:]) {
        app.terminate()
        var env = more
        env["TEST_BOX"] = box
        if wipe { env["TEST_WIPE"] = "1" }
        if let now { env["TEST_NOW"] = now }
        if dark { env["TEST_DARK"] = "1" }
        if owned { env["TEST_OWNED"] = "1" }
        app.launchEnvironment = env
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", region]
            + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
        app.launch()
    }

    func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    @discardableResult
    func see(_ id: String, _ seconds: Double = 8, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let e = element(id)
        if !e.waitForExistence(timeout: seconds) { shot("missing-\(id)"); XCTFail("not there: \(id), see shots/missing-\(id).png", file: file, line: line) }
        return e
    }
    func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let e = see(id, file: file, line: line)
        for _ in 0..<8 where !e.isHittable { app.swipeUp(velocity: .slow) }
        e.tap()
    }
    func write(_ text: String, into id: String, file: StaticString = #filePath, line: UInt = #line) {
        tap(id, file: file, line: line); element(id).typeText(text)
    }

    func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.4)
        let file = project.appending(path: "shots/\(name).png")
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
        } catch { XCTFail("picture \(name): \(error)") }
    }

    /// Prints what Apple's own check finds, without failing. One kind at a time: all together take minutes on a busy Mac.
    func audit(_ page: String) {
        let kinds: [(String, XCUIAccessibilityAuditType)] = [("contrast", .contrast), ("tap area", .hitRegion), ("cut off", .textClipped), ("no label", .sufficientElementDescription), ("trait", .trait)]
        for (name, kind) in kinds {
            var found = 0
            do {
                try app.performAccessibilityAudit(for: kind) { i in
                    found += 1
                    print("AUDIT \(page), \(name): \(i.element?.label.prefix(60) ?? "?") \(i.element.map { "\(Int($0.frame.width)) x \(Int($0.frame.height))" } ?? "")")
                    return true
                }
                if found == 0 { print("AUDIT \(page), \(name): nothing") }
            } catch { print("AUDIT \(page), \(name) did not finish: \(error.localizedDescription)") }
        }
    }
}
