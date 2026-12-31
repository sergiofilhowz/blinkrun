// swift-tools-version: 6.2
import PackageDescription

// Blinkrun's own modules by the names an iPhone app imports. An app's package depends on this one and names those it uses.

let modules: [(String, [String])] = [
    ("Darwin", []), ("BlinkrunFoundation", ["Darwin"]),
    ("CoreGraphics", ["BlinkrunFoundation"]), ("os", ["BlinkrunFoundation"]), ("OSLog", ["os"]), ("Security", ["BlinkrunFoundation"]), ("CryptoKit", ["BlinkrunFoundation"]),
    ("UniformTypeIdentifiers", ["BlinkrunFoundation"]), ("Network", ["BlinkrunFoundation"]), ("UserNotifications", ["BlinkrunFoundation"]), ("NaturalLanguage", ["BlinkrunFoundation"]),
    ("JavaScriptCore", ["BlinkrunFoundation"]), ("GameController", ["BlinkrunFoundation"]), ("Accessibility", ["BlinkrunFoundation"]), ("Combine", ["BlinkrunFoundation"]),
    ("QuartzCore", ["CoreGraphics"]), ("CoreText", ["CoreGraphics"]), ("ImageIO", ["CoreGraphics", "zlib"]), ("CoreVideo", ["CoreGraphics"]),
    ("AudioToolbox", ["BlinkrunFoundation"]), ("CoreMedia", ["AudioToolbox", "CoreVideo"]), ("VideoToolbox", ["CoreMedia"]), ("WebRTC", ["CoreVideo"]),
    ("AVFAudio", ["AudioToolbox", "CoreMedia"]), ("AVFoundation", ["AVFAudio", "QuartzCore", "UniformTypeIdentifiers"]),
    ("UIKit", ["CoreGraphics", "CoreText", "CoreVideo", "ImageIO", "QuartzCore", "UniformTypeIdentifiers"]),
    ("SwiftUI", ["UIKit", "Combine", "Accessibility"]), ("WebKit", ["UIKit", "Network"]), ("PDFKit", ["UIKit"]), ("SafariServices", ["UIKit"]), ("PhotosUI", ["SwiftUI"]), ("QuickLook", ["SwiftUI"]), ("XCTest", ["UIKit"]),
]
/// Where the open packages (swift-crypto and what the app itself uses) were built, on their own: next to these modules they
/// would take their Darwin, Network and os for Apple's.
let open = Context.environment["BLINKRUN_OPEN"] ?? "../open"

let package = Package(
    name: "blinkrun-ios",
    products: modules.map { .library(name: $0.0, targets: [$0.0]) } + [.library(name: "zlib", targets: ["zlib"])],
    targets: [.systemLibrary(name: "zlib", path: "modules/zlib")] + modules.map { name, needs in
        .target(name: name, dependencies: needs.map { .init(stringLiteral: $0) }, path: "modules/\(name)",
                swiftSettings: [.enableUpcomingFeature("BareSlashRegexLiterals"), .unsafeFlags(["-suppress-warnings", "-I", open])])
    },
    swiftLanguageModes: [.v5]
)
