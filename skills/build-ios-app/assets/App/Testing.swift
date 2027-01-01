import SwiftUI

/// Switches for the tests, given as environment variables when the app is launched. A release build has none of them.
///   TEST_BOX=name     keeps everything in a folder of its own, never among somebody's entries
///   TEST_WIPE=1       empties that folder first
///   TEST_NOW=2027-03-01 09:00   the app believes it is this moment
///   TEST_DARK=1       dark pages, without a change of the simulator
///   TEST_OWNED=1      as if everything had been bought
enum Testing {
    #if DEBUG
    private static let env = ProcessInfo.processInfo.environment
    /// The unit tests run inside this app. Then it must stay silent: whoever asks the App Store first
    /// decides which store the whole process talks to, and that has to be the test.
    static let hostsUnitTests = env["XCTestConfigurationFilePath"] != nil
    static let owned = env["TEST_OWNED"] == "1"
    static let colorScheme: ColorScheme? = env["TEST_DARK"] == "1" ? .dark : nil
    static let defaults: UserDefaults = {
        guard let box = env["TEST_BOX"] else { return .standard }
        let d = UserDefaults(suiteName: "box-\(box)")!
        if env["TEST_WIPE"] == "1" { d.removePersistentDomain(forName: "box-\(box)") }
        return d
    }()
    static let folder: URL = {
        guard let box = env["TEST_BOX"] else { return usual }
        let f = usual.appending(path: "Boxes/\(box)")
        if env["TEST_WIPE"] == "1" { try? FileManager.default.removeItem(at: f) }
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f
    }()
    /// Use this instead of Date() wherever the day matters. It stands still in a test.
    static var now: Date {
        guard let s = env["TEST_NOW"] else { return Date() }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.date(from: s) ?? Date()
    }
    #else
    static let hostsUnitTests = false, owned = false
    static let colorScheme: ColorScheme? = nil
    static let defaults = UserDefaults.standard
    static let folder = usual
    static var now: Date { Date() }
    #endif

    private static let usual: URL = {
        let f = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f
    }()
}
