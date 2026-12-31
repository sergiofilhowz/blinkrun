// swift-tools-version: 6.0
import PackageDescription

// The open packages: what the app uses, and swift-crypto, which Blinkrun's own CryptoKit and Security are made of.
let package = Package(
    name: "Open",
    products: [.library(name: "Open", targets: ["Open"])],
    dependencies: [.package(url: "https://github.com/apple/swift-crypto", "3.0.0"..<"5.0.0")],
    targets: [.target(name: "Open", dependencies: [.product(name: "Crypto", package: "swift-crypto"), .product(name: "_CryptoExtras", package: "swift-crypto")])]
)
