// swift-tools-version: 5.9
import CompilerPluginSupport
import PackageDescription

// Macros of a package's own, of every role, by a program that speaks with the compiler itself: without swift-syntax, which
// isn't ours to have here. `test.sh` runs the tests, and then those that may not go well.
let package = Package(
    name: "Written",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "Written", targets: ["Written"])],
    targets: [
        .target(name: "Speaking"),
        .macro(name: "WrittenMacros", dependencies: ["Speaking"]),
        .macro(name: "PlacedMacros", dependencies: ["Speaking"]),
        .target(name: "Written", dependencies: ["WrittenMacros", "PlacedMacros"]),
        .testTarget(name: "WrittenTests", dependencies: ["Written"]),
    ]
)
