// swift-tools-version:5.9
// Only for the quick tests: `swift test` runs Core/ on the Mac in seconds. The app compiles the same files itself, so nothing needs `public`.
import PackageDescription

let package = Package(
    name: "Core",
    defaultLocalization: "en",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "Core", path: "Core"),
        .testTarget(name: "CoreTests", dependencies: ["Core"], path: "CoreTests"),
    ],
    swiftLanguageVersions: [.v5]
)
